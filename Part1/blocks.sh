#!/bin/bash
set -eo pipefail
D=$PWD
cd ~/digcam-build/test
gcc -O2 -fsigned-char -DCodecInitialize=BaseInitialize -DCodecPushPixel=BasePushPixel -DCodecPopPixel=BasePopPixel -DCodecDoFdct=BaseDoFdct -c codec.c -o base.o
gcc -O2 -fsigned-char -I. "$D/blocks.c" optimized.c base.o -o blocks
./blocks
