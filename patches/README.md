# Patches

- `patches/qemu/ipad1-linux-loader.patch` — qemu-ios `-M iPhone-4` Linux loader/DTB/initrd boot + virtio-mmio blk bring-up (applies to pinned qemu-ios commit in `dependencies.lock`).
- `patches/kernel/` — reserved for Linux kernel patches (none currently required; we use pinned archeYR `apple-n90` commit + config).

Regenerate qemu patch from the working qemu-ios checkout:
```sh
git -C qemu-ios diff --binary -- hw/arm/ipad1.c hw/arm/meson.build > patches/qemu/ipad1-linux-loader.patch
```
