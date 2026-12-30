#!/usr/bin/env bash
# Build the A4/S5L8930 (apple-n90) ARMv7 kernel zImage with clang/LLD.
# Uses kernel/linux-apple-n90 (archeYR/linux apple-n90) and
# kernel/linux-apple-n90/arch/arm/configs/s5l8930_defconfig, with the kernel
# command line taken from the bootloader/DTB (CONFIG_CMDLINE="" and no EXTEND).
# PATH=/usr/bin:/bin + LEX=/usr/bin/flex avoid the local kitty-spawning flex wrapper.
set -euo pipefail
PROJ="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$PROJ/kernel/linux-apple-n90"
OUT="$PROJ/kernel/build-linux-a4"
JOBS="${JOBS:-2}"

export PATH=/usr/bin:/bin
export LEX=/usr/bin/flex

if [[ ! -f "$OUT/.config" ]]; then
    make -C "$SRC" ARCH=arm LLVM=1 O="$OUT" s5l8930_defconfig
    "$SRC/scripts/config" --file "$OUT/.config" \
        --disable CMDLINE_EXTEND --enable CMDLINE_FROM_BOOTLOADER --set-str CMDLINE ""
    make -C "$SRC" ARCH=arm LLVM=1 O="$OUT" olddefconfig
fi
make -C "$SRC" ARCH=arm LLVM=1 O="$OUT" -j"$JOBS" zImage
ls -la "$OUT/arch/arm/boot/zImage"
