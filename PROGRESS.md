# Omarchy A on Apple A4 — PROGRESS

Updated: 2026-12-30 (project start 07:05 local)

Objective: build & verify a local graphical VM capable of running OrchardLinux Omarchy A
(Arch Linux ARM armv7h + Labwc/Omarchy desktop) on the original Apple A4 class hardware
(iPhone 4 GSM, S5L8930), progress toward accurate A4 emulation, keep everything in this
folder, preserve existing files, never touch the physical iPhone.

## Status legend
- [x] verified by test on this machine (command output saved in logs/)
- [~] researched / designed, not yet verified here
- [ ] not started

## Milestones

### M0 — Investigation & project skeleton [x]
- Project tree: `downloads/ research/ logs/ scripts/ vm/ disks/ kernel/ rootfs/ run/ docs/ build-logs/`.
- Verified upstream facts: Omarchy A/Orchard supports A5–A13 only; no s5l8930/n90 anywhere in
  Orchard kernels; published armv7 root image `dev-20261229.1507`; issue OrchardLinux/orchard#927 open.
- Details: `docs/01-investigation.md`, research reports in `docs/research/`.

### M1 — Tooling: local QEMU ARM 11.2.0 without root [x]
- Downloaded Arch packages `qemu-system-arm`, `qemu-common`, `qemu-img`, `qemu-system-arm-firmware`
  (11.2.0-1) into `vm/pkgs/`, extracted to `vm/root/` (no system change, no sudo).
- `vm/root/usr/bin/qemu-system-arm --version` → QEMU 11.2.0 (runs with
  `LD_LIBRARY_PATH=vm/root/usr/lib QEMU_DATADIR=vm/root/usr/share/qemu`).
- **Verified limit:** `-M virt -cpu cortex-a8` is rejected: "Invalid CPU model: cortex-a8.
  The valid models are: cortex-a7, cortex-a15, max-v8, max". `-M virt -cpu cortex-a7` starts.
  So the primary VM is **generic ARMv7-A virt (cortex-a7 model, single core)**, NOT an A4 emulation.

### M2 — Root image artifact [x]
- Rootfs reconstructed from 137,474 ext4 files via `blocks-to-raw.py` + `scatter`, verified sha256.
- Sparse 12 GiB ext4 image `disks/omarchy-a4-root.raw` label `omarchy-vm` UUID `34e9ddbd-b886-48ac-ae7f-eba653f4a0e8`.
- Build log: `build-logs/reconstruct-root.out`, SHA: `logs/sha256-root.txt`.

### M3 — ARMv7 kernel + initramfs for QEMU virt [x]
- Alpine `linux-virt 7.3.11-0-virt` kernel + 830 modules; initramfs `kernel/initramfs-virt.cpio.gz` (18.2 MB).
- Boots with `console=ttyAMA0,115200 root=/dev/vda rw rootwait`.

### M4 — Boot to graphical desktop [x]
- QEMU 11.2.0 `virt` machine booted full Omarchy A rootfs via `virtio-blk /dev/vda`.
- greetd → labwc → quickshell pipeline operational; SSH key auth works (`tablet@127.0.0.1:2228`).
- Labwc + quickshell start; lock screen renders (screenshots in `docs/screenshots/`).
- Shell log confirms: `Configuration Loaded`, `session-locked=true`, `start-lock-shown`.

### M5 — Mouse/keyboard input, persistence, screenshots [x]
- Keyboard input: works after `systemctl stop omarchy-powerd` (EVIOCGRAB release); PIN entry works.
- PIN 123456: successfully unlocks lock screen (shell log: `secure=false` → `unlocked`).
- 640×960 resolution: pinned via `wlr-randr --output Virtual-1 --mode 640x960`; guest framebuffer 640×960 confirmed.
- Quickshell: stable on current boot (no SIGABRT crash); Qt 6.12.0/6.12.1 mismatch warning present.
- Screenshot: PPM/PIL confirmed 640×960 output from `vmctl.py screendump`.
- Persistence: disk is rw ext4; files survive reboots (evidence: old coredumps/shell state survived).

### M6 — Genuine A4 QEMU machine [~]
- qemu-ios (`blake-lucas/qemu-ios` caccc2bd, QEMU 11.0.5) checked out at `qemu-ios/`; built `build-qemu-ios/qemu-system-arm` (11.0.5, `-M iPhone-4` present).
- Implemented Linux loader in `qemu-ios/hw/arm/ipad1.c` (+148 lines, uncommitted): accepts `-kernel/-dtb/-initrd/-append`, loads zImage@`0x42000000`, DTB@`0x48000000`, initrd@top-of-RAM, sets `r0=0 r1=~0 r2=DTB PC=kernel`, requires `-dtb`.
- Minimal DTB compiled: `kernel/dts/s5l8930-apple-n90.qemu-ios-min.dtb` (RAM 0x40000000/0x20000000, VIC PL192 x4, timer 0xbf102000 irq6, UART0 0x82500000 irq0x16, earlycon `s5l`).
- Fixed QEMU link on Linux by linking libcrypto for iPod PKE (`hw/arm/meson.build`).

### M7 — Linux on A4 [x] (initramfs shell)
- Kernel: `kernel/linux-apple-n90` (archeYR/apple-n90 8e79d535, defconfig `s5l8930_defconfig`, clang/LLD `-j2`) built → `kernel/build-linux-a4/arch/arm/boot/{zImage,Image}` (9.6 MB / 24.8 MB), `make_rc=0`.
- Initramfs: `kernel/initramfs-a4.cpio.gz` (634 KB, static busybox + /init).
- **First boot proof** (`logs/a4-serial-1.log`, `logs/a4-m7-shell-proof.txt`): Linux 6.17.0-rc1+ armv7l booted on `-M iPhone-4`, `Machine model: Apple iPhone 4 (qemu-ios minimal)`, `earlycon: s5l0 at MMIO32 0x82500000`, `console [ttySAC0] enabled`, `/init` executed, BusyBox shell prompt `~ #`.
- Not yet: persistent rootfs/storage, display, input, networking, Omarchy userspace on A4.

## What works (tested)
- QEMU 11.2.0 local binary runs Omarchy A rootfs on `virt` machine (armv7h, 2 vCPU, 768 MB).
- Full boot: greetd → labwc → quickshell → lock screen.
- Lock screen renders; PIN 123456 unlocks it.
- 640×960 resolution attainable via `wlr-randr --output Virtual-1 --mode 640x960`.
- QMP interface functional: `vmctl.py status`, `screendump`, `key`, `text`, `move`, `click`, `quit`.
- Keyboard input reaches labwc after omarchy-powerd EVIOCGRAB release.
- Desktop loads after unlock (clock advances, UI responsive).
- TCG software rendering at 640×960 with `QT_QUICK_BACKEND=software WLR_RENDERER=pixman`.

## Problems / blockers
- **640×960 pinning**: mode is current after `wlr-randr` but reverts if QEMU GTK window resizes;
  fix: add `wlr-randr --output Virtual-1 --mode 640x960` to labwc autostart, or run once after boot.
- **omarchy-powerd EVIOCGRAB**: grabs /dev/input/event0/1/2 on boot; stops input until `systemctl stop omarchy-powerd`.
  Cleanest fix: mask via `systemd.mask=omarchy-powerd.service` in kernel cmdline, or stop+mask unit.
- **Qt 6.12.0/6.12.1 mismatch**: stock ALARM quickshell 0.3.2-1 built for Qt 6.12.0 against system Qt 6.12.1;
  warning present but no SIGABRT recurred in current boot.
- **Genuine A4 emulation**: 0% implemented; QEMU `virt` is generic ARMv7, not S5L8930/Cortex-A8.
- **Mouse/tablet input**: not fully verified; QMP `move`/`click` works after powerd stop, but tablet event1 mapping TBD.
- **Boot time**: ~220 s to SSH; unlock-to-desktop time ~11 s on optimized config.

## Subagents (Iceman, model opencode/iceman-free)
Completed reports copied to `docs/research/`:
- a4-boot-chain (limera1n/SHAtter, no checkm8 on A4; openiBoot; atoll-os/iphone4-linux)
- qemu-a8-machine (virt CPU allowlist; device recommendations; wlroots env)
- wlroots-software-gl (pixman vs GLES2+llvmpipe, QEMU display flags)
- orchard-sim (simulator internals; install layout; account/PIN; boot entries)
- alarm-kernel (ALARM linux-armv7 config lacks ARCH_VIRT)
- powerd input grab (mechanism: EVIOCGRAB on event0/1/2; fix: stop/mask omarchy-powerd)
- 640x960 mode + QML stall (fix: wlr-randr --output Virtual-1 --mode 640x960; zoom-to-fit-off)
Running: remnants2, omarchy-root2, a4-hw2, virt-a8.
Cancelled by harness earlier (replaced by fresh sessions): kernel-a4, omarchy-root, remnants, a4-hardware, qemu-install (qemu installed directly instead).

## Subagents (Iceman, model opencode/iceman-free)
Completed reports copied to `docs/research/`:
- a4-boot-chain (limera1n/SHAtter, no checkm8 on A4; openiBoot; atoll-os/iphone4-linux)
- qemu-a8-machine (virt CPU allowlist; device recommendations; wlroots env)
- wlroots-software-gl (pixman vs GLES2+llvmpipe, QEMU display flags)
- orchard-sim (simulator internals; install layout; account/PIN; boot entries)
- alarm-kernel (ALARM linux-armv7 config lacks ARCH_VIRT)
Running: remnants2, omarchy-root2, a4-hw2, virt-a8.
Cancelled by harness earlier (replaced by fresh sessions): kernel-a4, omarchy-root, remnants, a4-hardware, qemu-install (qemu installed directly instead).

---

## 2026-12-30 (evening) — M6 hardening + M9 input transport + site editorial

### M6 hardening — MMIO/IRQ collision resolved (verified)
- Moved transitional `virtio-mmio` block transport off the CHIPID overlap:
  - MMIO `0xBF500000` → `0x90000000` (free hole above DART2 window).
  - IRQ `0x30` (shared with `s5l8920.vxd`) → `0x7f` (VIC3 line 31, unused).
- DTS node `virtio_blk_mmio@90000000` updated (`interrupts = <0x1f>` on `vic3`).
- QEMU rebuilt; A4 initramfs shell still boots; rootfs boot still enumerates
  `virtio_blk virtio0: [vda] 25165824 512-byte logical blocks (12.0 GiB)`.
- Patch regenerated (`patches/qemu/ipad1-linux-loader.patch`, 247 lines) and
  `git apply --check` passes on pinned `caccc2bd`.
- Errata + memory-map docs updated; `0x8bf506000` confirmed a transcription
  error (real value `0xBF500000`, 32-bit).

### M9 input — virtio-input transport (implemented; kernel rebuild pending)
- Added 2nd virtio-mmio transport `0x90001000` IRQ `0x7e` (VIC3:30) for
  `virtio-keyboard-device` on `virtio-mmio-bus.1`.
- Added 3rd transport `0x90002000` IRQ `0x7d` (VIC3:29) for
  `virtio-mouse-device` on `virtio-mmio-bus.2`.
- DTS nodes `virtio_input_mmio@90001000`, `virtio_pointer_mmio@90002000`.
- Enabled `CONFIG_VIRTIO_INPUT=y` + `CONFIG_INPUT_EVDEV=y`; kernel zImage
  rebuild in `logs/kernel-input-build.log`.
- QEMU `info qtree` confirms two/three virtio-mmio buses and keyboard attach.
- NOT yet verified: `/dev/input/event*` and key/pointer events in guest.

### Website
- Editorial logo-first hero (eyebrow, 84px mark, clamp(4–8.5rem) title,
  one-line sub, primary CTA + View Repository, scroll cue).
- 56px header with single centered native Material search (⌘K), theme toggle,
  GitHub link; duplicate custom trigger removed.
- Below fold: M6–M9 linked strip, dual `-M iPhone-4`/`-M virt` output tabs,
  architecture/errata audit grid.
- Paper `#F4F1EA`/olive `#3F6212` light; obsidian `#0E100F`/lime `#A3E635` dark.
- `mkdocs build --strict` clean; internal-link checker 0 broken refs;
  manifest generator + tests pass.
