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

## M10 — Optimisation (COMPLETE, local proof)
- [x] Baseline timing extraction from existing logs (`scripts/measure-a4-boot.py`)
- [x] Controlled 3x3 A/B boot-marker measurement (real `-M iPhone-4`, 2027-01-01): network-service masks reduced median graphical/login by 19.8s/44.4s (n=3/config, no overlap). Evidence: `benchmarks/a4-ab-20270101-010606/`.
- [x] Clean-shutdown proof on A4 (2027-01-01): guest-side `a4.autopoweroff=1` transient systemd unit powers off after graphical.target; clean systemd shutdown + fs detach + "System halted instead" confirmed (`logs/a4-m10-autopoweroff-20270101-102341.log`, `logs/a4-m10-autopoweroff-h1-20270101-103535.log`).
- [ ] Re-run 3x3 A/B with clean-shutdown mode (deferred; host pressure).
- [ ] (Deferred supplementary, non-blocking) 3x3 A/B rerun with clean-shutdown mode; full TCG boot/CPU/RAM/graphics benchmark report (no invented numbers)

## M11 — Delivery
- [ ] Reproducible fresh-clone build+boot guide verified end-to-end
- [ ] Release artifacts/notes for verified milestones

## Physical iPhone 4 (N90AP) — prerequisite track (separate from QEMU M6–M11)

**Status:** NOT SOLVED. No Apple USB device currently enumerated on this host. Broken Home/Power buttons block normal DFU entry.

1. [ ] **USB/host state capture** (when device connected): read-only `lsusb -v` / `idevice_id -l` / `ideviceinfo` / `irecovery -q`; classify mode by USB VID/PID (normal/recovery/DFU/WTF). Owner: bring-up operator.
2. [ ] **Normal-mode software checks** (depends on 1, normal iOS enumerating): reversible checks only (`ideviceenterrecovery` / diagnostics); recovery != DFU. Owner: bring-up operator.
3. [ ] **Buttonless DFU / BootROM exploit research** (N90AP/S5L8930 only): verify limera1n vs SHAtter entry requirements; do not assume buttonless DFU exists. Owner: research.
4. [ ] **Verified hardware button-signal simulation** (depends on 3 + board evidence): N90AP board schematics/flex pinouts; reversible/non-invasive only. Owner: hardware/research.
5. [ ] **Orchard/m1n1 RAM-only chain** (depends on usable pwned-DFU/bootloader state): pwned DFU/bootloader as applicable → RAM-only m1n1 → Linux kernel → serial shell. No NAND writes / no restore / no persistent bootloader. Owner: bring-up.

Safety gate: RAM-only; no restore/erase/NAND/persistent bootloader/storage modification. Keep physical-device evidence separate from QEMU evidence.
