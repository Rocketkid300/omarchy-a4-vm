# Architecture Decision Index

Canonical root decision log: [`DECISIONS.md` on GitHub](https://github.com/Rocketkid300/omarchy-a4-vm/blob/main/DECISIONS.md).

## Root decisions (D1–D7, generic VM & early architecture)

- **D1 — Unprivileged workspace:** all binaries, packages, and images stay inside the project folder with zero `sudo` or system changes.
- **D2 — Official Omarchy A rootfs (`dev-20261229.1507`):** reconstruct the real OrchardLinux `armv7h` image instead of building a mock userspace.
- **D3 — Control VM (`-M virt -cpu cortex-a7`):** used honestly as a fallback/control baseline because QEMU 11.2 `virt` rejects `-cpu cortex-a8`.
- **D4 — Separate `virt` kernel:** Alpine `linux-virt 7.3.11` for `-M virt` (Arch ARM and Orchard kernels lack `CONFIG_ARCH_VIRT`).
- **D5 — Bare ext4 image on `/dev/vda`:** single 12 GiB sparse ext4 filesystem with no partition table.
- **D6 — Software rendering:** `virtio-gpu-pci` 2D + `WLR_RENDERER=pixman` / `QT_QUICK_BACKEND=software` under TCG.
- **D7 — Offline prep via `debugfs`:** unprivileged account/SSH setup without loop mounts.

## Subsequent A4 bring-up decisions (M6–M8)

- **A4-1 — Direct Linux loader in `ipad1.c`:** add `ipad1_linux_reset()` handling `-kernel/-dtb/-initrd/-append` instead of forcing an Apple `K48KBOOT` container.
- **A4-2 — Rebase DT to `0x40000000`:** keep `qemu-ios`'s DRAM base intact and maintain a minimal Linux DTS instead of breaking iOS boot assumptions.
- **A4-3 — Transitional `virtio-mmio` + `simplefb`:** unblock systemd/Omarchy bring-up first; replace with native models incrementally (and move off the `0xBF500000` / IRQ `0x30` collisions).
- **A4-4 — Separate A4 disk image (`omarchy-a4-root-a4.raw`):** never risk corrupting `omarchy-a4-root.raw` or the `-M virt` working copy during A4 experiments.
- **A4-5 — Client-side `pre-push` guard:** compensate for GitHub Free blocking private-repo rulesets (HTTP 403) without making the repo public.
