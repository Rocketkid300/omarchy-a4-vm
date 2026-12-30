# Investigation notes (started 2026-12-30)

## Goal
Run **Omarchy A** (OrchardLinux/omarchy-a, Arch Linux ARM armv7h + Labwc/Omarchy desktop) on a
virtualized **Apple A4-class** environment (ARMv7-A Cortex-A8, single core) in a local graphical
window on this x86_64 Arch host, then produce a roadmap for real iPhone 4 (`iPhone3,1`, `n90ap`,
S5L8930) hardware. No physical phone is touched.

## Verified facts (from upstream sources)

| Fact | Source | Status |
| --- | --- | --- |
| Omarchy A / Orchard officially support **A5–A13 only**; A4/S5L8930 is not a supported platform | `OrchardLinux/omarchy-a` README; `OrchardLinux/orchard` docs/compatibility.md | verified 2026-12-30 |
| Orchard kernel DTS (`arch/arm/boot/dts/apple/`) starts at `s5l8940x` (A5); no `s5l8930`/`n90` in `main` | OrchardLinux/linux tree listing via GitHub API | verified 2026-12-30 |
| Orchard historically had an `armv7` kernel branch (v6.12, A5–A6 Apple 32-bit boards), **frozen Dec 2026** | OrchardLinux/orchard AGENTS.md | verified 2026-12-30 (text) |
| Orchard's current dev build ships **`generic-armv7`** kernel platform (7.4.0-orchard-... for MediaTek MT8127 `tank` + Qualcomm MSM8974 `klte`) separate from `apple-armv7` (A5/A6 boards) | orchard release `dev-20261229.2112` `platforms-armv7.toml` | verified |
| Prior attempt (2026-12-16/17) opened `OrchardLinux/orchard#927` asking about A4 scope; still open, 0 comments | GitHub issue API + vault daily notes | verified |
| Prior attempt workspace `~/Code/orchard-a4` no longer exists on disk | filesystem check | verified 2026-12-30 |
| Omarchy A publishes an **armv7 root image** (`root-armv7.blocks.zst`, 976,163,850 bytes) + map (`root-armv7.map.json`) in dev build `dev-20261229.1507` | GitHub release assets + `release-armv7.toml` | verified |
| Root map: 4096-byte blocks, 1,166,817 blocks (4,779,266,432 bytes image), data ranges `[0,864241] [884736,571] [1048576,2036]`, `restored_bytes` 3,550,609,408 | `root-armv7.map.json` | verified (format meaning still to confirm) |
| Root image SHA-256 expected: `52edc24a3857ff8db66cefb0f308994effe07ffae65a1b4bb0cd9c1f831ab54d` | `release-armv7.toml` / SHA256SUMS | verified |
| Omarchy A includes an **Orchard Simulator** (macOS-first, QEMU): boots published root image in a VM with a Fedora kernel, software OpenGL, PIN 123456, user `tablet`, ssh port 2228 | `orchard/simulator/README.md` | verified (doc read) |
| Host: Arch x86_64, i3-10110U (2C/4T), 15 GiB RAM, 220 GB free, Wayland (`DISPLAY=:1`, `WAYLAND_DISPLAY=wayland-1`), KVM available (x86 only), **no `qemu-system-arm` installed** | host probe | verified |
| `unshare -Ur` works (user namespaces); loop devices are not usable unprivileged; `debugfs` 1.47.4 available for offline ext4 edits | host probe | verified |

## Hardware target (to be expanded by subagents)
- Apple A4 = S5L8930: single Cortex-A8 (ARMv7-A, VFPv3, NEON), 512 MB RAM, PowerVR SGX535 GPU,
  Apple boot ROM + IMG3 boot chain. checkm8 (A5+) does **not** apply; A4 boot ROM is reached via
  limera1n (to be confirmed in detail).
- No QEMU machine models S5L8930 natively; `-M virt -cpu cortex-a8` is the CPU-accurate generic
  approximation. (Chestnut's qemu-ios fork emulates A4 for iOS — to be investigated by subagent.)

## Plan
1. Acquire local `qemu-system-arm` without root (package extraction or source build).
2. Acquire ARMv7 kernel + modules that can boot on QEMU `virt` (ALARM `linux-armv7` or mainline).
3. Download and verify `root-armv7.blocks.zst`; reconstruct raw ext4 image from blocks+map.
4. Boot with `-M virt -cpu cortex-a8`, virtio-gpu/blk/tablet/keyboard/net, software GL, in a local window.
5. Adapt userspace (account/PIN/autostart/display env) via offline image edits or VM-first-boot scripts.
6. Test: kernel boot, login/desktop, mouse, persistence across reboot, screenshots.
7. Write limitations + real-A4 roadmap.

## Subagents launched (Iceman, 2026-12-30)
- boot chain & exploits (A4)
- Orchard/archeYR kernel A4 support
- QEMU Cortex-A8 machine options
- Arch Linux ARM armv7 kernel package
- Omarchy A rootfs/desktop startup internals
- Prior-attempt remnants search
- A4 hardware gap analysis (vs QEMU, incl. Chestnut/qemu-ios A4 model)
- Local QEMU ARM install without sudo
- wlroots/Labwc software rendering on QEMU
- Orchard simulator internals
