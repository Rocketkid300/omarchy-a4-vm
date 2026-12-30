# Documentation Index

A4 LAB uses MkDocs Material (`mkdocs.yml`) for the full searchable site. Start from the [homepage](index.md) or jump straight to a technical notebook below.

## Lab Notes
- [Current State](CURRENT_STATE.md) — proven vs open work + source-audit debt
- [Evidence Gallery](gallery.md) — serial captures (`-M iPhone-4`) and labeled control VM screenshots (`-M virt`)
- [Project Overview](PROJECT_OVERVIEW.md) — objective and scope
- [Milestones & Roadmap](milestones/MILESTONE_HISTORY.md) — M5–M11 log

## Bring-Up Guide
- [Tutorials Index](tutorials/README.md) — 5-part path from empty checkout to graphical bring-up

## Architecture & Hardware
- [Architecture Overview](architecture/OVERVIEW.md) — native S5L8930 vs transitional scaffolding vs control VM
- [Boot Flow & Handoff](architecture/BOOT_FLOW.md) — `ipad1_linux_reset()`, register state, real timings
- [Apple A4 / S5L8930](hardware/APPLE_A4.md) — `a4_n90` parameters and hardware gaps
- [Memory Map](hardware/MEMORY_MAP.md) — DRAM layout, MMIO regions, `0xBF500000` overlap
- [Interrupts & UART](hardware/INTERRUPTS_AND_UART.md) — PL192 VIC daisy-chain, IRQ `0x30`, `ttySAC0`

## Subsystems
- [QEMU iPhone 4 Machine](qemu/IPHONE4_MACHINE.md)
- [Kernel Build & Config](kernel/KERNEL_BUILD.md)
- [Device Tree Reference](kernel/DEVICE_TREE.md)
- [Omarchy A4 Port](omarchy/OMARCHY_A4_PORT.md)

## Workflow & Operations
- [Host Environment](development/HOST_ENVIRONMENT.md)
- [Bootstrap & Patches](development/PATCH_MANAGEMENT.md)
- [Git & Branch Protection](development/GIT_WORKFLOW.md)
- [Troubleshooting](development/TROUBLESHOOTING.md)
- [How-To Recipes](how-to/README.md)

## Decisions, Reference & Research
- [Architecture Decisions](decisions/DECISION_INDEX.md)
- [Explanations](explanations/README.md)
- [Reference Index](reference/README.md)
- [Research Archive](research/iceman-s5l8930-hardware-map.md)
