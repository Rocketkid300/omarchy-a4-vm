# Boot Timeline — verified A4 evidence

<div class="a4-meta-bar">
  <span><strong>Log:</strong> <code>logs/a4-serial-1.log</code> (sha256 <code>7328b5e9…4ae482</code>)</span>
  <span><strong>Target:</strong> <code>-M iPhone-4</code> (A4 / S5L8930, qemu-ios minimal)</span>
</div>

Only timestamps present in the captured log appear here. Unmeasured / unverified stages are
marked **not measured** — no values are invented.

| Boot time | Event (verbatim from log) | Evidence line |
|---:|---|---:|
| `0.000000` | `Booting Linux on physical CPU 0x0` | 1 |
| `0.000000` | `Linux version 6.17.0-rc1+ … clang 23.1.4, LLD 23.1.7` | 2 |
| `0.000000` | `OF: fdt: Machine model: Apple iPhone 4 (qemu-ios minimal)` | 5 |
| `0.000000` | `earlycon: s5l0 at MMIO32 0x82500000` | 6 |
| `0.000000` | `VIC @(ptrval): id 0x00041192, vendor 0x41` | 48 |
| `0.000000` | `clocksource: timer: … max_idle_ns: 440795202592 ns` | 53 |
| `2.910000` | `82500000.serial: ttySAC0 at MMIO 0x82500000 (irq = 38) … APPLE S5L` | 150 |
| `2.920000` | `printk: legacy console [ttySAC0] enabled` | 151 |
| `5.420000` | `Run /init as init process` | 209 |
| (initramfs) | `[a4-initramfs] Linux 6.17.0-rc1+ armv7l on Apple iPhone 4 (qemu-ios minimal)` | 221 |
| (shell) | `~ #` | 223 |

## Boot-time ruler (0.00 s → 5.42 s)

```
0.00 s ── CPU / FDT / earlycon / VIC / timer ─────────────────────────────┐
              (kernel image init, no timestamped log lines between 0 and 2.9)
2.91 s ── ttySAC0 UART registered (irq 38) ──────────────────────────────┤
2.92 s ── legacy console [ttySAC0] enabled ──────────────────────────────┤
5.42 s ── Run /init as init process → BusyBox shell (~ #) ───────────────┘
```

## Not measured

- Time from QEMU process start to first serial byte (log starts at kernel time `0.000000`).
- Omarchy userspace stages: `logs/a4-omarchy-3.log` and `logs/a4-omarchy-graphical-3.log`
  reach `multi-user.target` / `graphical.target` and `omarchy-a login:` but carry no
  kernel boot timestamp in the captured serial excerpt used here.
- Graphical desktop render time: not captured on `-M iPhone-4`.
- The `-M virt` control VM screenshots in the gallery are a separate machine and are not
  part of this timeline.

See [Boot Flow](BOOT_FLOW.md) for the source-level handoff (`ipad1_linux_reset`).
