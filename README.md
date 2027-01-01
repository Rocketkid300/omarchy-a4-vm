<p align="center"><img src="docs/assets/brand/a4-monogram.svg" alt="A4 LAB" width="120" /></p>

# A4 LAB

Linux 6.17 + Omarchy A on an emulated Apple A4 / S5L8930 (iPhone 4) via `qemu-ios -M iPhone-4`.

<p align="center">
  <img src="docs/screenshots/a4-lock-screen.png" alt="Omarchy A lock screen on Apple A4 emulation (-M iPhone-4)" width="320" />
  <br />
  <sub>Omarchy A lock screen on genuine <code>-M iPhone-4</code> (A4/S5L8930), captured from guest framebuffer.</sub>
</p>

<p align="center">
  <a href="https://github.com/Rocketkid300/omarchy-a4-vm/actions/workflows/ci.yml"><img src="https://github.com/Rocketkid300/omarchy-a4-vm/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI" /></a>
  <a href="https://github.com/Rocketkid300/omarchy-a4-vm/actions/workflows/pages.yml"><img src="https://github.com/Rocketkid300/omarchy-a4-vm/actions/workflows/pages.yml/badge.svg?branch=main" alt="Pages" /></a>
</p>

**Docs:** <https://rocketkid300.github.io/omarchy-a4-vm/> · **Repo:** <https://github.com/Rocketkid300/omarchy-a4-vm>

> Control baseline only: `scripts/run-vm.sh` (`-M virt -cpu cortex-a7`, upstream QEMU 11.2.0) boots the same Omarchy A userspace on a generic ARM VM. It is not A4/S5L8930 emulation.

## Verified status (genuine `-M iPhone-4`)

| Milestone | Status | Evidence |
|---|---|---|
| M6 · Genuine A4 QEMU machine + loader | **Verified** (transitional virtio-mmio/simplefb) | `patches/qemu/ipad1-linux-loader.patch` (`hw/arm/ipad1.c`, `hw/arm/meson.build`); 3 modern virtio-mmio transports (`0x90000000` block, `0x90001000` keyboard, `0x90002000` mouse) |
| M7 · Linux 6.17-rc1+ on `-M iPhone-4` | **Verified** (shell) | [`logs/a4-serial-1.log`](logs/a4-serial-1.log) → `ttySAC0`, BusyBox `~ #` in 5.42 s |
| M8 · Omarchy A graphical target on A4 | **Verified** (graphical target / framebuffer) | [`logs/a4-omarchy-graphical-8.log`](logs/a4-omarchy-graphical-8.log) / [journal](logs/a4-omarchy-graphical-8-journal.txt): `simpledrm` 640×960 fb, `greetd` + Quickshell lock screen rendered, desktop/foot terminal observed in framebuffer/log evidence, clean `systemctl poweroff` (A4 halts; no poweroff device). Fully interactive desktop/hardware input not claimed as proven. |
| M9 · Persistence (fresh boot + controlled reboot) | **Verified (local proof)** | Proof file confirmed on disk after clean shutdown and read inside guest on a fresh boot (`logs/a4-m9-persist-boot9-20261231-112549.log`, [`logs/a4-m9-persist-boot10-proof-20261231-112549.log`](logs/a4-m9-persist-boot10-proof-20261231-112549.log)). Transitional virtio keyboard/mouse probe events observed (`logs/a4-input-devices-probe.log`, `logs/a4-input-events-probe.log`); fully interactive desktop/hardware input not claimed as proven. |
| M10 · Boot-marker A/B + clean shutdown (QEMU A4) | **Complete (local proof)** | Controlled 3x3 A/B (`benchmarks/a4-ab-20270101-010606/`): network-service masks reduced median graphical/login by 19.8s/44.4s (n=3/config, no overlap). Original 6 A/B trials did not record clean guest shutdown (240s timeout → QMP quit; wall-clock polluted). Clean-shutdown mechanism is now proven separately via `a4.autopoweroff=1` transient /run systemd unit (`scripts/build-initramfs-a4-rootfs.sh`): `logs/a4-m10-autopoweroff-20270101-102341.log`, `logs/a4-m10-autopoweroff-h1-20270101-103535.log`, `benchmarks/a4-m10-autopoweroff-h1-20270101-103535.json` (`shutdown_clean_markers: True`, filesystems detached, "System halted instead"). 3x3 A/B rerun with clean-shutdown mode is deferred supplementary benchmarking (non-blocking). |
| M11 · Reproducible delivery | **Partial / blocked** | `dependencies.lock` + `scripts/bootstrap.sh` + local patch-apply/manifest/tests verified; fresh-clone end-to-end build+boot proof not yet recorded (deferred until host I/O is sustainably healthy) |

### A4 desktop evidence

<p align="center">
  <img src="docs/screenshots/a4-lock-screen.png" alt="A4 Quickshell lock screen" width="180" />
  <img src="docs/screenshots/a4-desktop.png" alt="A4 unlocked Omarchy desktop" width="180" />
  <img src="docs/screenshots/a4-terminal-uname.png" alt="A4 foot terminal showing uname -r" width="180" />
  <img src="docs/screenshots/a4-terminal-proof.png" alt="A4 terminal showing on-disk proof file" width="180" />
</p>

Captured from the genuine `-M iPhone-4` guest framebuffer (`pmemsave` of phys `0x4F700000`, 640×960 `a8r8g8b8`, stride 2560). More captures: [`docs/gallery.md`](docs/gallery.md).

## Quick start

```bash
./scripts/install-git-hooks.sh   # local pre-push guard (blocks force-push/deleting main)
./scripts/bootstrap.sh           # clones pinned upstreams, applies patch, restores .config
./scripts/build-qemu-a4.sh       # builds build-qemu-ios/qemu-system-arm
./scripts/build-kernel-a4.sh     # builds zImage via Clang/LLD
dtc -I dts -O dtb -o kernel/dts/s5l8930-apple-n90.qemu-ios-min.dtb kernel/dts/s5l8930-apple-n90.qemu-ios-min.dts
./scripts/build-initramfs-a4.sh      # requires kernel/initramfs-tools/bb/bin/busybox.static
./scripts/run-a4.sh              # M7: BusyBox shell on -M iPhone-4
# M8/M9 rootfs boot requires a local A4 disk image (disks/omarchy-a4-root-a4.raw, gitignored):
./scripts/build-initramfs-a4-rootfs.sh
./scripts/run-a4-rootfs.sh --serial logs/a4-omarchy-manual.log
```

`run-a4-rootfs.sh` boots headless (`-display none`, serial log via `--serial`). For QMP input/framebuffer capture, append `--extra "-qmp unix:/tmp/a4-qmp.sock,server,nowait"`. A4 boots are slow under single-core TCG (~9 min to lock screen, ~11 min to unlocked desktop).

## Build the A4 LAB documentation locally

```bash
python3 -m venv .venv
.venv/bin/pip install -r requirements.txt   # pinned: mkdocs 1.6.1, material 9.8.3, pymdown-extensions 14.1
python3 scripts/artifact-manifest.py        # regenerate docs/generated/artifacts-manifest.json
python3 tests/test_artifact_manifest.py     # manifest tests (hashes, determinism, missing evidence)
.venv/bin/mkdocs serve                      # live preview at http://127.0.0.1:8000
.venv/bin/mkdocs build --strict             # static build into site/ (gitignored)
```

## Engineering notes

- **Transitional bring-up aids (A4 path):** `virtio-mmio` block/input/pointer transports and `simpledrm`/simplefb scanout. Native S5L8930 display/NAND/USB/touch are not wired to Linux yet.
- **Resolved M6 errata:** the old `0xBF500000` CHIPID overlap and IRQ `0x30` (VXD) sharing were fixed by moving virtio-mmio to `0x90000000` (IRQ `0x7f`, VIC3:31) and adding keyboard/mouse transports at `0x90001000`/`0x90002000` (IRQs `0x7e`/`0x7d`). See [`docs/errata/index.md`](docs/errata/index.md).
- **A4 shutdown note:** qemu-ios `-M iPhone-4` has no QMP `system_powerdown` wiring. M10 clean shutdown is proven via guest-side `a4.autopoweroff=1` (transient /run systemd unit after `graphical.target`) with harness autopoweroff mode; original 3x3 A/B trials remain boot-marker evidence only because they had no clean shutdown (see `benchmarks/a4-ab-20270101-010606/report.md`).
- **libsndio runtime:** local qemu-ios build may require `libsndio.so.7`; `scripts/run-a4-rootfs.sh` and the bench harness look for `build-qemu-ios/libcompat/libsndio.so.7` (symlink to host `libsndio.so`).
- **Artifact manifest:** `docs/generated/artifacts-manifest.json` (SHA-256, byte/line counts, timestamps for `logs/` and `patches/qemu/`).
- **Boot timeline (M7 shell):** [`docs/architecture/BOOT_TIMELINE.md`](docs/architecture/BOOT_TIMELINE.md) — timestamps from `logs/a4-serial-1.log` only.

## Safety rules

- Never modify `disks/omarchy-a4-root.raw` or `disks/backups/`.
- Never commit disk images, private keys, tokens, or local build trees.
- Never force-push or rewrite history without explicit approval.
- Keep generic ARM `virt` control runs (`scripts/run-vm.sh`) separate from A4 (`disks/omarchy-a4-root-a4.raw`).

See [`BUILD.md`](BUILD.md), [`CONTRIBUTING.md`](CONTRIBUTING.md), [`ROADMAP.md`](ROADMAP.md), and [`docs/index.md`](docs/index.md).
