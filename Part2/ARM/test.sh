#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
./build.sh
printf '[60] array -> printf: '
./digcam60 > result60.txt
cmp result60.txt golden.txt && echo PASS
printf '[70] SD file -> printf: '
./digcam70 > result70.txt
cmp result70.txt golden.txt && echo PASS
printf '[80] SD file -> SD output: '
./digcam80 unused result80.txt image.txt
cmp result80.txt golden.txt && echo PASS
wc -l result60.txt result70.txt result80.txt
