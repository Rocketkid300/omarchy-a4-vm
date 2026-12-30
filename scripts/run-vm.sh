#!/usr/bin/env bash
# Launch the Omarchy A VM (generic ARMv7-A on QEMU 'virt'; NOT Apple A4 emulation).
# Usage: scripts/run-vm.sh [--headless] [--mem MB] [--smp N] [--serial FILE] [--foreground]
#   default: GTK window, 768 MB, 2 vCPU (MTTCG), 640x960 portrait (iPhone 4 panel), serial -> logs/serial.log, QMP -> run/qmp.sock
set -euo pipefail
PROJ="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=scripts/qemu-env.sh
source "$PROJ/scripts/qemu-env.sh"

HEADLESS=0
# perf: 1536 MB (was 768). The guest hit kswapd/direct reclaim under Firefox+picker load.
MEM=1536
SMP=2
SERIAL="$PROJ/logs/serial.log"
FOREGROUND=0
EXTRA=()
while [[ $# -gt 0 ]]; do
    case "$1" in
        --headless) HEADLESS=1; shift ;;
        --mem) MEM="$2"; shift 2 ;;
        --smp) SMP="$2"; shift 2 ;;
        --serial) SERIAL="$2"; shift 2 ;;
        --foreground) FOREGROUND=1; shift ;;
        --extra) EXTRA+=("$2"); shift 2 ;;
        *) echo "unknown argument: $1" >&2; exit 2 ;;
    esac
done

KERNEL="${VM_KERNEL:-$PROJ/kernel/alpine/x/boot/vmlinuz-virt}"
INITRD="${VM_INITRD:-$PROJ/kernel/initramfs-virt.cpio.gz}"
# Default to the WORKING copy; the pristine original is disks/omarchy-a4-root.raw
# and the verified backup is disks/backups/omarchy-a4-root.orig-20261230.raw.
DISK="${VM_DISK:-$PROJ/disks/omarchy-a4-root-work.raw}"
# The guest renders in software (pixman), so match the real iPhone 4 panel:
# 640x960 portrait (3.5", 3:2, 326 ppi). edid=off + video= pin the mode so the
# host window size cannot change it; zoom-to-fit=off keeps the GTK window at
# exactly 1:1 pixels (no host-side scaling).
# The USB-gadget units wait 3 min for a /dev/ttyGS0 that QEMU 'virt' never has;
# mask them here (kernel cmdline, no image edits needed).
# systemd.mask=omarchy-powerd.service: powerd EVIOCGRABs all evdev devices at
# session start, which blocks keyboard/mouse input on this VM; masking it in
# the kernel cmdline makes the fix durable (no manual `systemctl stop`).
# perf: QEMU 'virt' has no /dev/ttyAMA0 device node (console only) and no
# /dev/zram0 in the real root, so systemd waited out its ~115 s device timeout
# for both before reaching graphical.target. Mask the consumers too.
APPEND="${VM_APPEND:-console=ttyAMA0,115200 root=/dev/vda rw rootwait quiet loglevel=4 fbcon=map:9 vt.global_cursor_default=0 video=Virtual-1:640x960@60 mitigations=off nowatchdog nmi_watchdog=0 systemd.mask=serial-getty@ttyGS0.service systemd.mask=orchard-usb-network.service systemd.mask=omarchy-powerd.service systemd.mask=serial-getty@ttyAMA0.service systemd.mask=dev-zram0.swap systemd.mask=systemd-zram-setup@zram0.service}"
QMP="$PROJ/run/qmp.sock"
PIDFILE="$PROJ/run/qemu.pid"

mkdir -p "$PROJ/run" "$PROJ/logs" "$(dirname "$SERIAL")"
rm -f "$QMP" "$PIDFILE"

if [[ $HEADLESS -eq 1 ]]; then
    DISPLAY_ARGS=(-display none)
else
    DISPLAY_ARGS=(-display "${VM_DISPLAY:-gtk,gl=off,show-cursor=on,zoom-to-fit=off}")
fi

# -M virt + cortex-a7 is a generic ARMv7-A target: it does NOT emulate the Apple
# A4 / S5L8930 (Cortex-A8, Apple VIC/PMGR/UART/display/etc.). See docs/03-limitations.md.
CMD=(
  "$QEMU"
  -M virt,highmem=off,gic-version=2,secure=off,virtualization=off
  -accel tcg,thread=multi,tb-size=512
  -cpu max -smp "$SMP" -m "$MEM"
  -kernel "$KERNEL" -initrd "$INITRD" -append "$APPEND"
  -drive if=none,id=hd0,file="$DISK",format=raw,cache=writeback,aio=threads
  -device virtio-blk-pci,drive=hd0
  "${DISPLAY_ARGS[@]}"
  -device virtio-gpu-pci,edid=off,xres=640,yres=960
  -device virtio-keyboard-pci
  -device virtio-tablet-pci
  -device virtio-mouse-pci
  -device virtio-rng-pci
  -netdev user,id=net0,hostfwd=tcp:127.0.0.1:2228-:22
  -device virtio-net-pci,netdev=net0
  -serial "file:$SERIAL"
  -qmp "unix:$QMP,server=on,wait=off"
  -pidfile "$PIDFILE"
  -name "omarchy-a4-vm-generic-armv7-not-a4-emulation"
  "${EXTRA[@]}"
)

if [[ $FOREGROUND -eq 1 ]]; then
    exec "${CMD[@]}"
else
    "${CMD[@]}" -daemonize
    sleep 0.5
    echo "started QEMU pid $(cat "$PIDFILE" 2>/dev/null || echo '?'); serial=$SERIAL qmp=$QMP"
fi
