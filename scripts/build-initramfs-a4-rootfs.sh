#!/usr/bin/env bash
# Minimal ARM initramfs that mounts /dev/vda (virtio-mmio block) and switch_roots.
set -euo pipefail
[[ $EUID -ne 0 ]] && command -v fakeroot >/dev/null && exec fakeroot "$0" "$@"
PROJ="$(cd "$(dirname "$0")/.." && pwd)"
K="$PROJ/kernel"
R="$K/initramfs-a4-rootfs-root"
BB="$K/initramfs-tools/bb/bin/busybox.static"
OUT="${1:-$K/initramfs-a4-rootfs.cpio.gz}"
[[ -x "$BB" ]] || { echo "missing $BB"; exit 1; }
rm -rf "$R"
mkdir -p "$R/bin" "$R/sbin" "$R/proc" "$R/sys" "$R/dev" "$R/newroot" "$R/tmp"
cp "$BB" "$R/bin/busybox"
chmod 0755 "$R/bin/busybox"
for a in sh ash mount umount mkdir rmdir mknod sleep ls dmesg cat echo grep awk sed cut tr head tail poweroff reboot switch_root find chroot cttyhack vi dd cp mv rm ln stat uname id ps kill sync true false env test '[[' free df readlink basename dirname wc sort uniq tee date printf; do
    ln -sf /bin/busybox "$R/bin/$a"
done
mknod -m 600 "$R/dev/console" c 5 1
mknod -m 666 "$R/dev/null" c 1 3
cat > "$R/init" <<'INIT'
#!/bin/busybox sh
export PATH=/bin:/sbin
/bin/busybox mkdir -p /proc /sys /dev /newroot /tmp
mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t devtmpfs devtmpfs /dev
echo "[a4-initramfs] looking for root block device..."
i=0
while [ ! -b /dev/vda ] && [ $i -lt 80 ]; do
    sleep 0.25
    i=$((i+1))
done
if [ ! -b /dev/vda ]; then
    echo "[a4-initramfs] /dev/vda not found; available block devs:"; ls /sys/block 2>/dev/null
    exec /bin/sh
fi
echo "[a4-initramfs] mounting /dev/vda -> /newroot"
mount -t ext4 -o rw /dev/vda /newroot || { echo "[a4-initramfs] mount failed"; exec /bin/sh; }
if grep -q 'a4.autopoweroff=1' /proc/cmdline; then
  echo "[a4-initramfs] a4.autopoweroff=1: installing transient shutdown service"
  mkdir -p /newroot/run
  mount -t tmpfs tmpfs /newroot/run
  mkdir -p /newroot/run/systemd/system/multi-user.target.wants
  cat > /newroot/run/systemd/system/a4-autopoweroff.service << 'UNIT'
[Unit]
Description=A4 benchmark auto poweroff after graphical target
After=multi-user.target

[Service]
Type=oneshot
ExecStart=/bin/sh -c 'until /usr/bin/systemctl is-active graphical.target >/dev/null 2>&1; do sleep 2; done; sleep 5; /usr/bin/systemctl poweroff --no-wall'
UNIT
  ln -s /run/systemd/system/a4-autopoweroff.service /newroot/run/systemd/system/multi-user.target.wants/a4-autopoweroff.service
fi
exec switch_root /newroot /sbin/init
INIT
chmod 0755 "$R/init"
(cd "$R" && find . -print0 | cpio --null -o -H newc 2>/dev/null | gzip -9) > "$OUT"
ls -la "$OUT"
