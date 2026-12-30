# Kernel Build (A4)

## Source
- Repo: `https://github.com/archeYR/linux.git`
- Branch: `apple-n90`
- Pinned commit: `8e79d535d2068ae9b9475d2e6850a6edd67fad5b`

## Config
- `kernel/config/s5l8930-a4-build.config` (copied to `kernel/build-linux-a4/.config` by bootstrap)

## Build
```bash
./scripts/build-kernel-a4.sh
```
Script sets:
- `ARCH=arm LLVM=1 LLVM_IAS=1`
- `PATH=/usr/bin:/bin`, `LEX=/usr/bin/flex` (avoids local flex wrapper)
- `-j2` by default

## Outputs
- `kernel/build-linux-a4/arch/arm/boot/zImage`
- `kernel/build-linux-a4/arch/arm/boot/Image`
