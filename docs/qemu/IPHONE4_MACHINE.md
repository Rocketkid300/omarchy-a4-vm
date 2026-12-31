# QEMU `iPhone-4` Machine & Linux Loader

<div class="a4-meta-bar">
  <span><strong>Upstream:</strong> <code>blake-lucas/qemu-ios</code> @ <code>caccc2bd</code></span>
  <span><strong>Patch:</strong> <code>patches/qemu/ipad1-linux-loader.patch</code></span>
  <span><strong>Files touched:</strong> 2 (<code>hw/arm/ipad1.c</code>, <code>hw/arm/meson.build</code>)</span>
</div>

Our entire diff against upstream `qemu-ios` is 257 lines across two files (`patches/qemu/ipad1-linux-loader.patch`). It applies cleanly against pinned commit `caccc2bd009c066718695ef20ac83e3541c45fcb`.

## What `hw/arm/ipad1.c` changes

| Symbol / change | Purpose |
|---|---|
| `#include "system/device_tree.h"`, `<libfdt.h>` | Enables FDT loading and `/chosen` patching. |
| `bool linux_boot;` | Tracks whether `-kernel` direct boot is active. |
| `A4_LINUX_KERNEL_LOAD`, `A4_LINUX_DTB_LOAD`, `A4_LINUX_DTB_RESERVE` | `0x42000000`, `0x48000000`, `0x00200000`. |
| `ipad1_linux_reset(s, cs)` | Reads zImage/DTB/initrd, checks bounds, patches `/chosen`, sets `r0=0`, `r1=0xffffffff`, `r2=dtb_load`, `PC=kernel_load`. |
| `ipad1_cpu_reset()` | Calls `ipad1_linux_reset()` after `cpu_reset(cs)` and returns early, skipping iBoot/kboot edits. |
| `ipad1_init()` | Mutual-exclusion guard across `-kernel`, `iboot=`, `bootrom=`, `kboot=`; enforces `-dtb` with `-kernel`. |
| 3× transitional `virtio-mmio` transports (`force-legacy=false`) | Block `0x90000000` / IRQ `0x7f` (VIC3:31), keyboard `0x90001000` / IRQ `0x7e` (VIC3:30), mouse `0x90002000` / IRQ `0x7d` (VIC3:29). Modern virtio-mmio is required by Linux `virtio_input` (`VIRTIO_F_VERSION_1`). |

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
2. Because SDL, GTK, and VNC are all disabled, the resulting binary is **headless** (serial output only). Framebuffer proof is captured via QMP `pmemsave` of guest physical `0x4F700000` (see `docs/gallery.md`); enabling a display backend is optional for local interactive debugging.
