#!/usr/bin/env bash
# Boot Omarchy rootfs on genuine Apple A4/S5L8930 qemu-ios (-M iPhone-4).
# Uses transitional virtio-mmio block (bring-up aid) + simplefb DTB.
set -euo pipefail
PROJ="$(cd "$(dirname "$0")/.." && pwd)"
QEMU="${A4_QEMU:-$PROJ/build-qemu-ios/qemu-system-arm}"
KERNEL="${A4_KERNEL:-$PROJ/kernel/build-linux-a4/arch/arm/boot/zImage}"
DTB="${A4_DTB:-$PROJ/kernel/dts/s5l8930-apple-n90.qemu-ios-min.dtb}"
INITRD="${A4_INITRD:-$PROJ/kernel/initramfs-a4-rootfs.cpio.gz}"
DISK="${A4_DISK:-$PROJ/disks/omarchy-a4-root-a4.raw}"
APPEND="${A4_APPEND:-earlycon=s5l,0x82500000 console=ttySAC0,115200 rdinit=/init root=/dev/vda rw rootwait panic=-1 loglevel=7 systemd.mask=omarchy-powerd.service systemd.mask=serial-getty@ttyGS0.service systemd.mask=serial-getty@ttyAMA0.service systemd.mask=dev-zram0.swap systemd.mask=systemd-zram-setup@zram0.service systemd.mask=orchard-usb-network.service systemd.mask=dev-ttyAMA0.device systemd.mask=sys-subsystem-net-devices-usb0.device systemd.mask=NetworkManager.service systemd.mask=NetworkManager-wait-online.service systemd.mask=ModemManager.service systemd.mask=bluetooth.service systemd.mask=iwd.service systemd.mask=wpa_supplicant.service systemd.mask=avahi-daemon.service}"
SERIAL=""
EXTRA=()
while [[ $# -gt 0 ]]; do
    case "$1" in
        --serial) SERIAL="$2"; shift 2 ;;
        --append) APPEND="$2"; shift 2 ;;
        --disk) DISK="$2"; shift 2 ;;
        --extra) EXTRA+=("$2"); shift 2 ;;
        *) echo "unknown argument: $1" >&2; exit 2 ;;
    esac
done
for f in "$QEMU" "$KERNEL" "$DTB" "$INITRD" "$DISK"; do
    [[ -e "$f" ]] || { echo "missing $f" >&2; exit 1; }
done
SERIAL_ARGS=()
if [[ -n "$SERIAL" ]]; then
    mkdir -p "$(dirname "$SERIAL")"
    SERIAL_ARGS=(-serial "file:$SERIAL")
else
    SERIAL_ARGS=(-serial stdio)
fi
exec "$QEMU" \
    -M iPhone-4 \
    -kernel "$KERNEL" -dtb "$DTB" -initrd "$INITRD" -append "$APPEND" \
    -drive if=none,id=hd0,file="$DISK",format=raw,readonly=off \
    -device virtio-blk-device,drive=hd0,bus=virtio-mmio-bus.0 \
    -device virtio-keyboard-device,bus=virtio-mmio-bus.1 \
    -device virtio-mouse-device,bus=virtio-mmio-bus.2 \
    -display none -monitor none \
    "${SERIAL_ARGS[@]}" \
    "${EXTRA[@]}"
