#!/usr/bin/env bash
set -euo pipefail
# Run locally on PYNQ Linux, compiling native ARM binaries (not in PC VM)
gcc -std=gnu11 -O0 -fsigned-char -DIMAGE_ARRAY -DSTDOUT_MODE -o digcam60 *.c -lm
gcc -std=gnu11 -O0 -fsigned-char -DSTDOUT_MODE -o digcam70 *.c -lm
gcc -std=gnu11 -O0 -fsigned-char -o digcam80 *.c -lm
printf 'build complete. Check: file digcam60
'
file digcam60
