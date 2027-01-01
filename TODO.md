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

## A4 fidelity track (M6/M7)
- [x] Patch qemu-ios `ipad1.c` for Linux loader (`-kernel/-dtb/-initrd/-append`); boot A4 Linux shell.
- [x] Move transitional virtio-mmio off CHIPID `0xBF500000` / IRQ `0x30` to `0x90000000` / IRQ `0x7f`; regenerate patch.
- [x] Add virtio keyboard/mouse transports (`0x90001000`/`0x7e`, `0x90002000`/`0x7d`) with `force-legacy=false`.
- [ ] Replace transitional virtio-mmio/simplefb with A4-native devices where feasible (display/LCD, NAND, USB/touch).

## M8/M9 (A4 desktop + input)
- [x] Boot Omarchy A rootfs on `-M iPhone-4` to multi-user/login/graphical target.
- [x] Verify guest evdev input (`/dev/input/event*`) and QMP key/pointer delivery.
- [x] Unlock Quickshell lock screen via virtio keyboard (PIN 123456) and capture desktop proof.
- [x] Write on-disk proof file, clean shutdown, confirm file via host-side read-only `debugfs`.
- [x] Verify proof file on a fresh second A4 boot (persistence across boot). Boot9 reached graphical target then clean guest reboot (`logs/a4-m9-persist-boot9-20261231-112549.log`); boot10 mounted disk ro inside guest and confirmed `/home/tablet/a4-desktop-proof.txt` exists (size 0, uid 1000, Dec 30 2026) (`logs/a4-m9-persist-boot10-proof-20261231-112549.log`).
- [ ] Network inside A4 guest (if feasible).

## Physical iPhone 4 (N90AP) — broken Home/Power buttons (PREREQ for physical bring-up)

**Status:** NOT SOLVED. No Apple USB device currently enumerated on this host (`lsusb` no Apple VID; `idevice_id -l` no device; `irecovery` not installed; pymobiledevice3 not installed). This is a prerequisite track, separate from QEMU A4 VM milestones.

- [ ] **USB/host state (owner: bring-up operator).** When device is connected, capture read-only USB state (`lsusb -v`, `idevice_id -l`, `ideviceinfo`, `irecovery -q` if installed). Record mode (normal/recovery/DFU/WTF) by USB VID/PID evidence; do not guess.
- [ ] **Normal-mode software path (owner: bring-up operator; depends on device enumerating in normal iOS).** Check if `ideviceenterrecovery` / pymobiledevice3 diagnostics can enter recovery from a healthy normal-mode session (read-only/reversible check only). DFU is not equivalent to recovery.
- [ ] **Buttonless DFU/BootROM research (owner: research).** Verify N90AP/S5L8930 applicability of limera1n vs SHAtter entry requirements. Do not invent buttonless DFU support; confirm whether any supported route avoids physical Home/Power presses.
- [ ] **Hardware signal simulation (owner: hardware/research; depends on verified board evidence).** Find verified N90AP board schematics/button-flex pinouts. Rank reversible, non-invasive experiments (dock/flex test points, external switch) to electrically simulate Home/Power signals. No soldering/destructive steps without explicit approval and verified pinout.
- [ ] **Orchard/m1n1 chain (owner: bring-up; depends on usable bootloader/DFU/pwned DFU state).** Once in a usable state, follow Orchard/m1n1 RAM-only path: pwned DFU/bootloader as applicable → RAM-only m1n1 → Linux kernel → serial shell. No NAND writes, no restore, no persistent bootloader install.
- [ ] **Safety gate (all).** No restore, no erase, no NAND writes, no persistent bootloader/storage modification. RAM-only only. Physical-device evidence kept separate from QEMU evidence.

## Real iPhone 4 roadmap (later)
- [ ] Integrate boot-chain research (limera1n + openiBoot + archeYR apple-n90) into `docs/04-iphone4-roadmap.md` with risks and step-by-step safe procedure (no device touched now).
- [ ] Keep issue OrchardLinux/orchard#927 status updated in docs.

## M10 (performance)
- [x] Baseline boot timing extraction from existing A4 logs (`scripts/measure-a4-boot.py`, `benchmarks/a4-boot-timings-2026-12-31.{md,json}`).
- [x] Controlled 3x3 A/B measured (`benchmarks/a4-ab-20270101-010606/report.md`): B-network-masked graphical median 125.31s vs A-original 145.12s (~13.7% faster), login 143.77s vs 188.19s (~23.6% faster), n=3 each, same kernel/DTB/initrd/disk. Caveat: no clean guest shutdown in any trial (shutdown-timeout/QMP quit); wall_s polluted.
- [x] Repeatable host-side wall-clock/CPU/RAM measurement wrapper for A4 boots (`scripts/bench-a4-boot-run.py`, `scripts/bench-a4-boot-ab.sh`).
- [x] Clean guest shutdown proof on A4 (2027-01-01): `a4.autopoweroff=1` initramfs flag installs transient /run systemd unit that powers off after graphical.target is active (no disk modification). Evidence: `logs/a4-m10-autopoweroff-20270101-102341.log`, `logs/a4-m10-autopoweroff-h1-20270101-103535.log`, `benchmarks/a4-m10-autopoweroff-h1-20270101-103535.json` (`shutdown_clean_markers: True`, filesystems detached, "System halted instead"). Harness updated (autopoweroff mode, reboot not counted clean).
- [ ] Re-run M10 3x3 A/B with clean-shutdown mode (deferred; host pressure).
- [ ] Input responsiveness measurement.

## Housekeeping
- [x] Keep PROGRESS.md / TODO.md / DECISIONS.md updated at each milestone; build logs in `build-logs/`, logs in `logs/`.
- [x] Update README / CURRENT_STATE / ROADMAP / gallery / errata to match verified M8/M9 A4 desktop evidence.
- [ ] M11 fresh-clone end-to-end boot verified; release notes/tag for verified milestones.
