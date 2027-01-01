# 05 · Interactive 640×960 Desktop & Input

<div class="a4-meta-bar">
  <span><strong>Status:</strong> <span class="a4-st a4-st--ok">Verified (M8 graphical target / M9 persistence, transitional)</span></span>
  <span><strong>Previous:</strong> <a href="../04-boot-omarchy-rootfs/">04 · Boot Omarchy Rootfs</a></span>
</div>

This chapter records the verified A4 graphical path. The A4 QEMU build is headless, so framebuffer proof is captured via QMP `pmemsave` (not a local SDL/GTK window).

## What was verified (boot 8)

Evidence: `logs/a4-omarchy-graphical-8.log`, `logs/a4-omarchy-graphical-8-journal.txt`, `docs/screenshots/a4-*.png`.

- `simpledrm` initializes 640×960 `fb0` at `0x4F700000`.
- `greetd` autologin starts labwc + Quickshell; lock screen renders.
- PIN `123456` is entered via QMP `input-send-event` to virtio keyboard (`/dev/input/event0`).
- Desktop unlocks; `Super+Return` opens foot; `uname -r` reports `6.17.0-rc1+`.
- `touch /home/tablet/a4-desktop-proof.txt` + `sync` + clean `systemctl poweroff` complete; the file is confirmed host-side via read-only `debugfs`.
- A4 has no poweroff device (`Power off not available: System halted instead`); quit QEMU via QMP `quit`.

## Reproduce (headless + QMP)

```bash
./scripts/run-a4-rootfs.sh --serial logs/a4-omarchy-graphical-9.log \
  --extra "-qmp unix:/tmp/a4-qmp.sock,server,nowait"
```

Send keys via QMP (`input-send-event`) and capture framebuffer:

```bash
# example: save 640x960 a8r8g8b8 framebuffer (2,457,600 bytes)
# QMP: {"execute":"pmemsave","arguments":{"val":1333788672,"size":2457600,"filename":"/tmp/a4.fb"}}
```

Convert the raw dump to PNG with the same stride/format used in the repo evidence (a8r8g8b8, stride 2560).

## Input

- virtio keyboard: `0x90001000`, IRQ `0x7e` (VIC3:30), `QEMU Virtio Keyboard` → `event0`
- virtio mouse: `0x90002000`, IRQ `0x7d` (VIC3:29), `QEMU Virtio Mouse` → `event1`
- transports are modern virtio-mmio (`force-legacy=false`); legacy mode breaks Linux `virtio_input` (`-ENODEV`).

Probe evidence: `logs/a4-input-devices-probe.log`, `logs/a4-input-events-probe.log`.

## Known gaps

- Persistence across a fresh second A4 boot is still pending (same-image proof exists).
- Native S5L8930 display/NAND/USB/touch/input drivers are not wired; virtio/simplefb are transitional.
- No network in the A4 guest yet.
- M10 is complete (local proof): clean-shutdown/autopoweroff verified; A/B boot markers measured (`benchmarks/a4-ab-20270101-010606/`). TCG boot/CPU/RAM/graphics benchmarks are not yet recorded (no invented numbers); 3x3 rerun is deferred supplementary. TCG remains slow (lock screen ~9 min, desktop ~11 min wall clock observed in logs).