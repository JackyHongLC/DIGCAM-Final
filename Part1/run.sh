#!/bin/bash
set -eo pipefail
cd "$(dirname "$0")"
test -f ~/riscv-lab-env.sh || { echo 'Need Lab 1-4 VM'; exit 1; }
echo "50 / gprof and equal-flag benchmark"
bash profile.sh 2>&1 | tee profile.log
bash blocks.sh | tee blocks.log
echo "Rebuild isolated simulators (see spike.log and qemu.log)"
bash build.sh 2>&1 | tee build.log
bash test.sh spike 2>&1 | tee 70.log
bash count.sh 2>&1 | tee count.log
bash test.sh qemu 2>&1 | tee 80.log
echo "90 / host reference and RV32 cross-build only"
bash board.sh >board.log 2>&1
head -2 board.log
tail -1 board.log
echo 'PASS software checks. FPGA still requires hardware verification.'
