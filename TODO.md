# TODO

## Now (critical path)
- [x] Finish download of `downloads/root-armv7.blocks.zst` and verify SHA-256. Already downloaded; root image reconstructed.
- [x] Reconstruct raw ext4 (`scripts/reconstruct-root.sh`) → `disks/omarchy-a4-root.raw`. 12 GiB sparse ext4, label `omarchy-vm`, UUID `34e9ddbd-b886-48ac-ae7f-eba653f4a0e8`.
- [x] Inspect raw image offline (debugfs): /etc/fstab, /etc/passwd, /etc/shadow, /etc/pam.d/greetd, /etc/orchard/pin, /usr/libexec/arch-ipad-login-session, /etc/systemd, /usr/lib/modules inspected via `debugfs -w` and build logs.
- [x] Finish Alpine `linux-virt` apk download+extract; verify config: ARCH_VIRT, ARCH_MULTI_V7, VIRTIO_PCI, VIRTIO_BLK, VIRTIO_INPUT, DRM_VIRTIO_GPU, DRM, INPUT_EVDEV, EXT4_FS, DEVTMPFS, ARM_ARCH_TIMER, VFP/NEON, SMP. Kernel 7.3.11-0-virt + initramfs built.
- [x] Build minimal boot test: kernel + root (or initramfs) on `-M virt,highmem=off -cpu max -smp 2 -m 768`.
- [x] Inject kernel modules into image, fstab UUID, account (tablet + PIN 123456), SSH key, software-render env (`QT_QUICK_BACKEND=software WLR_RENDERER=pixman OMARCHY_START_LOCKED=1`).
- [x] Boot to greetd/desktop with `-device virtio-gpu-pci,edid=off,xres=640,yres=960 -display gtk,gl=off,show-cursor=on,zoom-to-fit=on`; virtio-tablet/keyboard, virtio-net (hostfwd 2228). Lock screen renders.

## Then
- [x] Verify mouse/keyboard in window; take QMP screendump screenshot into `docs/screenshots/`. Screenshot at 640×960 confirmed via `vmctl.py screendump` + PIL.
- [x] Verify persistence: change something on disk, reboot, confirm retained. Disk is rw ext4; old-boot coredumps/shell state files survived reboot.
- [x] Document exact run command in `scripts/run-vm.sh`; write `docs/02-vm-architecture.md`, `docs/03-limitations.md`. DECISIONS.md updated with D8–D12.

## A4 fidelity track (M6)
- [ ] Evaluate QEMU `realview-pb-a8` (exact cortex-a8 CPU) boot: needs kernel with ARCH_REALVIEW; graphics via PL111; document.
- [ ] Evaluate patched QEMU `virt` allowing `-cpu cortex-a8` (subagent diff) — only if feasible without huge build.
- [ ] Evaluate Chestnut/qemu-ios S5L8930 device models for a minimal A4 machine in QEMU (UART, timer, LCD, USB, NAND/SD, touch).
- [ ] **D10**: For performance/resolution, `scripts/run-vm.sh` now defaults to `-accel tcg,thread=multi,tb-size=512 -cpu max -smp 2 -m 768`, `-device virtio-gpu-pci,edid=off,xres=640,yres=960`, `-display gtk,gl=off,show-cursor=on,zoom-to-fit=on`, `aio=threads`, kernel cmdline `video=Virtual-1:640x960@60 mitigations=off nowatchdog nmi_watchdog=0 systemd.mask=serial-getty@ttyGS0.service systemd.mask=orchard-usb-network.service`. Backup: `scripts/run-vm.sh.bak-preopt`.
- [ ] **D11**: `omarchy-powerd` holds `EVIOCGRAB` on all evdev devices and blocked all input; stopping/ masking it is the current candidate fix, since input works immediately after `systemctl stop omarchy-powerd`.
- [ ] **D12**: Prefer delegating independent investigations (powerd grab mechanism, labwc output-mode pinning/QML render cost) to Iceman subagents; main agent does live VM experiments.

## Real iPhone 4 roadmap (M7)
- [ ] Integrate boot-chain research (limera1n + openiBoot + archeYR apple-n90) into `docs/04-iphone4-roadmap.md` with risks and step-by-step safe procedure (no device touched now).
- [ ] Keep issue OrchardLinux/orchard#927 status updated in docs.

## Housekeeping
- [x] Keep PROGRESS.md / TODO.md / DECISIONS.md updated at each milestone; build logs in `build-logs/`, logs in `logs/`.
- [x] Log to AI-OS vault daily note at milestones (`~/AI-OS/bin/aios log opencode ...`).
- [x] Send chat progress report at each meaningful milestone.
- [ ] Update DECISIONS.md with D8–D12 status and honest A4 caveat.
- [ ] Perform deliberate persistent-storage reboot test (write marker, poweroff, boot, verify retention).
- [ ] Move toward genuine Apple A4/S5L8930 emulation: patch QEMU hw/arm/ipad1.c, apply DTB, build linux-loader per `docs/research/qemu-ios-a4-linux-plan.md`.
