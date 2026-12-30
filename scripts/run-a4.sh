#!/usr/bin/env bash
# Boot Linux directly on the genuine Apple A4/S5L8930 QEMU machine
# (qemu-ios -M iPhone-4, hw/arm/ipad1.c Linux loader).
# NOT the generic 'virt' fallback (scripts/run-vm.sh).
# Usage: scripts/run-a4.sh [--serial FILE] [--append "CMDLINE"] [--extra QEMU_ARG]...
set -euo pipefail
PROJ="$(cd "$(dirname "$0")/.." && pwd)"

QEMU="${A4_QEMU:-$PROJ/build-qemu-ios/qemu-system-arm}"
KERNEL="${A4_KERNEL:-$PROJ/kernel/build-linux-a4/arch/arm/boot/zImage}"
DTB="${A4_DTB:-$PROJ/kernel/dts/s5l8930-apple-n90.qemu-ios-min.dtb}"
INITRD="${A4_INITRD:-$PROJ/kernel/initramfs-a4.cpio.gz}"
APPEND="${A4_APPEND:-earlycon=s5l,0x82500000 console=ttySAC0,115200 rdinit=/init panic=-1 loglevel=8 keep_bootcon}"
SERIAL=""
EXTRA=()
while [[ $# -gt 0 ]]; do
    case "$1" in
        --serial) SERIAL="$2"; shift 2 ;;
        --append) APPEND="$2"; shift 2 ;;
        --extra) EXTRA+=("$2"); shift 2 ;;
        *) echo "unknown argument: $1" >&2; exit 2 ;;
    esac
done

for f in "$QEMU" "$KERNEL" "$DTB" "$INITRD"; do
    [[ -e "$f" ]] || { echo "missing $f" >&2; exit 1; }
done

if [[ -n "$SERIAL" ]]; then
    mkdir -p "$(dirname "$SERIAL")"
    exec "$QEMU" \
        -M iPhone-4 \
        -kernel "$KERNEL" -dtb "$DTB" -initrd "$INITRD" -append "$APPEND" \
        -display none -monitor none -serial "file:$SERIAL" \
        "${EXTRA[@]}"
else
    exec "$QEMU" \
        -M iPhone-4 \
        -kernel "$KERNEL" -dtb "$DTB" -initrd "$INITRD" -append "$APPEND" \
        -display none -serial stdio -monitor none \
        "${EXTRA[@]}"
fi
