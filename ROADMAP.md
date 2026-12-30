# Roadmap

## M5 — Stabilise generic VM (fallback/control)
- [ ] Revalidate clean boot/input/PIN/persistence on `omarchy-a4-root-work.raw` (`virt`)
- [x] Keep generic fallback script (`scripts/run-vm.sh`)

## M6 — Genuine A4 QEMU
- [x] qemu-ios base pinned and patched for Linux loader on `-M iPhone-4`
- [ ] Replace transitional virtio-mmio/simplefb with A4-native devices where feasible

## M7 — Linux on A4
- [x] Kernel/DTB/initramfs boot to BusyBox shell (proven)
- [ ] Improve DTB/hardware accuracy

## M8 — Omarchy on A4
- [x] Rootfs reaches multi-user login (proven)
- [x] Graphical target reached (serial evidence)
- [ ] Interactive desktop (greetd/labwc/quickshell visible on 640x960)

## M9 — Experience
- [ ] A4 input (keyboard/touch) working in userspace
- [ ] Persistent storage behavior verified
- [ ] Network (if feasible)

## M10 — Optimisation
- [ ] Measured boot/CPU/RAM/graphics benchmarks

## M11 — Delivery
- [ ] Reproducible fresh-clone build+boot guide verified end-to-end
- [ ] Release artifacts/notes for verified milestones
