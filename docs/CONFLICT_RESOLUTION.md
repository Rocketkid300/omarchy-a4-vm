# Specification Reconciliation — A4 LAB (2026-12-30)

This file records how the later **Repository-Wide Implementation Directive** (paper-first
"Printed Service Manual / Hardware Errata" aesthetic) supersedes/extends the earlier
interactive-lab and orange/green directions, and what is preserved.

## Superseded

| Earlier direction | New direction | What happens |
|---|---|---|
| Burnt-orange accent + graphite surfaces | Warm archival paper `#F4F1EA` default, ink `#141514`, slate rules, cobalt `#1D4ED8` links, forest `#166534` verified badges, rust `#9A3412` erratum warnings; dark mode optional, tokenised | New semantic token layer in `docs/stylesheets/a4lab.css`; no orange literals remain |
| Brand green `#98C666` accent everywhere | Green is now one status colour (verified/forest), not the dominant brand accent | Status semantics only; no orange/yellow/purple leftovers |
| Neon-lime CTA | Restrained paper/ink typography with cobalt link/CTA accent | Hero CTA re-tokenised |
| Heavy rounded cards / blueprint grid hero | Hairline rules, tabular numerals, exact file:line citations, `@media print` datasheet mode | Grid reduced to subtle paper-fibre, print CSS added |
| Fake "live streaming" terminal feel | Honest characterisation: **captured** real log (`logs/a4-serial-1.log`) + clickable annotations; no websocket, no synthetic streaming | Label says "captured serial log"; data embedded from real log |
| Triple `A4 LAB` brand lock-up | Single canonical navbar brand + one H1; hero mid lock-up removed | Done in `home.html` |

## Preserved from prior work

- **Approved A4 monogram** (traced artwork) and all brand SVG/PNG assets under `docs/assets/brand/`.
- **Interactive engineering artifacts** (UART console, memory map, dual-target panel, milestone
  explorer, patch viewer) — now paper/datasheet styled, data-driven from real logs/docs/patch.
- **A4 engineering status**: M6 Partial, M7 Verified, M8 Partial, M9 Open, M10 Planned, M11 Partial.
- **Safety invariants**: never touch `disks/omarchy-a4-root.raw` or `disks/backups/`; `-M virt`
  stays explicitly labelled as control VM; `mkdocs build --strict`.

## Technical errata verification (`0x8bf506000`)

The directive text references an overlap at `0x8bf506000`. That value is a transcription
artifact: `0x8bf506000` is 36 bits (> 32-bit). Verified in source:

- `qemu-ios/include/hw/arm/s5l8930.h:55` → `#define S5L8930_CHIPID_BASE 0xbf500000`
- `qemu-ios/hw/arm/ipad1.c:1578` → `memory_region_add_subregion(sysmem, S5L8930_CHIPID_BASE, &s->chipid);`
- `qemu-ios/hw/arm/ipad1.c:2110` → `hwaddr vbase = 0xBF500000ULL;` (32-bit address `0xBF500000`)
- `qemu-ios/hw/arm/ipad1.c:1986-1987` → VXD created at `0x85000000` with `ipad1_irq(s, 0x30)`
- `qemu-ios/hw/arm/ipad1.c:2111` → `int virq = 0x30;`

So the real overlap is **`0xBF500000`** (chipid 0x1000 region vs transitional virtio-mmio 0x200),
and IRQ `0x30` is shared with `s5l8920.vxd`. No 64-bit address is involved; `hwaddr` is 64-bit
on 64-bit hosts but the constant is a 32-bit value. Source is left unchanged (documenting
only). Diagram/docs text that says `0xBF500000` is correct.

## Truthfulness constraints

- Boot log timestamps/5.42 s: verified in `logs/a4-serial-1.log` (`Run /init as init process` at
  `5.420000`).
- `-M iPhone-4` vs `-M virt`: `logs/a4-serial-1.log` = `Machine model: Apple iPhone 4 (qemu-ios
  minimal)`; `docs/screenshots/perf1-*.png` = control VM from `scripts/run-vm.sh` (`-M virt`).
- No fabricated hardware init lines: UART console/target panel strings are verbatim from logs.
