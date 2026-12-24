#!/bin/bash
set -eo pipefail
source ~/riscv-lab-env.sh
D=$PWD
W=$HOME/digcam-build
cd "$W/spike-test"
sed '/CntrlCompressImage();/i\    unsigned long start,end; __asm__ volatile("rdinstret %0":"=r"(start)::"memory");
 /CntrlCompressImage();/a\    __asm__ volatile("rdinstret %0":"=r"(end)::"memory"); printf("instret=%lu\\n",end-start);
' main.c > count.c
for mode in original portable custom; do
    args=(optimized.c)
    if [ "$mode" = original ]; then args=(codec.c); fi
    if [ "$mode" = custom ]; then args+=(-DCUSTOM); fi
    "$E-gcc" -static -O2 -fsigned-char count.c ccd.c ccdpp.c cntrl.c "${args[@]}" uat.c -o count
    echo "$mode"
    f=$(mktemp)
    "$W/sb/spike" "$PK" ./count x "$f" input.txt
    python3 -c 'import sys; assert open(sys.argv[1]).read().split()==open("golden.txt").read().split();print("PASS 16384")' "$f"
done
