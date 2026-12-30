# QEMU `iPhone-4` Machine & Linux Loader

<div class="a4-meta-bar">
  <span><strong>Upstream:</strong> <code>blake-lucas/qemu-ios</code> @ <code>caccc2bd</code></span>
  <span><strong>Patch:</strong> <code>patches/qemu/ipad1-linux-loader.patch</code></span>
  <span><strong>Files touched:</strong> 2 (<code>hw/arm/ipad1.c</code>, <code>hw/arm/meson.build</code>)</span>
</div>

Our entire diff against upstream `qemu-ios` is 230 lines across two files (`patches/qemu/ipad1-linux-loader.patch`, SHA-256 `e505a975b617a7526820a4fea1671642c59826281cc8b3ea61390cc509c9f697`). It applies cleanly against pinned commit `caccc2bd009c066718695ef20ac83e3541c45fcb` and matches the active working tree byte for byte.

## What `hw/arm/ipad1.c` changes

| Lines | Symbol / change | Purpose |
|---|---|---|
| `:55–56` | `#include "system/device_tree.h"`, `<libfdt.h>` | Enables FDT loading and `/chosen` patching. |
| `:366` | `bool linux_boot;` | Tracks whether `-kernel` direct boot is active. |
| `:435–437` | `A4_LINUX_KERNEL_LOAD`, `A4_LINUX_DTB_LOAD`, `A4_LINUX_DTB_RESERVE` | `0x42000000`, `0x48000000`, `0x00200000`. |
| `:727–838` | `ipad1_linux_reset(s, cs)` | Reads zImage/DTB/initrd, checks bounds, patches `/chosen`, sets `r0=0`, `r1=0xffffffff`, `r2=dtb_load`, `PC=kernel_load`. |
| `:854–857` | `ipad1_cpu_reset()` | Calls `ipad1_linux_reset()` after `cpu_reset(cs)` and returns early, skipping iBoot/kboot edits. |
| `:1476–1484` | `ipad1_init()` | Mutual-exclusion guard across `-kernel`, `iboot=`, `bootrom=`, `kboot=`; enforces `-dtb` with `-kernel`. |
| `:2103–2113` | `sysbus_create_simple("virtio-mmio", 0xBF500000ULL, ipad1_irq(s, 0x30))` | Transitional block transport for `/dev/vda`. **Note:** overlaps `s->chipid` (`:1578`) and shares IRQ `0x30` with `s5l8920.vxd` (`:1987`). |

## Why `hw/arm/meson.build` was patched

Upstream only linked `libcrypto` when `host_os == 'windows'`, even though the iOS AES/PKE models call OpenSSL directly on every host. On Arch Linux the link only succeeds accidentally if some other optional library pulls `-lcrypto`. Removing the `if host_os == 'windows'` guard fixes the link explicitly.

## Build flags caveat

`scripts/build-qemu-a4.sh` currently configures QEMU with:

```bash
--target-list=arm-softmmu \
--disable-werror \
--disable-download \
--enable-debug-info \
--disable-docs \
--disable-sdl \
--disable-gtk \
--disable-vnc \
--disable-opengl
```

Two practical consequences:

1. Because `--disable-download` is set, Meson expects `keycodemapdb`, `berkeley-softfloat-3`, and `berkeley-testfloat-3` under `qemu-ios/subprojects/`. `scripts/bootstrap.sh` clones `keycodemapdb`; the softfloat/testfloat wraps may need one networked fetch on a brand-new host.
2. Because SDL, GTK, and VNC are all disabled, the resulting binary is **headless** (serial output only). Enabling a display backend or QMP screendump is required before visually verifying M8/M9 desktop rendering on `-M iPhone-4`.
