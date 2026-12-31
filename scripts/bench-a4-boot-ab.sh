#!/usr/bin/env bash
set -euo pipefail
PROJ="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PROJ"
TS="$(date +%Y%m%d-%H%M%S)"
OUTDIR="benchmarks/a4-ab-${TS}"
mkdir -p "$OUTDIR"

DISK="disks/omarchy-a4-root-a4.raw"

APPEND_A="earlycon=s5l,0x82500000 console=ttySAC0,115200 rdinit=/init root=/dev/vda rw rootwait panic=-1 loglevel=7 systemd.mask=omarchy-powerd.service systemd.mask=serial-getty@ttyGS0.service systemd.mask=serial-getty@ttyAMA0.service systemd.mask=dev-zram0.swap systemd.mask=systemd-zram-setup@zram0.service systemd.mask=orchard-usb-network.service systemd.mask=dev-ttyAMA0.device systemd.mask=sys-subsystem-net-devices-usb0.device"
APPEND_B="earlycon=s5l,0x82500000 console=ttySAC0,115200 rdinit=/init root=/dev/vda rw rootwait panic=-1 loglevel=7 systemd.mask=omarchy-powerd.service systemd.mask=serial-getty@ttyGS0.service systemd.mask=serial-getty@ttyAMA0.service systemd.mask=dev-zram0.swap systemd.mask=systemd-zram-setup@zram0.service systemd.mask=orchard-usb-network.service systemd.mask=dev-ttyAMA0.device systemd.mask=sys-subsystem-net-devices-usb0.device systemd.mask=NetworkManager.service systemd.mask=NetworkManager-wait-online.service systemd.mask=ModemManager.service systemd.mask=bluetooth.service systemd.mask=iwd.service systemd.mask=wpa_supplicant.service systemd.mask=avahi-daemon.service"

run_trial() {
  local name="$1" append="$2" trial="$3"
  local log="logs/a4-m10-ab-${name}-t${trial}-${TS}.log"
  local res="$OUTDIR/${name}-t${trial}.json"
  local qmp="/tmp/a4-ab-${name}-t${trial}.qmp"
  rm -f "$qmp"
  # safety: never run two QEMUs on the same disk
  if pgrep -f qemu-system-arm >/dev/null 2>&1; then
    echo "ERROR: qemu-system-arm already running; refusing to start $name t$trial" >&2
    return 1
  fi
  if command -v fuser >/dev/null 2>&1 && fuser "$DISK" >/dev/null 2>&1; then
    echo "ERROR: $DISK is in use; refusing to start $name t$trial" >&2
    return 1
  fi
  echo "=== TRIAL $name t$trial $(date -Iseconds) ==="
  if python3 scripts/bench-a4-boot-run.py \
    --name "${name}-t${trial}" \
    --append "$append" \
    --log "$log" \
    --qmp "$qmp" \
    --result "$res" \
    --timeout 900 \
    --shutdown-timeout 240; then
    echo "=== DONE $name t$trial $(date -Iseconds) ==="
  else
    echo "=== FAIL $name t$trial $(date -Iseconds) ===" >&2
  fi
  sleep 15
}

# B first (current/faster), then A. Interleave? no - keep configs grouped but record host load.
for t in 1 2 3; do run_trial "B-network-masked" "$APPEND_B" "$t"; done
for t in 1 2 3; do run_trial "A-original" "$APPEND_A" "$t"; done

python3 - <<'PY' "$OUTDIR"
import json,glob,sys,statistics
outdir=sys.argv[1]
rows=[]
for p in sorted(glob.glob(outdir+'/*.json')):
    r=json.load(open(p))
    m=r.get('markers',{})
    def ks(name): 
        v=m.get(name); return v.get('kernel_seconds') if v else None
    rows.append({
        'name': r['name'],
        'wall_s': r['wall_seconds'],
        'login': r.get('login_seen'),
        'clean_shutdown': r.get('shutdown_clean_markers'),
        'init_kernel_s': ks('init_start'),
        'init_host_s': (m.get('init_start') or {}).get('host_seconds'),
        'multi_user_kernel_s': ks('multi_user'),
        'multi_user_host_s': (m.get('multi_user') or {}).get('host_seconds'),
        'graphical_kernel_s': ks('graphical'),
        'graphical_host_s': (m.get('graphical') or {}).get('host_seconds'),
        'login_prompt_host_s': (m.get('login_prompt') or {}).get('host_seconds'),
        'qemu_cpu_pct': r.get('host',{}).get('qemu_cpu_pct_avg'),
        'rss_max_kb': r.get('host',{}).get('qemu_rss_kb_max'),
        'load1_mean': r.get('host',{}).get('host_load1_mean'),
    })
print(json.dumps(rows, indent=2))
open(outdir+'/summary.json','w').write(json.dumps(rows, indent=2)+'\n')
PY
echo "OUTDIR=$OUTDIR"
