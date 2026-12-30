# omarchy-a4-vm

Private engineering repo for an experimental **Apple A4 / S5L8930 (iPhone 4 / N90) QEMU bring-up** that boots Linux and then boots an **Omarchy (ARMv7) userspace**.

Repository: <https://github.com/Rocketkid300/omarchy-a4-vm> (private)

## What this is

This project is **not** "Omarchy running on generic ARM virt". The generic `virt` VM is only a fallback/control path. The A4 path uses:

- `qemu-ios` (`blake-lucas/qemu-ios`, pinned commit in [`dependencies.lock`](dependencies.lock)) as the QEMU base.
- A local A4 Linux-loader patch for `-M iPhone-4` (`hw/arm/ipad1.c`) so QEMU can load a raw Linux `zImage`, DTB, and initrd directly.
- An `archeYR/linux` `apple-n90` kernel build (ARMv7, zImage, DTB appended by our own DTS).
- A minimal BusyBox initramfs for A4 smoke tests.
- An Omarchy ARM rootfs image (separate A4 work copy) booted with transitional virtio-mmio + simplefb.

## Current verified status (evidence-backed)

| Milestone | Status | Evidence |
|---|---|---|
| M5 Generic ARM `virt` VM fallback | Partial/legacy (not revalidated this turn) | `scripts/run-vm.sh`, prior logs/screenshots in `logs/` and `docs/screenshots/`; original disk untouched |
| M6 Genuine A4 QEMU machine path | Partial | `patches/qemu/ipad1-linux-loader.patch`, `scripts/build-qemu-a4.sh` assumptions, built binary `build-qemu-ios/qemu-system-arm` (local), `docs/qemu/` |
| M7 Linux on A4 (`-M iPhone-4`) | **Proven (shell)** | `logs/a4-serial-1.log` shows `Linux 6.17.0-rc1+ ... armv7l`, `Machine model: Apple iPhone 4 (qemu-ios minimal)`, `console [ttySAC0] enabled`, `Run /init as init process`, BusyBox shell `~ #` |
| M8 Omarchy userspace on A4 | **Partial (multi-user / graphical target reached, no interactive desktop proof)** | `logs/a4-omarchy-3.log`: `Welcome to Omarchy!`, `Reached target Multi-User System`, `omarchy-a login:`. `logs/a4-omarchy-graphical-3.log`: `Reached target Graphical Interface` + `omarchy-a login:` on ttySAC0 after masking blocking services; **no greetd/labwc/quickshell visible, no 640x960 interactive desktop captured** |
| M9 Interactive 640x960 experience | Not proven | no A4 keyboard/touch input proof, no desktop interaction proof |
| M10 Optimisation | Not started (measured) | no A4 benchmark run recorded |
| M11 Reproducible delivery | Partial | build/run scripts + pinned deps + patch; fresh-clone bootstrap/patch-apply verified locally (see docs/report below) |

## What is proven vs not proven

Proven:
- QEMU A4 machine accepts `-kernel/-dtb/-initrd/-append` with our patch.
- A4 Linux boots to BusyBox initramfs shell on `-M iPhone-4` (UART `ttySAC0`).
- Omarchy rootfs reaches multi-user login on `-M iPhone-4`.
- Graphical target can be reached on A4 with service masks/workarounds (serial login prompt observed), but desktop UI was not proven.

Not proven:
- Interactive Omarchy desktop at 640x960 on A4.
- Real A4 touch/keyboard input path.
- Persistent storage/network behavior on A4-native devices.
- Reproducible clean boot/shutdown with desktop session.

## Repository layout

```text
.
├── README.md                 # this file
├── BUILD.md                  # exact build/bootstrap instructions
├── CHANGELOG.md
├── CONTRIBUTING.md
├── SECURITY.md
├── ROADMAP.md
├── FAQ.md
├── dependencies.lock         # pinned upstream commits/URLs
├── .github/                  # CI, templates, Dependabot
├── docs/                     # technical docs, research, screenshots
├── patches/qemu/             # qemu-ios patch(es)
├── kernel/                   # DTS/config/initramfs sources
├── initramfs/                # init scripts (source of truth copies)
├── scripts/                  # build/run/bootstrap scripts
├── logs/                     # serial/boot evidence logs
└── benchmarks/               # (placeholder for measured results)
```

Large/local-only (gitignored): `disks/`, `qemu-ios/`, `kernel/linux-apple-n90/`, `build-qemu-ios/`, `kernel/build-linux-a4/`, `downloads/`, `rootfs/`, `ssh/`.

## Quick start (existing local checkout)

```bash
./scripts/bootstrap.sh          # clones pinned upstreams / applies patch / restores config (safe to re-run)
./scripts/build-qemu-a4.sh      # build qemu-system-arm (A4 bring-up build)
./scripts/build-kernel-a4.sh    # build zImage/Image/modules (clang/lld)
./scripts/run-a4.sh             # A4 initramfs smoke boot
./scripts/run-a4-rootfs.sh      # A4 Omarchy rootfs boot (uses A4 work disk)
```

See [BUILD.md](BUILD.md) and [docs/README.md](docs/README.md).

## Safety

- Never modify `disks/omarchy-a4-root.raw` or `disks/backups/omarchy-a4-root.orig-20261230.raw`.
- Never commit disk images, private keys, tokens, or local secrets.
- Generic `virt` fallback script remains `scripts/run-vm.sh`.

## License / attribution

Upstream projects remain under their own licenses:
- qemu-ios: <https://github.com/blake-lucas/qemu-ios>
- Linux apple-n90: <https://github.com/archeYR/linux>
- Omarchy / Orchard Linux: upstream projects referenced in docs.
