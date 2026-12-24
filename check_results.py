"""Compare saved outputs without running the boards."""
from pathlib import Path

root = Path(__file__).resolve().parent
gold = (root / "uat_out.txt").read_bytes().split()
if len(gold) != 16384:
    raise SystemExit("Invalid reference length")
files = ["Part1/spike.txt", "Part1/qemu.txt"]
files += [f"Part2/ARM/result{n}.txt" for n in (60, 70, 80)]
for opt in ("O0", "O2"):
    for mode in ("ARM", "PL1", "out"):
        folder = {"O0": "run_O0_1695159324500826", "O2": "run_O2_1695159318832934"}[opt]
        files.append(f"Part2/FPGA_80up/board/{folder}/uat_{mode}.txt")
for name in files:
    if (root / name).read_bytes().split() != gold:
        raise SystemExit(f"FAIL {name}")
    print(f"PASS {name}")
print(f"{len(files)} files matched, 16384 values each")
