# Omarchy A on Apple A4 — PROGRESS

## 2027-01-01 — M10 clean-shutdown proof (local)

- **M10 status:** COMPLETE (local proof). The 3x3 A/B rerun with clean-shutdown mode is deferred supplementary benchmarking, not a blocking acceptance criterion.
- **Root cause (evidence-backed):** A4 graphical boot under TCG single-core starved the guest (labwc soft lockups; serial login/poweroff command never executed). `softlockup_panic=0` avoided panic/restart but not starvation. QMP `system_powerdown` is iOS-gesture/no-op for this Linux guest; ctrl-alt-del fallback caused reboot. See `logs/a4-m10-clean-shutdown-20270101-084444.log`, `logs/a4-m10-clean-shutdown-20270101-085614.log`.
- **Fix (61be8d7):** `a4.autopoweroff=1` kernel cmdline flag in `scripts/build-initramfs-a4-rootfs.sh` installs a transient `/run` systemd unit (tmpfs, no disk modification) that waits for `graphical.target` to be active, then runs `systemctl poweroff --no-wall`. `scripts/bench-a4-boot-run.py` supports autopoweroff mode and no longer counts reboot as clean. `scripts/run-a4-rootfs.sh` keeps `softlockup_panic=0`.
- **Clean-shutdown evidence (2 proofs):**
  - `logs/a4-m10-autopoweroff-20270101-102341.log` (manual QEMU, autopoweroff): reached graphical/login prompts, clean systemd shutdown, filesystems detached, `reboot: Power off not available: System halted instead`.
  - `logs/a4-m10-autopoweroff-h1-20270101-103535.log` + `benchmarks/a4-m10-autopoweroff-h1-20270101-103535.json` (harness): `shutdown_clean_markers: True`, `shutdown_mode=guest_autopoweroff`, filesystems detached.
- **Untracked artefacts inspected (preserved):** `benchmarks/a4-ab-20261231-234226/summary.json` (aborted empty A/B, `[]`); `logs/a4-m10-clean-shutdown-fast-20270101-101835.log` (early-boot kill, no login/shutdown); `logs/a4-m10-autopoweroff-h2-20270101-104348.log` (interrupted by host-stability stop at login-prompt stage; no shutdown reached). None invalidate the two clean proofs.
- **Commits:** `61be8d7` (fix+proof), `67a4c63` (changelog).

Updated: 2026-12-31 (project start 2026-12-30 07:05 local)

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

---

## 2026-12-31 — M9 verified: input + visible, unlocked, interactive desktop on `-M iPhone-4`

All results below are from the genuine qemu-ios `-M iPhone-4` machine (no `-M virt`).

### Modern virtio-mmio transports (QEMU)
- Linux `virtio_input_probe()` rejects legacy virtio-mmio with `-ENODEV`
  (`VIRTIO_F_VERSION_1` required). `qemu-ios/hw/arm/ipad1.c` now creates all
  three transports (`0x90000000`/IRQ `0x7f` block, `0x90001000`/IRQ `0x7e`
  keyboard, `0x90002000`/IRQ `0x7d` pointer) with `force-legacy=false`.
- Rebuilt `qemu-system-arm`; `virtio-blk` still enumerates
  `virtio_blk virtio0: [vda] 25165824 512-byte logical blocks (12.9 GB/12.0 GiB)`.
- Patch `patches/qemu/ipad1-linux-loader.patch` regenerated from `qemu-ios`
  (`git apply --check` passes on pinned `caccc2bd`).

### Input verified (probe initramfs)
- `logs/a4-input-devices-probe.log`: `QEMU Virtio Keyboard` →
  `/dev/input/event0`, `QEMU Virtio Mouse` → `/dev/input/event1`;
  `/proc/bus/input/devices` lists handlers `kbd leds event0` / `event1`
  (in a block-less probe they enumerate as virtio0/virtio1; with the rootfs
  disk attached they are virtio1/virtio2 behind virtio0).
- `logs/a4-input-events-probe.log`: QMP `input-send-event` → guest evdev:
  - `event0`: KEY_A (type 1, code 30) press/release, KEY_B (code 48) press/release
  - `event1`: REL_X +15 (0x0f), REL_Y -7 (0xfffffff9), BTN_LEFT (0x110) press/release

### Full Omarchy A session on A4 (boot 8)
- Serial: `logs/a4-omarchy-graphical-8.log`; guest journal:
  `logs/a4-omarchy-graphical-8-journal.txt`.
- `simpledrm` 640×960 fb0 at `0x4f700000`; rootfs cleanly mounted r/w.
- Journal timeline (serial monotonic): `seatd` started 161.7 s; `greetd`
  autologin `pam_unix(greetd-autologin:session): session opened for user
  tablet(uid=1000)` 182.8 s; `Started Session c1 of User tablet` 203.7 s;
  `seatd`: `New client connected (pid: 282, uid: 1000)` / `Added client 1 to
  seat0` / `Opened client 1 on seat0` 251.4–253.2 s (labwc).
- Framebuffer captured with QMP `pmemsave` of guest phys `0x4F700000`
  (2,457,600 bytes, `a8r8g8b8`, stride 2560) and converted 1:1 to PNG:
  - labwc startup cover (Omarchy mark) at wall +4:48 after launch
  - Quickshell lock screen at wall +9:06 (`docs/screenshots/a4-lock-screen.png`):
    clock, date, lock icon, 6 PIN boxes, numeric keypad
  - PIN `123456` sent via QMP `input-send-event` (virtio keyboard): boxes fill
    (`docs/screenshots/a4-lock-pin-filled.png`); PAM check takes ~60–70 s
    under TCG; unlocked desktop at wall +11:23 (`docs/screenshots/a4-desktop.png`):
    top panel (clock, status icons), five desktop icons (Camera, Firefox,
    Omacalc, Omactivity, Omaweb), three-icon dock.
  - `Super+Return` → `uwsm-app -- foot` (journal `Started app-foot-…scope` at
    875.9 s): maximized foot terminal. Typed `uname -r` → `6.17.0-rc1+`
    (`docs/screenshots/a4-terminal-uname.png`); `touch a4-desktop-proof.txt`,
    `sync`, `ls -l a4-desktop-proof.txt` → `-rw-r--r-- 1 tablet tablet 0 Dec 30
    08:59 a4-desktop-proof.txt` (`docs/screenshots/a4-terminal-proof.png`).
    Host-side read-only `debugfs` confirms `/home/tablet/a4-desktop-proof.txt`.
  - Clean shutdown from the terminal: `systemctl poweroff` → journal
    `poweroff requested from client PID 2079 ('systemctl')` at 1055.5 s, greetd
    and seatd stopped, sessions closed, `systemd-shutdown[1]: All filesystems …
    detached`, `Powering off.` → `reboot: Power off not available: System
    halted instead` (A4 machine has no poweroff device; QEMU closed via QMP
    `quit`). After labwc exits its stderr shows on VT1 (Xwayland binary absent,
    blur unsupported, non-immediate buffer release warning):
    `docs/screenshots/a4-shutdown-labwc-log.png`.
- Wall-clock, single-core TCG: launch → lock screen ≈ 9 min, → unlocked desktop
  ≈ 11 min. No benchmark numbers claimed (M10 still open).

### M9 persistence verified (fresh second boot, inside guest)
- Fresh boot (boot 9) used the existing A4 launcher/config: `./scripts/run-a4-rootfs.sh --serial logs/a4-m9-persist-boot9-20261231-112549.log` plus `-qmp unix:/tmp/a4-persist-boot9.qmp,server,nowait` (same QEMU `build-qemu-ios/qemu-system-arm`, same kernel/DTB/initrd, same `disks/omarchy-a4-root-a4.raw` rw virtio-blk, same append/masks/devices).
- Boot 9 reached `Graphical Interface` / `omarchy-a login:` on serial (`logs/a4-m9-persist-boot9-20261231-112549.log`). A controlled guest reboot (Ctrl+Alt+Del via QMP input) produced clean shutdown evidence before restart: `Reached target System Reboot` / `All filesystems unmounted` / `EXT4-fs (vda): re-mounted ... ro` / `All filesystems, swaps, loop devices, MD devices and DM devices detached` / `systemd-shutdown[1]: Rebooting.` / `reboot: Restarting system` (`s5l8930_restart`).
- Fresh inside-guest proof (boot 10): same `-M iPhone-4` machine/QEMU/kernel/DTB/disk, busybox initramfs (`/tmp/a4-proof-initramfs.cpio.gz`, not in repo) mounted `/dev/vda` read-only and read the file from inside guest. Evidence: `logs/a4-m9-persist-boot10-proof-20261231-112549.log` — `MOUNT_OK`, `PROOF_FILE_EXISTS=yes`, `ls -la /mnt/home/tablet/a4-desktop-proof.txt` → `-rw-r--r-- 1 1000 1000 0 Dec 30 2026 /mnt/home/tablet/a4-desktop-proof.txt`, `PROOF_SIZE_BYTES=0`, `UMOUNT_DONE`, `Power off not available: System halted instead`.
- No backup files touched; root disk not deleted/recreated/resized/manually modified.

### M10 baseline (started)
- Added `scripts/measure-a4-boot.py` (log-only, read-only) and baseline artifacts `benchmarks/a4-boot-timings-2026-12-31.{md,json,txt}`.
- Boot-8 journal deltas (kernel_start=39.100s): D-Bus 148.334s (+109.234s), graphical target 178.097s (+138.997s), greetd session 182.794s (+143.694s), seatd client 253.223s (+214.123s), foot 875.850s (+836.750s). Boot-9 serial shows slower early boot (init 14.380s vs 5.630s boot-8) and NetworkManager start job visible for minutes before graphical target.
- A/B (2026-12-31): added NetworkManager/ModemManager/bluetooth/iwd/wpa_supplicant/avahi-daemon masks to `scripts/run-a4-rootfs.sh` default append (no A4 network; matches graphical-3 mask set). Boot-11 (`logs/a4-m10-boot11-netmasks-20261231-182940.log`) reached login prompt ~3m11s wall clock (init 4.390s) vs boot-9 ~7m01s (init 14.380s). One sample each; TCG/host-load variance is large — repeat needed. Boot-11 was SIGTERM-killed after measurement (not clean guest shutdown; ext4 journal recovery expected).
- No host CPU/RAM/input-latency numbers yet.
- Added controlled benchmark harness: `scripts/bench-a4-boot-run.py` (serial marker timestamps + host CPU/RSS/load samples + QMP clean shutdown JSON) and `scripts/bench-a4-boot-ab.sh` (3x3 A/B, config A=original append, config B=network-masked; identical kernel/DTB/initrd/disk). `scripts/run-a4-rootfs.sh` now auto-creates a repo-local libsndio.so.7 compat shim when needed (build dir, no system changes).
- Recovery boot `logs/a4-m10-recovery-boot12-20261231-231029.log` reached graphical target but no serial login prompt appeared; the harness process was killed by a 900s tool-timeout before clean shutdown (no JSON result, no clean-shutdown markers) — disk left dirty again. Harness patched to trigger clean shutdown 60s after graphical target when login prompt is absent; recovery boot 13 started with clean-shutdown handling.
- Recovery boot 13 (`logs/a4-m10-recovery-boot13-20261231-232646.log`, `benchmarks/a4-m10-recovery-boot13-20261231-232646.json`) timed out: init 6.68s kernel / 10.21s host, graphical target reached in log but harness missed it (tail_new advanced past partial line) so no clean shutdown was requested; exit 0 after QEMU timeout, disk left dirty.
- A/B runner (`scripts/bench-a4-boot-ab.sh`, `benchmarks/a4-ab-20261231-234226/`) failed: t1 missed graphical for same bug; manual intervention killed harness but left QEMU on disk; watcher then started overlapping QEMU trials (disk contention twice). Contenders killed, old QEMU powerdown sent but guest did not shut down; QEMU quit via QMP. `e2fsck -n disks/omarchy-a4-root-a4.raw` (read-only) shows dirty journal/orphan_present and small free-block/inode count mismatch (no repair run). Recovery boot 14 started with fixed harness to replay journal and get a clean shutdown before any further A/B.
- Blocker observed: some boots reach graphical target but no serial `omarchy-a login:` appears and QMP `system_powerdown` did not produce guest shutdown in t1; needs investigation (serial getty / guest stuck / A4 powerdown path).
- Recovery boot 14 (`logs/a4-m10-recovery-boot14-20261231-234809.log`, `benchmarks/a4-m10-recovery-boot14-20261231-234809.json`) again reached multi-user+graphical in log but harness missed markers due to ANSI color codes inside "Reached target ..." lines; timed out at 900s, no clean shutdown. Harness fixed for ANSI stripping (`e349129`) and given ctrl-alt-del/powerdown retry fallback.
- Recovery boot 15 started (`logs/a4-m10-recovery-boot15-20260101-000609.log` target) with fixed harness; A/B blocked until clean recovery confirmed.

### Still open
- Native S5L8930 display/NAND/USB/touch drivers; network inside A4 guest.
- M10 optimization + host-side metrics; M11 fresh-clone E2E automation.

### Website
- Deployed commit `3533512` (Pages + CI green): hero is the centered `A4 LAB`
  lockup (`ch-*`), header carries Bring-up Guide, GitHub, search (220 px with
  magnifier at `left: 10px`), and the working theme toggle; mobile shows the
  dedicated magnifier opening the full-screen Material search dialog.
- Recovery boot 15 (`logs/a4-m10-recovery-boot15-20270101-000814.log`) reached Multi-User + Graphical + Login Prompts (init 4.25s, ext4 5.74s, graphical queued 20.26s kernel). Harness did not auto-shutdown; manual QMP ctrl-alt-del was sent but I accidentally killed QEMU with `pkill -f` matching the QMP socket path (disk left dirty). Boot 16 aborted early (harness replaced). Boot 17 (`logs/a4-m10-recovery-boot17-20270101-002057.log`, `benchmarks/a4-m10-recovery-boot17-20270101-002057.json`) detected graphical/multi-user correctly (init 4.41s/6.35s host, graphical+multi-user 127.36s host) and fired shutdown fallbacks, but guest did not power off (no system_powerdown wiring in ipad1; ctrl-alt-del ineffective here) -> shutdown timeout, QEMU quit, disk dirty.
- Boot 18 (`logs/a4-m10-recovery-boot18-20270101-004337.log`) reached login prompt; harness serial-socket login (tablet/omarchy) worked but sudo command echo was garbled / did not execute; QEMU manually quit. Harness changed to `echo omarchy | sudo -S systemctl poweroff --no-wall`.
- Boot 19 (`logs/a4-m10-recovery-boot19-20270101-005120.log`, `benchmarks/a4-m10-recovery-boot19-20270101-005120.json`) captured markers (init 4.47s/6.35s host, multi-user 121.21s, graphical 123.26s, login prompt 186.83s host) but serial password timing missed ("login timed out after 60 seconds"); no clean shutdown.
- Boot 20 (`logs/a4-m10-recovery-boot20-20270101-005937.log`) reached login then rebooted hard (init appeared twice; no systemd-shutdown markers) after ctrl-alt-del fallback; not clean. Clean guest shutdown remains unsolved (ipad1 no QMP powerdown; virtio ctrl-alt-del not producing clean systemd shutdown; serial automation unreliable).
- Controlled 3x3 A/B completed (`benchmarks/a4-ab-20270101-010606/`, 6/6 trials, one at a time, same kernel/DTB/initrd/disk):
  - A-original graphical median 145.12s host (141.72-145.82), login 188.19s (180.68-201.19).
  - B-network-masked graphical median 125.31s host (123.28-127.36), login 143.77s (141.73-143.77).
  - Delta: B ~19.8s faster to graphical (~13.7%), ~44.4s faster to login (~23.6%); init identical (~4.1s kernel / ~6.4s host).
  - No clean guest shutdown in any trial (all shutdown-timeout/QMP quit; `wall_s` polluted by 240s timeout). Small n=3, TCG/host-load noise, dirty-journal boots. See `benchmarks/a4-ab-20270101-010606/report.md`.
