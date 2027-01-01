# Roadmap

## M5 — Stabilise generic VM (fallback/control)
- [x] Revalidate clean boot/input/PIN/persistence on `omarchy-a4-root-work.raw` (`virt`)
- [x] Keep generic fallback script (`scripts/run-vm.sh`)

## M6 — Genuine A4 QEMU
- [x] qemu-ios base pinned and patched for Linux loader on `-M iPhone-4`
- [x] Transitional virtio-mmio moved off CHIPID/IRQ `0x30` collision to `0x90000000` / IRQ `0x7f`
- [ ] Replace transitional virtio-mmio/simplefb with A4-native devices where feasible

## M7 — Linux on A4
- [x] Kernel/DTB/initramfs boot to BusyBox shell (proven)
- [ ] Improve DTB/hardware accuracy

## M8 — Omarchy on A4
- [x] Rootfs reaches multi-user login (proven)
- [x] Graphical target reached (serial evidence)
- [x] Interactive desktop visible on 640×960 (lock screen, PIN unlock, desktop, foot terminal)

## M9 — Experience
- [x] A4 input (virtio keyboard/mouse) working in userspace; QMP events observed in guest evdev
- [x] Persistent storage proof (file written + clean shutdown; host-side `debugfs` confirms on disk)
- [x] Persistence verified across a fresh second A4 boot (boot-9 clean reboot + boot-10 in-guest proof-file read)
- [ ] Network (if feasible)

## M10 — Optimisation
- [x] Baseline timing extraction from existing logs (`scripts/measure-a4-boot.py`)
- [x] Controlled 3x3 A/B boot-marker measurement (real `-M iPhone-4`, 2027-01-01): network-service masks reduced median graphical/login by 19.8s/44.4s (n=3/config, no overlap). Evidence: `benchmarks/a4-ab-20270101-010606/`.
- [ ] Clean-shutdown benchmark rerun (all 6 A/B trials hit 240s shutdown timeout; wall-clock polluted; serial poweroff harness unreliable; qemu-ios ipad1 has no QMP `system_powerdown` wiring)
- [ ] Final measured boot/CPU/RAM/graphics benchmark report with clean shutdown evidence

## M11 — Delivery
- [ ] Reproducible fresh-clone build+boot guide verified end-to-end
- [ ] Release artifacts/notes for verified milestones
