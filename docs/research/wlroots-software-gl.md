# wlroots/Labwc software rendering on QEMU ARM virt (virtio-gpu, no virgl)

## Scope / evidence
- Target: Arch Linux ARM armv7h guest, QEMU `virt` (TCG, x86_64 host), `virtio-gpu-pci` 2D only (no virgl), host Linux/Wayland (Hyprland).
- Sources: wlroots/Labwc/Mesa/QEMU docs + issue reports. Marked **[inferred]** where not directly verified on this exact ALARM image.

## 1) wlroots renderer choice (virtio-gpu DRM dumb buffers, no 3D)

**Common DRM/seat baseline (both):** wlroots DRM backend needs KMS device + DRM master (logind session or `seatd`); kernel needs `CONFIG_DRM_VIRTIO_GPU` (`virtio_gpu` => `/dev/dri/card0`, usually also `/dev/dri/renderD128`). Env: `WLR_BACKENDS=drm,libinput` `WLR_DRM_DEVICES=/dev/dri/card0` `WLR_NO_HARDWARE_CURSORS=1` (virtio-gpu cursor planes often problematic). Labwc also needs the initial-modeset fix (#3656) to avoid black screen with software cursors. [wlroots env_vars.md; labwc environment/output.c PR #3656]

| Option | How | Works with virtio-gpu 2D? | Notes |
|---|---|---|---|
| **A. Pixman (recommended primary)** | `WLR_RENDERER=pixman` | **Yes, best fit** [inferred/recommended] | CPU compositor; no EGL/GBM/render-node needed. DRM backend still modesets dumb buffers. Avoids llvmpipe/EGL failures. |
| **B. GLES2 + llvmpipe** | `WLR_RENDERER=gles2 WLR_RENDERER_ALLOW_SOFTWARE=1 LIBGL_ALWAYS_SOFTWARE=1` (+ `GALLIUM_DRIVER=llvmpipe`) | **Possible but fragile** | Needs EGL/GLES2 + GBM/DRI path; usually expects usable DRM render node/GBM. virtio-gpu has render node but 2D has no virgl 3D; software GBM (`kms_swrast_dri.so` via GBM DRI backend) may work, but reported failures/crashes exist (sway #6809 GLES2 llvmpipe crash; #8552 DRI2/screen creation fail; wlroots #2871 llvmpipe without DRM node open). |

**Render-node fact:** virtio-gpu exposes KMS card; render node presence alone does not mean accelerated GL. GLES2 renderer is not "pixman-simple"; it is EGL-driven. [wlroots env_vars; QEMU virtio-gpu docs]

## 2) Mesa on Arch Linux ARM armv7

- Arch x86_64 `mesa` files include `kms_swrast_dri.so`, `swrast_dri.so`, `dri_gbm.so`, `libgallium-*.so` (llvmpipe/swrast present). [Arch mesa file list]
- ALARM armv7h `mesa` (`1:26.3.3-1`, same pkgbase) ships DRI drivers (`usr/lib/dri/*_dri.so`) and split `vulkan-swrast` (lavapipe). **[inferred]** `kms_swrast/swrast` likely present as on Arch, but verify on guest: `pacman -Ql mesa | grep -E 'kms_swrast|swrast_dri|dri_gbm|libgallium'`.
- Force software GL: `LIBGL_ALWAYS_SOFTWARE=1`. Driver selection: `MESA_LOADER_DRIVER_OVERRIDE=zink|kms_swrast|...` (Mesa docs); Gallium: `GALLIUM_DRIVER=llvmpipe` (common). For GBM/KMS software path: `GBM_BACKEND=dri` may be needed; for surfaceless tests `EGL_PLATFORM=surfaceless`. [Mesa envvars]

## 3) Qt/Wayland / Omarchy (Quickshell/Qt Quick) clients

- Compositor renderer != client renderer. With wlroots **pixman**, clients still use their own Wayland EGL/GL path; GL clients can use llvmpipe if Mesa Wayland EGL works. [inferred]
- Friction: dmabuf/GL buffer sharing vs wl_shm; software GL may prefer SHM. Qt Quick/Quickshell may need software RHI to avoid GL: `QSG_RHI_BACKEND=software` (or `QT_QUICK_BACKEND=software` on older Qt); otherwise `QT_QPA_PLATFORM=wayland LIBGL_ALWAYS_SOFTWARE=1`.
- **Recommended "no GPU" combo:** compositor `WLR_RENDERER=pixman` + clients on Qt software RHI or Mesa llvmpipe. This isolates compositor from EGL. Use GLES2+llvmpipe compositor only as fallback. **[recommendation]**

## 4) QEMU host display (Wayland host)

- `virt` machine has no default display device; add one explicitly. [QEMU arm virt docs]
- Use 2D virtio-gpu: `-device virtio-gpu-pci,xres=1280,yres=800 -display gtk,gl=off` (or `sdl,gl=off`). `gl=off` = no host GL/virglrenderer; required for non-virgl 2D path. Do **not** use `virtio-gpu-gl-pci` (needs virgl/GL). [QEMU virtio-gpu docs]
- `-vga none` recommended to avoid conflicting VGA device on virt. [recommendation/practical]
- Input: add `-device virtio-keyboard-pci -device virtio-tablet-pci`. Resolution via `xres/yres` (and optionally `edid=on`). 

## 5) Pitfalls / checklist
- `Failed to open DRM device` / no master: run inside logind session or start `seatd` (`rtkit` not required); ensure user in `video,input,seat`.
- No `/dev/dri/card0`: missing `virtio_gpu` / kernel config.
- Black screen w/ software cursors: update Labwc (PR #3656) or keep `WLR_NO_HARDWARE_CURSORS=1`.
- Try `WLR_DRM_NO_MODIFIERS=1`; only debug with `WLR_DRM_NO_ATOMIC=1`.
- Set `XDG_RUNTIME_DIR` (`/run/user/$(id -u)`), run via `dbus-run-session labwc`.
- TCG is slow; expect sluggish Qt Quick animations.

## 6) Fallback compositors (same rootfs)
- **Cage** (smoke test): `WLR_RENDERER=pixman WLR_NO_HARDWARE_CURSORS=1 cage -- foot`.
- **Sway**: similar wlroots envs; heavier.
- **Weston**: `weston --backend=drm-backend.so --use-pixman` (independent implementation).
- **Xorg emergency**: modesetting/fbdev + XFCE/openbox (`xorg-server xf86-video-fbdev`/modesetting) — most robust, not Wayland.

## Recommended configs

**Primary (QEMU):**
```sh
qemu-system-arm -machine virt -cpu cortex-a15 -m 2048 \
  -device virtio-gpu-pci,xres=1280,yres=800 -display gtk,gl=off -vga none \
  -device virtio-keyboard-pci -device virtio-tablet-pci \
  -kernel ... -initrd ... -append "root=/dev/vda2 rw console=ttyAMA0" \
  -drive if=virtio,file=disk.img,format=raw -nic user,model=virtio-net-pci
```
**Primary (guest session):**
```sh
export XDG_RUNTIME_DIR=/run/user/$(id -u)
export WLR_BACKENDS=drm,libinput WLR_DRM_DEVICES=/dev/dri/card0
export WLR_NO_HARDWARE_CURSORS=1 WLR_RENDERER=pixman
export LIBGL_ALWAYS_SOFTWARE=1   # for GL clients
dbus-run-session labwc
```
**Fallback (guest, GLES2+llvmpipe):**
```sh
export WLR_RENDERER=gles2 WLR_RENDERER_ALLOW_SOFTWARE=1
export LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=llvmpipe GBM_BACKEND=dri
export WLR_NO_HARDWARE_CURSORS=1 WLR_BACKENDS=drm,libinput
dbus-run-session labwc
```

## Citations
- wlroots env vars: https://raw.githubusercontent.com/swaywm/wlroots/master/docs/env_vars.md
- Labwc env/black-screen fix: https://raw.githubusercontent.com/labwc/labwc/master/docs/environment ; https://github.com/labwc/labwc/pull/3656
- Mesa env vars: https://docs.mesa3d.org/envvars.html
- QEMU virtio-gpu/arm virt: https://www.qemu.org/docs/master/system/devices/virtio/virtio-gpu.html ; https://www.qemu.org/docs/master/system/arm/virt.html
- wlroots/sway issues (risk): https://github.com/swaywm/wlroots/issues/2871 ; https://github.com/swaywm/sway/issues/6809 ; https://github.com/swaywm/sway/issues/8552
- Arch/ALARM mesa: https://archlinux.org/packages/extra/x86_64/mesa/files/ ; https://archlinuxarm.org/packages/armv7h/mesa
