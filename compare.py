import sys, pathlib, hashlib
if len(sys.argv)!=2:
    sys.exit("Usage: python compare.py board_result.txt")
ref=pathlib.Path(__file__).with_name("uat_out.txt")
if hashlib.sha256(ref.read_bytes()).hexdigest()!="b9bccf2fba5a1605e901f24a0aeeff257136a567c671281773ac86726f4fcea8":
    sys.exit("Reference has changed")
p=pathlib.Path(sys.argv[1])
if p.samefile(ref): sys.exit("Select a separate result file")
a,b=[list(map(int,f.read_bytes().split())) for f in (ref,p)]
if len(a)!=16384 or len(b)!=16384: sys.exit(f"FAIL expected 16384, got {len(b)}")
for i,(x,y) in enumerate(zip(a,b),1):
    if x!=y: sys.exit(f"FAIL #{i}: expected {x}, got {y}")
print("PASS 16384/16384, mismatches=0")
