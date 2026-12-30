# QEMU iPhone 4 / A4 machine (qemu-ios)

## Upstream base
- Repo: `https://github.com/blake-lucas/qemu-ios`
- Pinned commit: `caccc2bd009c066718695ef20ac83e3541c45fcb` (`dependencies.lock`)

## Local patch
- `patches/qemu/ipad1-linux-loader.patch`
- Modifies: `hw/arm/ipad1.c`, `hw/arm/meson.build`

### What the patch adds
- Direct Linux boot for `-M iPhone-4`: loads zImage/DTB/initrd, sets CPU registers, patches DTB chosen/bootargs.
- Transitional virtio-mmio block device mapping for rootfs bring-up.
- Meson link fix for libcrypto (iPod PKE build dependency in this qemu-ios tree).

## Build
Use `./scripts/bootstrap.sh` then `./scripts/build-qemu-a4.sh`.

## Run
- Initramfs: `./scripts/run-a4.sh`
- Omarchy rootfs: `./scripts/run-a4-rootfs.sh`

## Evidence
- `logs/qemu-smoke.log` / local smoke: `-M iPhone-4` accepts kernel/dtb/initrd.
- `logs/a4-serial-1.log`: Linux shell reached.
