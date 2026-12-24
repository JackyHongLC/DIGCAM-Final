#!/bin/bash
set -eo pipefail
source ~/riscv-lab-env.sh
D=$PWD
W=$HOME/digcam-build
target=${1:?spike or qemu}
case "$target" in
spike) cc=$E; cmd=("$W/sb/spike" "$PK");;
qemu) cc=$L; cmd=("$W/qb/qemu-riscv64");;
*) exit 2;;
esac
mkdir -p "$W/$target-test"
cp DIGCAM/SYSLEVEL/*.[ch] optimized.c input.txt golden.txt pair.h vectors.c "$W/$target-test/"
cd "$W/$target-test"
echo "DIGCAM / $target / dct2 (0x5400000b mask 0xfe00707f)"
"$cc-gcc" --version | head -1
"$cc-gcc" -static -O2 vectors.c -o vectors
"$cc-gcc" -static -O2 -fsigned-char -DCUSTOM main.c ccd.c ccdpp.c cntrl.c optimized.c uat.c -o camera
"$cc-objdump" -d camera > "$D/$target.dump"
python3 - "$D/$target.dump" <<'PY'
import sys,re
lines=[s.strip() for s in open(sys.argv[1]) if (m:=re.match(r'\s*\w+:\s+([a-f0-9]{8})\s',s)) and int(m[1],16)&0xfe00707f==0x5400000b]
assert lines
print('dct2 in camera:',lines[0])
PY
echo "${cmd[@]} vectors"
"${cmd[@]}" ./vectors
echo "${cmd[@]} camera x result.txt input.txt"
out=$(mktemp)
"${cmd[@]}" ./camera x "$out" input.txt
python3 - "$out" <<'PY'
import sys
def nums(p):return list(map(int,open(p).read().split()))
a,b=nums(sys.argv[1]),nums('golden.txt')
assert len(a)==len(b)==16384,(len(a),len(b))
assert a==b,next(i for i in range(len(a)) if a[i]!=b[i])
print('PASS DIGCAM 16384/16384, mismatches=0')
PY
cp "$out" "$D/$target.txt"
cp camera "$D/$target.elf"
