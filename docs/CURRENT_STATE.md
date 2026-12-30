# Current State (2026-12-30)

## Verified
- `scripts/run-a4.sh` path can boot A4 initramfs shell (`logs/a4-serial-1.log`).
- `scripts/run-a4-rootfs.sh` path can boot Omarchy rootfs to login (`logs/a4-omarchy-3.log`).
- Graphical target reached with aggressive service masks (`logs/a4-omarchy-graphical-3.log`), but session is only serial login prompt.

## Active local changes
- `scripts/run-a4-rootfs.sh` defaults to `disks/omarchy-a4-root-a4.raw` (A4-safe disk separation).
- New reproducibility/docs files added (this commit).

## Blockers
- No greetd/labwc/quickshell desktop evidence on A4.
- No A4 input devices in guest.
- Rootfs boot depends on local disk image not in repo.
- Generic virt fallback not revalidated after A4 work.

## Next engineering steps
1. Inspect enabled display-manager/greeter/session units inside A4 rootfs image.
2. Boot with serial console interactive and capture `systemctl status` / journal for greetd/labwc/quickshell.
3. Add A4-visible input path (transitional virtio-input or real device model).
4. Confirm simplefb mode/format matches userspace expectations.
