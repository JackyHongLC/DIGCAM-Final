#!/bin/bash
set -eo pipefail
source ~/riscv-lab-env.sh
D=$(pwd)
W=$HOME/digcam-build
mkdir -p "$W"/{sb,qb}
cd "$W"
test -d sim || cp -a "$S" sim
test -d emu || cp -a "$Q" emu
if ! grep -q MATCH_DCT2 sim/riscv/encoding.h; then
cat >>sim/riscv/encoding.h <<'EOF'

#ifndef MATCH_DCT2
#define MATCH_DCT2 0x5400000b
#define MASK_DCT2 0xfe00707f
#endif
#ifdef DECLARE_INSN
DECLARE_INSN(dct2, MATCH_DCT2, MASK_DCT2)
#endif
EOF
sed -i 's/^riscv_insn_list = /riscv_insn_list = dct2 /' sim/riscv/riscv.mk.in
sed -i '/DEFINE_RTYPE(mod);/a\  DEFINE_RTYPE(dct2);' sim/disasm/disasm.cc
fi
cp "$D/dct2.h" sim/riscv/insns/
if ! grep -q '^dct2 ' emu/target/riscv/insn32.decode; then
echo 'dct2 0101010 ..... ..... 000 ..... 0001011 @r' >>emu/target/riscv/insn32.decode
fi
f=emu/target/riscv/tcg/insn_trans/trans_rvi.c.inc
grep -q trans_dct2 "$f" || cat "$D/dct2.inc" >>"$f"
(cd qb
test -f build.ninja || ../emu/configure --target-list=riscv64-linux-user --disable-docs --disable-werror
ninja -j2 qemu-riscv64) >"$D/qemu.log" 2>&1 &
pid=$!
(cd sb
test -f Makefile || ../sim/configure --prefix="$W/local" CXXFLAGS="-O0 -g0" CFLAGS="-O2"
make -j4 CFLAGS="-O2 -Wno-error=maybe-uninitialized" spike) >"$D/spike.log" 2>&1
wait $pid
echo BUILT
