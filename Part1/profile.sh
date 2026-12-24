#!/bin/bash
set -eo pipefail
D=$PWD
mkdir -p ~/digcam-build/test
cp DIGCAM/SYSLEVEL/*.[ch] bench.c input.txt golden.txt pair.h fast.c ~/digcam-build/test/
cd ~/digcam-build/test
sed '/^static int F(/,/^}/d; /^void CodecDoFdct/,$d' codec.c > optimized.c
cat fast.c >> optimized.c
cp optimized.c "$D/"
gcc --version | head -1
gcc -O2 -fsigned-char -pg -fno-inline bench.c ccd.c ccdpp.c codec.c uat.c -o prof
./prof prof.txt >/dev/null
gprof prof gmon.out > "$D/gprof.txt"
head -16 "$D/gprof.txt"
for c in codec optimized; do
 gcc -O2 -fsigned-char bench.c ccd.c ccdpp.c "$c.c" uat.c -o "$c"
done
python3 - <<'PY'
from statistics import median
import subprocess
r={k:[] for k in ('codec','optimized')}
gold=list(map(int,open('golden.txt').read().split()))
assert len(gold)==16384
for i in range(9):
 for k in list(r)[::1 if i%2==0 else -1]:
    r[k].append(float(subprocess.check_output(['./'+k,k+'.txt'])))
    assert list(map(int,open(k+'.txt').read().split()))==gold
for k in r:print(k,'us/frame',r[k], 'median',median(r[k]))
print('PASS 16384/16384 each run. Speedup %.3fx'%(median(r['codec'])/median(r['optimized'])))
PY
cp codec.txt optimized.txt "$D/"
