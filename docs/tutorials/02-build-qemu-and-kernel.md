# Tutorial 2: Build A4 QEMU and kernel

## Prerequisites
Host packages from `dependencies.lock` (Arch): git python3 make ninja meson pkg-config dtc clang lld bc bison flex cpio gzip.

## Commands
```bash
./scripts/bootstrap.sh
./scripts/build-qemu-a4.sh
./scripts/build-kernel-a4.sh
dtc -I dts -O dtb -o kernel/dts/s5l8930-apple-n90.qemu-ios-min.dtb kernel/dts/s5l8930-apple-n90.qemu-ios-min.dts
```

## Verify
- `build-qemu-ios/qemu-system-arm --version` (or `-M help | grep iPhone-4`)
- `kernel/build-linux-a4/arch/arm/boot/zImage` exists

## Notes
- Use `-j2`; do not run heavy parallel builds.
- Real flex is `/usr/bin/flex` on this host.

Next: [03-boot-a4-linux-shell.md](03-boot-a4-linux-shell.md).
