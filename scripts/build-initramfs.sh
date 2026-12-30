#!/usr/bin/env bash
# Build the minimal initramfs for the Alpine linux-virt 7.3.11-0-virt ARMv7 kernel.
# Contents: static ARM busybox + decompressed module tree + /init script.
set -euo pipefail
PROJ="$(cd "$(dirname "$0")/.." && pwd)"
K="$PROJ/kernel"
KVER="7.3.11-0-virt"
R="$K/initramfs-root"
BB="$K/initramfs-tools/bb/bin/busybox.static"
MODS="$K/stage-modules/$KVER"
OUT="$K/initramfs-virt.cpio.gz"

[[ -x "$BB" ]] || { echo "missing $BB"; exit 1; }
[[ -d "$MODS" ]] || { echo "missing $MODS"; exit 1; }

rm -rf "$R"
mkdir -p "$R/bin" "$R/sbin" "$R/proc" "$R/sys" "$R/dev" "$R/newroot" "$R/tmp" "$R/lib/modules"
cp "$BB" "$R/bin/busybox"
chmod 0755 "$R/bin/busybox"
for a in sh ash mount umount mkdir rmdir mknod sleep switch_root modprobe insmod lsmod rmmod dmesg cat echo ls grep awk sed cut tr head tail poweroff reboot find blkid mdev chroot setsid cttyhack vi dd cp mv rm ln stat uname id ps kill sync true false env test '[[' free df mountpoint readlink basename dirname wc sort uniq tee date printf wget; do
    ln -sf /bin/busybox "$R/bin/$a"
done
cp "$K/initramfs-init" "$R/init"
chmod 0755 "$R/init"
cp -a "$MODS" "$R/lib/modules/$KVER"
(cd "$R" && find . -print0 | cpio --null -o -H newc 2>/dev/null | gzip -9) > "$OUT"
ls -la "$OUT"
