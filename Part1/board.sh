#!/bin/bash
set -eo pipefail
D=$PWD
sdk=$HOME/digcam-build/sdk
test -d "$sdk" || cp -a ~/riscv-lab/work/TCORE-RISCV-E203/sirv-e-sdk "$sdk"
dst=$sdk/software/digcam
mkdir -p "$dst"
sed 's/matmul/digcam/g' "$sdk/software/matmul/Makefile" > "$dst/Makefile"
cp "$sdk/software/matmul"/util.[ch] "$dst/"
cp pair.h optimized.c DIGCAM/SYSLEVEL/codec.h "$dst/"
cp board.c "$dst/digcam.c"
python3 - > "$dst/data.h" <<'PY'
for name,f,n in [('image','input.txt',8320),('gold','golden.txt',16384)]:
 a=list(map(int,open(f).read().split()))
 assert len(a)==n and min(a)>=-128 and max(a)<128
 print('static const signed char %s[]={'%name,','.join(map(str,a)),'};')
s=open('DIGCAM/SYSLEVEL/cntrl.c').read().split('QuantShiftTable[8][8] =')[1].split(';')[0]
print('static const unsigned char shift[8][8]=',s,';')
PY
cd "$sdk"
gcc -O2 -DHOST "$dst/digcam.c" -o check
./check
sed -i 's/-DNO_INIT/-DNO_INIT -DCUSTOM -fsigned-char/' "$dst/Makefile"
make software PROGRAM=digcam
file "$dst/digcam"
cp "$dst/digcam" "$D/board.elf"
