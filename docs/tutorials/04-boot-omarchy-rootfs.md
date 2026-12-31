# 04 · Boot the Omarchy ARMv7 Rootfs

<div class="a4-meta-bar">
  <span><strong>Previous:</strong> <a href="../03-boot-a4-linux-shell/">03 · First A4 Linux Shell</a></span>
  <span><strong>Status:</strong> <span class="a4-st a4-st--ok">Verified (M8/M9 desktop reached)</span></span>
  <span><strong>Next:</strong> <a href="../05-graphical-bringup/">05 · Interactive 640×960 Desktop</a></span>
</div>

Once the kernel reaches BusyBox, swap the initramfs for `scripts/build-initramfs-a4-rootfs.sh` and attach a **separate copy** of the Omarchy A ext4 disk over transitional `virtio-mmio`.

## Prerequisites

- Local A4 work image at `disks/omarchy-a4-root-a4.raw` (gitignored — copy from your reconstructed rootfs; **never** point A4 experiments at `disks/omarchy-a4-root.raw`).
- Built `qemu-system-arm`, `zImage`, `s5l8930-apple-n90.qemu-ios-min.dtb`, and `kernel/initramfs-a4-rootfs.cpio.gz`.

## Boot command

```bash
A4_DISK=disks/omarchy-a4-root-a4.raw \
  ./scripts/run-a4-rootfs.sh --serial logs/a4-omarchy-manual.log
```

By default, `run-a4-rootfs.sh` passes `-drive if=none,id=hd0,file="$DISK",format=raw,readonly=off -device virtio-blk-device,drive=hd0` and masks 8 units known to stall on missing A4 hardware (`omarchy-powerd`, `ttyGS0`, `ttyAMA0`, `zram0`, `orchard-usb-network`, `usb0`). To force `multi-user.target` cleanly, add `systemd.unit=multi-user.target` via `--append`.

## What happens (verified in `logs/a4-omarchy-3.log`)

1. `simpledrm 1.0.0` initializes `4f700000.framebuffer` (`fb0: simpledrmdrmfb`) at `3.65 s`.
2. `virtio_blk` binds `/dev/vda` (`25165824` 512-byte sectors = `12.0 GiB`) at `4.30 s`.
3. `initramfs` mounts `/dev/vda` read-write and executes `switch_root /newroot /sbin/init`.
4. `systemd` prints `Welcome to Omarchy!`, waits briefly on `/dev/ttySAC0` (see Issue #5), starts `serial-getty@ttySAC0`, and stops at `omarchy-a login:`.

Be patient under single-core TCG: `NetworkManager` took 2m 34s in `a4-omarchy-3.log`, and `dbus-daemon` took 1m 51s in `a4-omarchy-graphical-3.log`.

Next: [05 · Towards an Interactive 640×960 Desktop](05-graphical-bringup.md).
