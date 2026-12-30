<p align="center"><img src="docs/assets/brand/a4-monogram.svg" alt="A4 LAB" width="120" /></p>

# A4 LAB (`omarchy-a4-vm`)

**Hardware Research · Linux Porting · QEMU Emulation**

Private engineering workspace for booting mainline-derived **Linux 6.17 (`apple-n90`)** and the official **Omarchy A (`armv7h`)** userspace directly on an emulated **Apple A4 / S5L8930 (iPhone 4, N90AP)** via `qemu-ios -M iPhone-4`.

- **Repository:** <https://github.com/Rocketkid300/omarchy-a4-vm> (public)
- **Live A4 LAB site (GitHub Pages):** <https://rocketkid300.github.io/omarchy-a4-vm/>

---

## Status at a glance

| Milestone | Status | Evidence |
|---|---|---|
| M5 · Generic ARM `virt` control VM | Legacy / fallback | `scripts/run-vm.sh`, 640×960 screenshots in `docs/screenshots/` |
| M6 · Genuine A4 QEMU machine + loader | Partial | `patches/qemu/ipad1-linux-loader.patch` (`hw/arm/ipad1.c`, `hw/arm/meson.build`) |
| M7 · Linux 6.17-rc1+ on `-M iPhone-4` | **Verified (shell)** | `logs/a4-serial-1.log` → `ttySAC0`, BusyBox `~ #` in 5.42 s |
| M8 · Omarchy A userspace on A4 | **Partial (login + target)** | `logs/a4-omarchy-3.log` (`multi-user.target`), `logs/a4-omarchy-graphical-3.log` (`graphical.target`, no UI screenshot) |
| M9 · Interactive 640×960 desktop & input | Open | `/sys/class/input` empty; `build-qemu-a4.sh` builds headless (`--disable-sdl --disable-gtk --disable-vnc`) |
| M10 · Measured A4 benchmarks | Planned | No A4 benchmark run recorded yet |
| M11 · Reproducible delivery | Partial | `dependencies.lock` + `scripts/bootstrap.sh` + local patch-apply verified |

## Source audit notes (2026-12-30)

- **MMIO overlap:** transitional `virtio-mmio` sits at `0xBF500000` (`ipad1.c:2110`), which overlaps `s->chipid` (`ipad1.c:1578`).
- **IRQ sharing:** `virtio-mmio` uses IRQ `0x30` (`VIC1:0x10`), which is already assigned to `s5l8920.vxd` (`ipad1.c:1987`).
- **Branch protection:** GitHub Free returns HTTP 403 for rulesets/branch protection on private user repos. Run `./scripts/install-git-hooks.sh` to enable the versioned `pre-push` guard blocking force pushes and deletion of `main`. Details: [`docs/development/GIT_WORKFLOW.md`](docs/development/GIT_WORKFLOW.md).

## Quick start

```bash
./scripts/install-git-hooks.sh   # enables local pre-push guard on main
./scripts/bootstrap.sh           # clones pinned upstreams, applies patch, restores .config
./scripts/build-qemu-a4.sh       # builds build-qemu-ios/qemu-system-arm
./scripts/build-kernel-a4.sh     # builds zImage via Clang/LLD
./scripts/run-a4.sh              # M7: BusyBox shell on -M iPhone-4
./scripts/run-a4-rootfs.sh       # M8: Omarchy A rootfs (disks/omarchy-a4-root-a4.raw)
```

## Build the A4 LAB documentation locally

```bash
python3 -m venv .venv
.venv/bin/pip install -r requirements.txt   # pinned: mkdocs 1.6.1, material 9.8.3, pymdown-extensions 14.1
python3 scripts/artifact-manifest.py        # regenerate docs/generated/artifacts-manifest.json
python3 tests/test_artifact_manifest.py     # manifest tests (hashes, determinism, missing evidence)
.venv/bin/mkdocs serve                      # live preview at http://127.0.0.1:8000
.venv/bin/mkdocs build --strict             # static build into site/ (gitignored)
```

## Engineering evidence & errata

- **Artifact manifest:** `docs/generated/artifacts-manifest.json` (SHA-256, byte/line counts, timestamps for `logs/` and `patches/qemu/`).
- **MMIO / IRQ errata:** `docs/errata/index.md` — verified `0xBF500000` chipid/virtio-mmio overlap and IRQ `0x30` sharing with `s5l8920.vxd`.
- **Boot timeline:** `docs/architecture/BOOT_TIMELINE.md` — timestamps taken only from `logs/a4-serial-1.log`.
- **Spec reconciliation:** `docs/CONFLICT_RESOLUTION.md` (paper-first binder theme supersedes earlier green/orange directions; `0x8bf506000` transcription note).

## Safety rules

- Never modify `disks/omarchy-a4-root.raw` or `disks/backups/`.
- Never commit disk images, private keys, tokens, or local build trees.
- Never force-push or rewrite history without explicit approval.
- Keep generic ARM `virt` control runs (`scripts/run-vm.sh`) separate from A4 (`disks/omarchy-a4-root-a4.raw`).

See [`BUILD.md`](BUILD.md), [`CONTRIBUTING.md`](CONTRIBUTING.md), [`ROADMAP.md`](ROADMAP.md), and [`docs/index.md`](docs/index.md).
