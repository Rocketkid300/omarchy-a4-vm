#!/usr/bin/env python3
"""Extract A4 boot timing measurements from serial/journal logs (read-only).

Usage:
  python3 scripts/measure-a4-boot.py [logs/a4-*.log ...]
  python3 scripts/measure-a4-boot.py --json
"""
from __future__ import annotations
import argparse, json, re, sys
from pathlib import Path

KERN_RE = re.compile(r'^\[\s*(\d+\.\d+)\]\s*(.*)$')
JOURNAL_RE = re.compile(r'^\[\s*(\d+\.\d+)\]\s+\S+\s+(.*)$')

MARKERS = [
    ("kernel_start", re.compile(r"Linux version .*")),
    ("simpledrm_fb", re.compile(r"simple-framebuffer .*fb0|simpledrm .*framebuffer")),
    ("virtio_blk_vda", re.compile(r"virtio_blk virtio0: \[vda\]")),
    ("init_exec", re.compile(r"Run /init as init process")),
    ("systemd_userspace", re.compile(r"systemd\[1\]: systemd .* running in system mode|Welcome to Omarchy")),
    ("dbus_started", re.compile(r"Started D-Bus System Message Bus")),
    ("greetd_started", re.compile(r"Started Greeter daemon")),
    ("login_prompts", re.compile(r"Reached target Login Prompts")),
    ("multi_user", re.compile(r"Reached target Multi-User System")),
    ("graphical_target", re.compile(r"Reached target Graphical Interface")),
    ("session_opened", re.compile(r"pam_unix\(greetd-autologin:session\): session opened for user")),
    ("seatd_client", re.compile(r"seatd/seat.c:.*Opened client .* on seat0")),
    ("foot_started", re.compile(r"Started app-foot-")),
    ("poweroff_requested", re.compile(r"poweroff requested from client")),
    ("filesystems_unmounted", re.compile(r"All filesystems unmounted")),
    ("power_off", re.compile(r"Powering off\.|System halted instead|Rebooting\.")),
    ("login_prompt", re.compile(r"omarchy-a login:")),
]

def strip_ansi(s: str) -> str:
    s = re.sub(r'\x1b\[[0-9;]*[A-Za-z]', '', s)
    s = re.sub(r'\x1b[^\[]', '', s)
    return s.replace('\r', '\n')

def parse_log(path: Path):
    raw = path.read_bytes().replace(b'\r', b'\n')
    text = strip_ansi(raw.decode('utf-8', errors='ignore'))
    found = {}
    for line in text.split('\n'):
        line = line.strip()
        if not line:
            continue
        ts = None
        msg = line
        m = KERN_RE.match(line)
        if m:
            ts = float(m.group(1))
            msg = m.group(2).strip()
        else:
            m = JOURNAL_RE.match(line)
            if m:
                ts = float(m.group(1))
                msg = m.group(2).strip()
        for key, rx in MARKERS:
            if key in found:
                continue
            if rx.search(msg) or rx.search(line):
                found[key] = {"seconds": ts, "line": line[:240]}
    return found

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('logs', nargs='*')
    ap.add_argument('--json', action='store_true')
    args = ap.parse_args()
    if args.logs:
        logs = [Path(p) for p in args.logs]
    else:
        logs = sorted(Path('logs').glob('a4-*.log')) + sorted(Path('logs').glob('a4-*-journal.txt'))
    results = []
    for p in logs:
        if not p.exists():
            continue
        results.append({"log": str(p), "bytes": p.stat().st_size, "markers": parse_log(p)})
    if args.json:
        print(json.dumps(results, indent=2))
        return
    for r in results:
        markers = r['markers']
        if not markers:
            continue
        print(f"\n## {r['log']} ({r['bytes']} bytes)")
        for key, _ in MARKERS:
            if key in markers:
                m = markers[key]
                ts = f"{m['seconds']:.3f}s" if m['seconds'] is not None else "?"
                print(f"- {key:24s} {ts:>12s}  {m['line'][:140]}")

if __name__ == '__main__':
    main()
