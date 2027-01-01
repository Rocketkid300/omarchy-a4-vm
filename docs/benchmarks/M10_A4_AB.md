# M10 A4 Boot A/B (2027-01-01)

Controlled 3x3 A/B on real `-M iPhone-4` (qemu-ios, TCG). Not physical iPhone 4 evidence.

- Raw report: `benchmarks/a4-ab-20270101-010606/report.md`
- Raw JSON: `benchmarks/a4-ab-20270101-010606/report.json`
- Manifest entries: `docs/generated/artifacts-manifest.json`

## Configurations

| Config | Delta from A |
|---|---|
| A-original | default `run-a4-rootfs.sh` append (includes existing masks used by launcher) |
| B-network-masked | A + `systemd.mask=NetworkManager.service NetworkManager-wait-online.service ModemManager.service bluetooth.service iwd.service wpa_supplicant.service avahi-daemon.service` |

Same kernel, DTB, initrd, disk image (`disks/omarchy-a4-root-a4.raw`), QEMU binary, machine (`-M iPhone-4`), one trial at a time.

## Results (boot markers, host seconds)

| Metric (median / min-max, n=3) | A original | B network-masked | delta |
|---|---:|---:|---:|
| init | 6.35 (6.35–9.77) | 6.36 (6.36–6.36) | +0.00 |
| multi-user / graphical | 145.12 (141.72–145.82) | 125.31 (123.28–127.36) | **-19.81s (-13.7%)** |
| login prompt | 188.19 (180.68–201.19) | 143.77 (141.73–143.77) | **-44.42s (-23.6%)** |
| qemu cpu% avg | 105.90 (105.89–106.72) | 106.12 (106.02–106.24) | +0.22 |
| qemu rss max | 999.9 MB (998.2–1028.8) | 897.4 MB (889.6–906.8) | -102.6 MB |
| host load1 mean | 3.01 (2.95–3.21) | 2.42 (1.90–2.48) | -0.60 |
| clean shutdown | 0/3 | 0/3 | not measured |

Per-trial graphical/login (host s): A `145.82/201.19`, `145.12/188.19`, `141.72/180.68`. B `123.28/141.73`, `127.36/143.77`, `125.31/143.77`.

## Limitations / not claimed

- **No clean guest shutdown in any trial.** All 6 trials hit the 240s shutdown timeout and were terminated by QMP quit (`shutdown_clean_markers=false`). `wall_s` is polluted by timeout and is not a boot metric.
- Boot marker improvement is observed for graphical/login; it is not an end-to-end clean-boot claim.
- n=3 per config, single host, TCG single-threaded guest behavior, host load varied.
- Disk had dirty ext4 journal recovery from prior unclean runs.
- `multi_user` and `graphical` share the same host poll timestamp because systemd lines in this capture lack kernel timestamps.
- qemu-ios ipad1 has no QMP `system_powerdown` wiring; serial login/poweroff automation was unreliable (harness fix in progress).

## Next

1. Make serial/QMP shutdown deterministic and confirm one clean shutdown.
2. Rerun A/B with clean shutdown evidence.
3. Measure input responsiveness and steady-state CPU/RAM separately.
