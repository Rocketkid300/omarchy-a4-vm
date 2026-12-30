# Apple A4 / S5L8930 (project notes)

## Confirmed in this repo's implementation
- Machine target: `-M iPhone-4` in qemu-ios (A4/S5L8930 family path).
- RAM layout used by loader: base `0x40000000`, size 512MB (`0x20000000`) for this bring-up.
- UART0 used for earlycon/console: `0x82500000` (`ttySAC0`, earlycon `s5l`).
- Timer/VIC/simplefb addresses come from qemu-ios A4 machine defines and our DTS (see [MEMORY_MAP.md](MEMORY_MAP.md)).

## Unknown / not fully modeled
- Complete iPhone 4 peripheral set (display controller, touchscreen, storage, USB, PMU, etc.).
- Accurate device tree matching real hardware for all peripherals.

## Bring-up strategy
Use minimal stable A4 core + transitional devices (virtio-mmio/simplefb) to boot Linux/userspace first, then replace with native hardware models incrementally.
