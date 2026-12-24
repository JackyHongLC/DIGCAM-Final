#!/bin/bash
set -eo pipefail
cd "$(dirname "$0")"
unset PYTHONOPTIMIZE
if [ -e "$HOME/digcam-build" ]; then echo 'Existing digcam-build. Use a clean VM copy or preserve and rename the previous build first.'; exit 1; fi
exec > >(tee team80.log) 2>&1
bash profile.sh
bash blocks.sh
test -f ~/riscv-lab-env.sh || { echo 'Need Lab VM environment for Spike/QEMU'; exit 1; }
bash build.sh
bash test.sh spike
bash count.sh
bash test.sh qemu
echo 'PASS through QEMU'
