# Patch Management

## qemu-ios
- Canonical patch: `patches/qemu/ipad1-linux-loader.patch`
- Pinned base commit: `caccc2bd009c066718695ef20ac83e3541c45fcb`

Regenerate:
```bash
git -C qemu-ios diff --binary -- hw/arm/ipad1.c hw/arm/meson.build > patches/qemu/ipad1-linux-loader.patch
```

Test apply:
```bash
git clone --shared qemu-ios /tmp/qemu-ios-clean
cd /tmp/qemu-ios-clean && git checkout caccc2bd009c066718695ef20ac83e3541c45fcb
git apply --check $PROJECT_ROOT/patches/qemu/ipad1-linux-loader.patch
```

## Kernel
No local kernel source patch currently tracked; kernel changes are represented by pinned upstream commit + config + DTS in this repo.
