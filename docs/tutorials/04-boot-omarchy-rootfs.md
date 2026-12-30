# Tutorial 4: Boot Omarchy rootfs on A4

## Prerequisites
- Local A4 disk image (gitignored), e.g. `disks/omarchy-a4-root-a4.raw`.
- Built qemu/kernel/DTB/initramfs-rootfs.

## Command
```bash
A4_DISK=disks/omarchy-a4-root-a4.raw ./scripts/run-a4-rootfs.sh --serial logs/a4-omarchy-manual.log
```

## Verified so far
- Multi-user/login: `logs/a4-omarchy-3.log`
- Graphical target reached (no desktop proof): `logs/a4-omarchy-graphical-3.log`

## Not yet proven
- Interactive 640x960 desktop (greetd/labwc/quickshell).
