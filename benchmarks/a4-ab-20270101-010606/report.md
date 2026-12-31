# A4 M10 A/B boot benchmark (2027-01-01)

Controlled 3x3 A/B on real `-M iPhone-4` (qemu-ios). **Boot marker timings are measured; guest shutdown was not clean in any trial (see limits).**

## Configs

- **A-original:** default `run-a4-rootfs.sh` append without network-service masks.
- **B-network-masked:** A + `systemd.mask=NetworkManager.service NetworkManager-wait-online.service ModemManager.service bluetooth.service iwd.service wpa_supplicant.service avahi-daemon.service` (no A4 network expected).
- Identical: QEMU binary, kernel, DTB, initrd, disk image, virtio devices, memory append otherwise.

## Per-trial results (host seconds from QEMU start)

| trial | init (kernel s) | init (host s) | multi-user/graphical (host s) | login prompt (host s) | wall s* | clean shutdown | qemu cpu% | rss max MB | load1 mean |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| A-original-t1 | 4.14 | 6.35 | 145.82 | 201.19 | 443.86 | False | 105.89 | 1004.7 | 3.01 |
| A-original-t2 | 4.05 | 9.77 | 145.12 | 188.19 | 430.32 | False | 105.90 | 974.8 | 3.21 |
| A-original-t3 | 4.22 | 6.35 | 141.72 | 180.68 | 421.76 | False | 106.72 | 976.5 | 2.95 |
| B-network-masked-t1 | 4.11 | 6.36 | 123.28 | 141.73 | 383.93 | False | 106.12 | 885.5 | 2.48 |
| B-network-masked-t2 | 4.12 | 6.36 | 127.36 | 143.77 | 384.83 | False | 106.24 | 868.8 | 2.42 |
| B-network-masked-t3 | 4.22 | 6.36 | 125.31 | 143.77 | 385.68 | False | 106.02 | 876.3 | 1.90 |

\*`wall_s` includes a 240s shutdown-timeout because no trial achieved clean guest shutdown; it is **not** a boot-time metric.

## Summary (median / min / max, n=3)

| metric | A original | B network-masked | delta (B-A) |
|---|---:|---:|---:|
| init (host s) | 6.36 (6.35-9.77) | 6.36 (6.36-6.36) | +0.00 |
| graphical (host s) | 145.12 (141.72-145.82) | 125.31 (123.28-127.36) | -19.81 |
| login prompt (host s) | 188.19 (180.68-201.19) | 143.77 (141.73-143.77) | -44.42 |
| qemu cpu% | 105.90 (105.89-106.72) | 106.12 (106.02-106.24) | +0.22 |
| rss max KB | 999928.00 (998176.00-1028792.00) | 897368.00 (889608.00-906760.00) | -102560.00 |
| load1 mean | 3.01 (2.95-3.21) | 2.42 (1.90-2.48) | -0.60 |

## Read

- Config B reached graphical target ~19.8s sooner (median 125.31s vs 145.12s, ~13.7% faster).
- Config B reached login prompt ~44.4s sooner (median 143.77s vs 188.19s, ~23.6% faster).
- Init-to-kernel timing was essentially identical (~4.1s kernel / ~6.4s host) as expected (same kernel/initramfs).
- The difference is consistent across all 3 trials (no overlap between A and B for graphical/login).
- This supports the network-service-mask optimization for the no-network A4 bring-up path, with the limitations below.

## Limits / caveats

- n=3 per config (small sample)
- No clean guest shutdown in any trial; wall_s includes 240s shutdown-timeout overhead
- Disk had dirty ext4 journal from prior unclean runs; journal recovery overhead may affect early boot
- multi-user and graphical markers share same host poll timestamp (serial lines had no kernel timestamps)
- Host load varied (load1 mean 1.9-3.2); single host, TCG only
- Not a measure of physical iPhone 4 hardware

## Evidence

- Raw per-trial JSON: `benchmarks/a4-ab-20270101-010606/*.json`
- Serial logs: `logs/a4-m10-ab-*.log`
- Harness: `scripts/bench-a4-boot-run.py`, `scripts/bench-a4-boot-ab.sh`
- Existing baseline note: `benchmarks/a4-boot-timings-2026-12-31.md`
