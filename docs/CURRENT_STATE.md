# Current State

<div class="a4-meta-bar">
  <span><strong>Verified:</strong> 2027-01-01</span>
  <span><strong>Base commit (main):</strong> <code>65e5094</code> (M9 pushed)</span>
  <span><strong>Local commits (unpublished):</strong> <code>49313f6</code>, <code>0b3c79d</code>, <code>e349129</code>, <code>2d419ec</code>, <code>9c0c2d3</code>, <code>264ee92</code></span>
  <span><strong>Branch model:</strong> feature branch → fast-forward / PR to <code>main</code></span>
</div>

`-M iPhone-4` boots the real Omarchy A ARMv7 userspace to graphical target with 640×960 framebuffer output observed (transitional `simpledrm`/virtio-mmio path). **M9 persistence is COMPLETE (local proof):** proof file survived clean shutdown and was read back on a fresh boot (`logs/a4-m9-persist-boot9-20261231-112549.log`, `logs/a4-m9-persist-boot10-proof-20261231-112549.log`). **M10 is COMPLETE (local proof):** controlled 3x3 A/B boot-marker measurement on real `-M iPhone-4` (network-service masks vs original) shows B reached graphical/login faster in all 3 trials (no A/B overlap; boot markers measured, not end-to-end wall-clock). Clean guest shutdown is proven separately via `a4.autopoweroff=1` (`logs/a4-m10-autopoweroff-20270101-102341.log`, `logs/a4-m10-autopoweroff-h1-20270101-103535.log`, `benchmarks/a4-m10-autopoweroff-h1-20270101-103535.json`). The original 6 A/B trials did not record clean shutdown (240s timeout → QMP quit) — a 3x3 A/B rerun with clean-shutdown mode is **deferred supplementary benchmarking (non-blocking)**. Fully interactive desktop/hardware input is not claimed as proven. Native S5L8930 display/NAND/USB/touch and in-guest networking remain open.

## Proven on `-M iPhone-4`

- **Direct Linux kernel boot (M6/M7):** `patches/qemu/ipad1-linux-loader.patch` applies cleanly to `blake-lucas/qemu-ios` commit `caccc2bd009c066718695ef20ac83e3541c45fcb` and adds `-kernel`, `-dtb`, `-initrd`, and `-append` support via `ipad1_linux_reset()` in `hw/arm/ipad1.c`.
- **BusyBox initramfs shell (M7):** `scripts/run-a4.sh` boots `Linux 6.17.0-rc1+` (`archeYR/linux` `apple-n90` commit `8e79d535d2068ae9b9475d2e6850a6edd67fad5b`) to `~ #` on `ttySAC0` (MMIO `0x82500000`, Linux irq `38`). Evidence: `logs/a4-serial-1.log`.
- **Omarchy A multi-user + graphical target (M8):** `scripts/run-a4-rootfs.sh` brings up `simpledrmdrmfb` at `0x4F700000`, probes `/dev/vda` (12.0 GiB ext4 copy `disks/omarchy-a4-root-a4.raw`), and reaches `graphical.target` / `omarchy-a login:` on serial. Evidence: `logs/a4-omarchy-3.log`, `logs/a4-omarchy-graphical-3.log`.
- **Virtio input (M9):** three modern (`force-legacy=false`) virtio-mmio transports — block `0x90000000` / IRQ `0x7f` (VIC3:31), keyboard `0x90001000` / IRQ `0x7e` (VIC3:30), mouse `0x90002000` / IRQ `0x7d` (VIC3:29). Guest probes show `QEMU Virtio Keyboard` → `event0`, `QEMU Virtio Mouse` → `event1`; QMP key/pointer events observed in evdev. Evidence: `logs/a4-input-devices-probe.log`, `logs/a4-input-events-probe.log`.
- **Visible desktop/framebuffer evidence (M8, observed):** `simpledrm` 640×960 fb0 at `0x4f700000`; `greetd` autologin → labwc → Quickshell lock screen rendered; desktop/foot terminal observed in framebuffer/log evidence; clean `systemctl poweroff` (A4 has no poweroff device; QEMU halted). QMP virtio keyboard/pointer events were used in probes, but fully interactive desktop/hardware input is not claimed as proven. Evidence: `logs/a4-omarchy-graphical-8.log`, `logs/a4-omarchy-graphical-8-journal.txt`, `docs/screenshots/a4-{lock-screen,lock-pin-filled,desktop,terminal-uname,terminal-proof,shutdown-labwc-log}.png`.
- **Persistence across a fresh A4 boot (M9):** boot-9 booted the same disk to graphical target and completed a clean guest reboot (`logs/a4-m9-persist-boot9-20261231-112549.log`); boot-10 mounted the same disk read-only inside the guest and confirmed `/home/tablet/a4-desktop-proof.txt` exists (size 0, UID 1000, Dec 30 2026) (`logs/a4-m9-persist-boot10-proof-20261231-112549.log`).

## M10 controlled A/B (boot markers, 2027-01-01)

Source: `benchmarks/a4-ab-20270101-010606/report.md` (3 trials/config, one at a time, same kernel/DTB/initrd/disk, real `-M iPhone-4`).

| Metric (host s, median / min-max, n=3) | A original | B network-masked | delta |
|---|---:|---:|---:|
| init | 6.35 (6.35–9.77) | 6.36 (6.36–6.36) | +0.00 |
| multi-user / graphical | 145.12 (141.72–145.82) | 125.31 (123.28–127.36) | **-19.81s (-13.7%)** |
| login prompt | 188.19 (180.68–201.19) | 143.77 (141.73–143.77) | **-44.42s (-23.6%)** |
| clean shutdown | no (0/3) | no (0/3) | not measured |

Limitations: no clean guest shutdown in original 6 A/B trials (240s timeout then QMP quit); wall-clock polluted; dirty ext4 journal present from prior unclean runs; host load varied; n=3 single host TCG; multi-user/graphical share the same timestamp (systemd lines lack kernel timestamps). Not physical iPhone 4 evidence.

**Clean shutdown fix/proof (2027-01-01, separate from A/B rerun):** root cause was guest CPU starvation under TCG graphical load (labwc soft lockups; serial poweroff never executed) plus wrong harness fallbacks (ctrl-alt-del reboot path). Fix: `a4.autopoweroff=1` kernel-cmdline flag handled by initramfs (`scripts/build-initramfs-a4-rootfs.sh`) installs a transient `/run` systemd unit that waits for `graphical.target` to be active, then runs `systemctl poweroff --no-wall` (no disk modification). Harness (`scripts/bench-a4-boot-run.py`) supports autopoweroff mode and no longer counts reboot as clean. Clean shutdown evidence: `logs/a4-m10-autopoweroff-20270101-102341.log` (manual QEMU) and `logs/a4-m10-autopoweroff-h1-20270101-103535.log` + `benchmarks/a4-m10-autopoweroff-h1-20270101-103535.json` (`shutdown_clean_markers: True`, filesystems detached, `reboot: Power off not available: System halted instead`). Full 3x3 A/B rerun with clean-shutdown mode deferred (host pressure).

## Not yet proven

- 3x3 A/B rerun with clean-shutdown mode (deferred supplementary benchmark, non-blocking; clean-shutdown mechanism already proven separately; original 6-trial A/B remains boot-marker evidence only).
- Native S5L8930 display/LCD controller, NAND, USB, or touch (I2C/SPI) drivers wired to Linux.
- Network inside the A4 guest.
- End-to-end fresh-clone boot (M11, partial/blocked on host I/O pressure / fresh-clone proof).

## Engineering debt / known gaps

| Finding | Location | Status |
|---|---|---|
| **MMIO overlap at `0xBF500000` (chipid vs virtio-mmio)** | `qemu-ios/hw/arm/ipad1.c` | **Resolved (M6 hardening).** virtio-mmio moved to `0x90000000` (free hole above DART2); DTB node updated. |
| **Shared IRQ `0x30` (VXD vs virtio-mmio)** | `qemu-ios/hw/arm/ipad1.c` | **Resolved (M6 hardening).** virtio-mmio uses IRQ `0x7f` (VIC3:31); VXD keeps `0x30`. |
| **Headless QEMU build** | `scripts/build-qemu-a4.sh` (`--disable-sdl --disable-gtk --disable-vnc`) | Open by choice. Framebuffer is captured via QMP `pmemsave`; enabling a display backend is optional for interactive local debugging. |
| **Transitional virtio/simplefb** | `ipad1.c`, DTS | Open. Required until native S5L8930 block/display/input drivers exist. |
| **No A4 poweroff device** | `qemu-ios` A4 machine | Open. `systemctl poweroff` reaches clean halt; QEMU process is quit via QMP `quit`. |

!!! note "Control VM is not A4"
    `disks/omarchy-a4-root.raw` and `scripts/run-vm.sh` (`-M virt -cpu cortex-a7`) remain a fallback/control baseline. A4 runs write only to `disks/omarchy-a4-root-a4.raw`.

## Next steps (in order)

1. (Deferred supplementary, non-blocking) Re-run M10 3x3 A/B with clean-shutdown mode (`a4.autopoweroff=1`) when host load is low; keep original 6-trial report as boot-marker evidence only.
2. Fix/document `libsndio.so.7` runtime compatibility for the qemu-ios binary (compat symlink in `build-qemu-ios/libcompat/` used; rebuild/packaging decision pending).
3. M11 reproducibility: fresh-clone/bootstrap/build/CI validation and artifact-manifest coverage (blocked until host I/O is sustainably healthy).
4. Reduce transitional bring-up aids: native S5L8930 display, storage, USB/touch/input paths.
5. Add network inside the A4 guest (virtio-net or USB gadget path) if feasible.

## Physical iPhone 4 (N90AP) prerequisite (separate track)

- **Status:** NOT SOLVED. Broken Home/Power buttons block normal DFU entry. No Apple USB device currently enumerated on this host (`lsusb` no Apple VID, `idevice_id -l` no device, no `irecovery`/pymobiledevice3).
- **Goal:** RAM-only `m1n1 → Linux kernel → serial shell` on physical N90AP. No restore/erase/NAND/persistent bootloader/storage modification.
- **Tracked in:** `TODO.md` / `ROADMAP.md` (USB state capture, normal-mode software checks, buttonless DFU/BootROM research, verified hardware button-signal simulation, Orchard/m1n1 chain). QEMU evidence does not count as physical-device evidence.
