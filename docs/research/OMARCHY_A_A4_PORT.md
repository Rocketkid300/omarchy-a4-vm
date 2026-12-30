# OMARCHY A on Apple A4 — Port Evidence / Plan (working)

## Confirmed (tested in this project)
- Official Omarchy A ARMv7 rootfs artifact is already present/reconstructed locally: `disks/omarchy-a4-root.raw` (12 GiB sparse ext4), verified backup `disks/backups/omarchy-a4-root.orig-20261230.raw`, working copy `disks/omarchy-a4-root-work.raw`. Reconstruction tooling: `scripts/reconstruct-root.sh`, `scripts/blocks-to-raw.py`. (M2, earlier)
- Generic ARM virt VM booted Omarchy userspace earlier (fallback path). A4 path is separate.
- Genuine A4 machine (`qemu-ios` blake-lucas, `-M iPhone-4`, S5L8930) boots Linux 6.17.0-rc1+ (archeYR apple-n90 8e79d535, clang/LLD) to BusyBox initramfs shell over UART (`ttySAC0`). Evidence: `logs/a4-serial-1.log`, `logs/a4-m7-shell-proof.txt`.
- Same A4 machine boots the Omarchy A rootfs from virtio-mmio block (`/dev/vda`) to systemd multi-user target and `omarchy-a login:` prompt. Evidence: `logs/a4-omarchy-3.log` (`Welcome to Omarchy!`, `Reached target Multi-User System`).
- CPU/ISA confirmed by probe: `Hardware: Samsung S5L8930`, ARMv7 vfp/neon/vfpv3. So armv7h userspace ISA is compatible at CPU-feature level.
- RAM visible: ~491 MB (`MemTotal 490700 kB`) from 512 MB configured.
- Display path present: simple-framebuffer DTB at A4 LCD buffer `0x4F700000` (640x960x32 a8r8g8b8) gives `fb0` (`logs/a4-probe-fb.log`). A4 qemu-ios also has display model.
- Storage bring-up path present (transitional): virtio-mmio blk at `0xBF500000` IRQ 0x30 exposes `/dev/vda` (`logs/a4-probe-vda.log`). Not A4-native storage.

## Not yet confirmed / assumptions
- Interactive Omarchy desktop (labwc/quickshell/greetd) at 640x960 on A4: NOT demonstrated. Graphical boot attempts running/slow; earlier stall was NetworkManager/hostname start jobs.
- Input on A4: no Linux input devices exposed yet (probe showed empty `/sys/class/input`); qemu-ios has multitouch/USB HID models but not wired into Linux DTB/driver path.
- A4-native persistent storage (NAND/FMSS/SDIO) for Linux: not wired/verified. virtio-mmio is a bring-up compromise.
- Network on A4: no usable net device; qemu-ios build lacks user-net backend.
- 512 MB sufficiency for full Omarchy desktop: unproven (likely tight).
- Orchard platform services on A4: need masks/adaptation; powerd/ttyGS0/ttyAMA0/zram0/usb0/orchard-usb-network masked.

## Next concrete steps
1. Get graphical target to greetd/labwc/quickshell on A4 (mask slow services, inspect journal/serial failures).
2. Wire Linux-visible input (USB HID or multitouch DT) and test unlock.
3. Confirm fb0/simpledrm path works with wlroots/labwc; capture screenshot.
4. Replace/justify transitional virtio-blk with A4-native storage story where feasible.
5. Measure boot/RAM and prune services for 512 MB.
