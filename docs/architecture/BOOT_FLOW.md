# Boot Flow (A4 path)

## Implemented / tested
1. `scripts/run-a4.sh` or `scripts/run-a4-rootfs.sh` launches `build-qemu-ios/qemu-system-arm -M iPhone-4`.
2. `hw/arm/ipad1.c` (`s5l8930_load_linux`) loads:
   - zImage at DRAM+0x02000000 (`0x42000000` for 512MB base at `0x40000000`)
   - DTB at DRAM+0x08000000 (`0x48000000`)
   - initrd near top of RAM (4K aligned)
3. Loader patches DTB `/chosen` (`bootargs`, `linux,initrd-start/end` when initrd present).
4. CPU reset state is set (`r0=0`, `r1=~0`, `r2=dtb`, PC=kernel entry).
5. Kernel boots (earlycon UART `s5l,0x82500000`, console `ttySAC0`).
6. Initramfs `/init` runs (smoke test) or rootfs systemd starts.

## Evidence
- `logs/a4-serial-1.log`: kernel banner + BusyBox shell.
- `logs/a4-omarchy-3.log`: Omarchy multi-user/login.
- `logs/a4-omarchy-graphical-3.log`: graphical target reached/login prompt.
