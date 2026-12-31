# A4 Boot Timings (M10 baseline)

Measured 2026-12-31 from existing logs. No new QEMU runs for this record except the boots already captured.

## Method

- Serial log kernel timestamps: `[    X.XXXXXX]` seconds since kernel start (from `-M iPhone-4` serial console).
- Boot-8 journal timestamps: `[  XXX.XXXXXX]` seconds since kernel start as recorded by systemd journal (`logs/a4-omarchy-graphical-8-journal.txt`); kernel line appears at 39.100s in journal but corresponds to kernel t=0 in serial log. Use journal deltas relative to `kernel_start` (39.100s) when comparing with serial-log times.
- Extraction: `python3 scripts/measure-a4-boot.py [logs...]` (reads logs only).

## Measured timings

| Boot | Log | Kernel→init | Kernel→simpledrm fb | Kernel→virtio-blk | Graphical target | Login/session | Shutdown evidence |
|---|---|---:|---:|---:|---:|---:|---|
| M7 shell (serial-1) | `logs/a4-serial-1.log` | 5.420s | n/a | n/a | n/a | shell prompt after init | n/a |
| Omarchy multi-user (om3) | `logs/a4-omarchy-3.log` | 5.340s | 3.370s | 4.300s | not reached (multi-user) | `omarchy-a login:` | n/a |
| Graphical-3 (partial) | `logs/a4-omarchy-graphical-3.log` | ? | ? | 5.790s | reached (serial, timestamp unparsed) | `omarchy-a login:` | n/a |
| Graphical-8 (desktop verified) | `logs/a4-omarchy-graphical-8.log` / `-journal.txt` | 5.630s (serial) / 2.149s delta (journal) | 3.970s | 4.740s | 178.097s journal (~138.997s after kernel start) | greetd session 182.794s journal; seatd client 253.223s journal; foot 875.850s journal | poweroff requested 1055.484s journal; unmounted 1087.820s kernel; halted 1088.600s |
| Boot 9 (persistence, full boot) | `logs/a4-m9-persist-boot9-20261231-112549.log` | 14.380s | 8.500s | 11.210s | reached (ANSI status line; no kernel timestamp on status line) | `omarchy-a login:` seen | clean reboot: unmounted 1099.720s; reboot 1101.630s |
| Boot 10 (proof initramfs) | `logs/a4-m9-persist-boot10-proof-20261231-112549.log` | 4.530s | 2.650s | 3.480s | n/a (proof initramfs) | proof read at ~6.2s | halted 6.570s |

## Boot-8 key deltas (journal, relative to kernel_start = 39.100s)

| Milestone | Journal time | Delta from kernel start |
|---|---:|---:|
| Kernel/start | 39.100s | 0.000s |
| simpledrm fb | 40.314s | 1.214s |
| virtio-blk vda | 40.764s | 1.664s |
| Run /init | 41.249s | 2.149s |
| systemd running | 41.354s | 2.254s |
| D-Bus started | 148.334s | 109.234s |
| Greeter daemon started | 177.359s | 138.259s |
| Login prompts | 177.967s | 138.867s |
| Multi-user target | 178.027s | 138.927s |
| Graphical target | 178.097s | 138.997s |
| greetd autologin session | 182.794s | 143.694s |
| seatd client opened | 253.223s | 214.123s |
| foot terminal started | 875.850s | 836.750s |
| poweroff requested | 1055.484s | 1016.384s |

## Observations (factual)

- TCG single-core (`-smp 1`, default qemu-ios TCG) dominates boot time. Kernel-to-userspace is fast (2-6s kernel side), but systemd userspace services are slow.
- D-Bus start is a major gap in boot 8 (~107s from systemd running to D-Bus started). Earlier graphical-3 log noted 1m51s D-Bus delay.
- Boot 9 shows much slower early kernel/init timings (init 14.380s vs 5.6s in boot 8) — variance/caching/host load possible; not isolated.
- Proof initramfs boot (boot 10) is fast (init 4.53s, proof complete by ~6.2s, halted 6.57s) because it skips systemd/graphical stack.
- PAM/PIN unlock wall-clock cost is ~60-70s (from PROGRESS, not re-timed in this record).
- No CPU/RAM host-side measurements were captured in this baseline. No input-latency measurement was captured.

## Not measured / next

- Repeatable host-side wall-clock measurement script around QEMU launch (M10).
- CPU/RAM usage (`/proc`, `time`, `ps`) during boot.
- Input responsiveness latency.
- A/B comparisons after any optimization.
