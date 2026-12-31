# Bring-Up Guide

Five sequential chapters walking from zero context to booting `Linux 6.17-rc1+` and Omarchy A on `qemu-ios -M iPhone-4`. Each page clearly separates **verified**, **partial**, and **experimental** behavior.

| # | Chapter | Outcome | Status |
|---|---|---|---|
| 01 | [What we are actually building](01-project-and-goal.md) | Clear mental model: A4 silicon vs transitional aids vs `-M virt` control | <span class="a4-st a4-st--ok">Read</span> |
| 02 | [Build qemu-ios & the A4 kernel](02-build-qemu-and-kernel.md) | Pinned checkouts, `ipad1-linux-loader.patch`, zImage, and DTB | <span class="a4-st a4-st--ok">Reproducible</span> |
| 03 | [Boot the first A4 Linux shell](03-boot-a4-linux-shell.md) | Reach BusyBox `~ #` on `ttySAC0` (MMIO `0x82500000`) | <span class="a4-st a4-st--ok">Verified</span> |
| 04 | [Boot the Omarchy ARMv7 rootfs](04-boot-omarchy-rootfs.md) | Mount `/dev/vda`, start systemd, reach `omarchy-a login:` / graphical target | <span class="a4-st a4-st--ok">Verified</span> |
| 05 | [Towards an interactive 640×960 desktop](05-graphical-bringup.md) | Unlock Quickshell, open a terminal, capture framebuffer, verify on-disk proof | <span class="a4-st a4-st--ok">Verified (transitional)</span> |
