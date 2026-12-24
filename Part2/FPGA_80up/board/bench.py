"""On-board DIGCAM comparison. No simulated measurements in this module."""
import csv, ctypes as ct, json, os, platform, statistics, subprocess, time
from pathlib import Path

HERE = Path(__file__).resolve().parent
NAMES = {0:"ARM", 1:"PL1", 8:"PL8"}

def numbers(path):
    return list(map(int, Path(path).read_text().split()))

def build(opt="2"):
    if opt not in ("0", "2"):
        raise ValueError("Choose -O0 or -O2")
    so = HERE / ("libdigcam_O" + opt + ".so")
    if not so.exists() or any((HERE/p).stat().st_mtime > so.stat().st_mtime for p in ["engine.c","codec.c","codec.h"]):
        subprocess.check_call(["gcc", "-O"+opt, "-std=gnu11", "-fsigned-char",
            "-fPIC","-shared","engine.c","codec.c","-lm","-o",str(so)],cwd=str(HERE))
    lib = ct.CDLL(str(so))
    lib.frame.argtypes = [ct.c_void_p,ct.c_int,ct.c_char_p,ct.c_char_p,
                          ct.POINTER(ct.c_double),ct.POINTER(ct.c_int16)]
    lib.frame.restype = ct.c_int
    return lib

def run(repeats=15, opt="2", confirm=False):
    if not confirm or platform.machine()!="armv7l":
        raise RuntimeError("Load only on an available PYNQ-Z2 with confirm=True")
    if not 1<=repeats<=100:
        raise ValueError("Use 1 to 100 repetitions")
    import pynq
    import numpy as np
    name=os.environ.get("BOARD","").lower().replace("_","-")
    if name and "pynq-z2" not in name:
        raise RuntimeError("Unexpected BOARD="+name)
    lib=build(opt)
    golden=numbers(HERE/"golden.txt")
    src=HERE/"image.txt"
    if len(golden)!=16384 or len(numbers(src))!=8320:
        raise RuntimeError("Input or reference size")
    bit=HERE/"digcam.bit"
    if not bit.exists() or not bit.with_suffix(".hwh").exists():
        raise FileNotFoundError("Need matching digcam.bit and digcam.hwh")
    out=HERE/("run_O"+opt+"_"+str(time.time_ns() if hasattr(time,"time_ns") else int(time.time()*1000000)))
    out.mkdir()
    saved=getattr(pynq.PL,"bitfile_name",None)
    print("Previous overlay:",saved,flush=True)
    ol=pynq.Overlay(str(bit), download=False)
    # PYNQ 2.6 may append the bus name to a module-reference IP.
    key=next((k for k in ol.ip_dict if k.split("/")[0]=="ccdpp_dct_0"),None)
    if not key:
        raise RuntimeError("CCDPP/DCT not found in HWH")
    desc=ol.ip_dict[key]
    if desc["phys_addr"]!=0x40000000 or desc["addr_range"]!=4096:
        raise ValueError("Unexpected AXI address")
    ol.download()
    regs=pynq.MMIO(desc["phys_addr"],desc["addr_range"])
    if regs.read(0)!=0x44435433:
        raise RuntimeError("CCDPP/DCT ID mismatch")
    view=regs.array
    if not isinstance(view,np.ndarray) or view.nbytes<4096 or not view.flags.c_contiguous:
        raise RuntimeError("PYNQ native MMIO array required")
    clock=float(pynq.Clocks.fclk0_mhz)
    print("IP ID 0x44435433, FCLK0 %.3f MHz" % clock,flush=True)
    records=[]
    ref=None
    for r in range(repeats+1):
        order=[0,1,8]
        if r:
            off=(r-1)%3
            order=order[off:]+order[:off]
        for mode in order:
            stats=(ct.c_double*3)()
            dct=(ct.c_int16*8192)()
            tag=NAMES[mode]
            path=out/("uat_out.txt" if mode==8 else "uat_"+tag+".txt")
            err=lib.frame(view.ctypes.data,mode,os.fsencode(str(src)),os.fsencode(str(path)),stats,dct)
            if err:
                raise RuntimeError("%s failed, engine.c error %d" % (tag,err))
            if ref is None:
                ref=bytes(dct)
            if bytes(dct)!=ref:
                raise AssertionError(tag+" DCT mismatch before quantization")
            if numbers(path)!=golden:
                raise AssertionError(tag+" final UAT mismatch")
            if r==0:
                print(tag, "8192 DCT and 16384 UAT PASS",int(stats[2]),"PL cycles",flush=True)
                (out/("dct_"+tag+".txt")).write_text("".join("%d\n"%x for x in dct))
            else:
                records.append([r,tag,stats[0],stats[1],int(stats[2])])
    with (out/"times.csv").open("w",newline="") as f:
        w=csv.writer(f)
        w.writerow(["round","mode","compute_us","with_files_us","pl_cycles"])
        w.writerows(records)
    median={}
    for tag in ("ARM","PL1","PL8"):
        vals=[x for x in records if x[1]==tag]
        median[tag]=[statistics.median(x[j] for x in vals) for j in (2,3,4)]
    speed=[median["ARM"][i]/median["PL8"][i] for i in (0,1)]
    summary=dict(platform=platform.machine(),pynq=str(pynq.__version__),clock_mhz=clock,
                 gcc=subprocess.check_output(["gcc","-dumpversion"]).decode().strip(),
                 opt=opt, repeats=repeats, median=median, speed=speed, mismatches=0,
                 folder=out.name, input_mount=subprocess.check_output(["findmnt","-n","-o","SOURCE,FSTYPE","-T",str(src)]).decode().strip(),
                 output_mount=subprocess.check_output(["findmnt","-n","-o","SOURCE,FSTYPE","-T",str(out/"uat_out.txt")]).decode().strip())
    (out/"summary.json").write_text(json.dumps(summary,indent=2)+"\n")
    print(json.dumps(summary,indent=2),flush=True)
    return summary

if __name__=="__main__":
    import argparse
    p=argparse.ArgumentParser()
    p.add_argument("--pynq-z2",action="store_true",help="reconfigure PL on this board")
    p.add_argument("--opt",choices=["0","2"],default="2")
    p.add_argument("--repeat",type=int,default=15)
    a=p.parse_args()
    run(a.repeat,a.opt,a.pynq_z2)
