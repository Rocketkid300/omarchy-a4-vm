# Device Tree Reference

<div class="a4-meta-bar">
  <span><strong>Source:</strong> <code>kernel/dts/s5l8930-apple-n90.qemu-ios-min.dts</code></span>
  <span><strong>Binary:</strong> <code>kernel/dts/s5l8930-apple-n90.qemu-ios-min.dtb</code></span>
</div>

Upstream `archeYR/linux` assumes DRAM starts at `0x00000000`. Our minimal DTS rebases DRAM and the framebuffer by `+0x40000000` to match `qemu-ios`, strips peripherals Linux doesn't use yet, and adds transitional virtio-mmio nodes for bring-up (block + keyboard + mouse).

## Node-by-node map

| Node | `compatible` | `reg` | Interrupt | Status / notes |
|---|---|---|---|---|
| `/` | `"apple,n90", "samsung,s5l8930"` | — | — | Matches `mach-s5l8930`. |
| `/chosen/framebuffer@4f700000` | `"simple-framebuffer"` | `0x4f700000 0x258000` | — | `640×960`, `stride=2560`, `a8r8g8b8`. Binds `simpledrm`. |
| `/memory@40000000` | (`device_type = "memory"`) | `0x40000000 0x20000000` | — | 512 MiB DRAM. |
| `/reserved-memory/framebuffer@4f700000` | `no-map` | `0x4f700000 0x258000` | — | Prevents kernel allocator from overwriting scanout RAM. |
| `/cpus/cpu@0` | `"arm,cortex-a8"` | `0` | — | Single core. |
| `/soc/vic0..3` | `"arm,pl192-vic"` | `0xbf200000` .. `0xbf230000` (`0x1000` ea.) | — | Stride `0x10000`. |
| `/soc/timer0` | `"apple,s5l8930-timer"` | `0xbf102000 0x4000` | `vic0 <0x6>` | Driven by `osc24M` (24 MHz). |
| `/soc/uart0` | `"apple,s5l-uart"` | `0x82500000 0x1000` | `vic0 <0x16>` | `reg-io-width = <4>`, `id = <0>`. |
| `/soc/virtio_blk_mmio@90000000` | `"virtio,mmio"` | `0x90000000 0x200` | `vic3 <0x1f>` (IRQ `0x7f`) | **Transitional.** Block transport (`/dev/vda`). Modern virtio-mmio (`force-legacy=false`). |
| `/soc/virtio_input_mmio@90001000` | `"virtio,mmio"` | `0x90001000 0x200` | `vic3 <0x1e>` (IRQ `0x7e`) | **Transitional.** Keyboard input (`virtio-keyboard-device`). |
| `/soc/virtio_pointer_mmio@90002000` | `"virtio,mmio"` | `0x90002000 0x200` | `vic3 <0x1d>` (IRQ `0x7d`) | **Transitional.** Pointer input (`virtio-mouse-device`). |
| `/clocks/osc24M` | `"fixed-clock"` | — | — | `clock-frequency = <24000000>`. |

Note that `chosen/bootargs` inside the DTS is overridden at runtime by `ipad1_linux_reset()` whenever QEMU receives `-append`.

## Compile & validate

```bash
dtc -I dts -O dtb \
  -o kernel/dts/s5l8930-apple-n90.qemu-ios-min.dtb \
  kernel/dts/s5l8930-apple-n90.qemu-ios-min.dts
```

This exact compilation runs on every push and pull request in `.github/workflows/ci.yml`.
