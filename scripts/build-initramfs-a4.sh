#!/usr/bin/env bash
# Build a minimal ARM initramfs for the A4 (S5L8930) bring-up shell.
# Contents: static ARM busybox + /init that mounts proc/sys/dev and execs sh.
# No kernel modules: the A4 kernel is built with all shell-critical drivers
# built-in (see kernel/config-a4-shell).
set -euo pipefail
# mknod needs root; fakeroot lets an unprivileged builder create the
# /dev/console and /dev/null archive nodes.
if [[ $EUID -ne 0 ]] && command -v fakeroot >/dev/null; then
    exec fakeroot "$0" "$@"
fi
PROJ="$(cd "$(dirname "$0")/.." && pwd)"
K="$PROJ/kernel"
R="$K/initramfs-a4-root"
BB="$K/initramfs-tools/bb/bin/busybox.static"
OUT="${1:-$K/initramfs-a4.cpio.gz}"

[[ -x "$BB" ]] || { echo "missing $BB"; exit 1; }

rm -rf "$R"
mkdir -p "$R/bin" "$R/sbin" "$R/proc" "$R/sys" "$R/dev" "$R/tmp"
cp "$BB" "$R/bin/busybox"
chmod 0755 "$R/bin/busybox"
for a in sh ash mount umount mkdir rmdir mknod sleep ls dmesg cat echo ls grep awk sed cut tr head tail poweroff reboot find chroot setsid cttyhack vi dd cp mv rm ln stat uname id ps kill sync true false env test '[[' free df mountpoint readlink basename dirname wc sort uniq tee date printf; do
    ln -sf /bin/busybox "$R/bin/$a"
done
mknod -m 600 "$R/dev/console" c 5 1
mknod -m 666 "$R/dev/null" c 1 3

cat > "$R/init" <<'EOF'
#!/bin/busybox sh
export PATH=/bin:/sbin
/bin/busybox mkdir -p /proc /sys /dev /tmp
mount -t proc proc /proc 2>/dev/null
mount -t sysfs sysfs /sys 2>/dev/null
mount -t devtmpfs devtmpfs /dev 2>/dev/null
[ -c /dev/console ] || mknod /dev/console c 5 1
[ -c /dev/null ] || mknod /dev/null c 1 3
echo "[a4-initramfs] $(uname -srm) on $(cat /proc/device-tree/model 2>/dev/null)"
echo "[a4-initramfs] cmdline: $(cat /proc/cmdline)"
exec setsid cttyhack /bin/sh
EOF
chmod 0755 "$R/init"

(cd "$R" && find . -print0 | cpio --null -o -H newc 2>/dev/null | gzip -9) > "$OUT"
ls -la "$OUT"
