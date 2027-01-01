#!/usr/bin/env python3
"""Run one A4 iPhone-4 boot trial with timing/host metrics and clean shutdown.

Keeps boot parameters identical except an explicit append override.
Uses QMP for powerdown/quit; never SIGTERMs a running guest as normal evidence.
"""
from __future__ import annotations
import argparse, json, os, re, signal, socket, subprocess, sys, time
from datetime import datetime, timezone
from pathlib import Path

MARKERS = {
    "init_start": re.compile(r"Run /init as init process"),
    "multi_user": re.compile(r"Reached target Multi-User System"),
    "graphical": re.compile(r"Reached target Graphical Interface"),
    "login_prompt": re.compile(r"omarchy-a login:"),
    "shutdown_filesystems": re.compile(r"All filesystems, swaps, loop devices, MD devices and DM devices detached\."),
    "shutdown_poweroff_target": re.compile(r"Reached target System Power-Off"),
    "shutdown_halted": re.compile(r"System halted instead|Powering off\.|reboot: Power down|reboot: System halted"),
    "shutdown_rebooted": re.compile(r"\bRebooting\.|s5l8930_restart"),
}
KERN_TS = re.compile(r"^\[\s*(\d+\.\d+)\]")

def qmp_connect(path, timeout=30):
    deadline = time.time() + timeout
    while time.time() < deadline:
        if os.path.exists(path):
            try:
                s = socket.create_connection(path, timeout=2) if False else socket.socket(socket.AF_UNIX)
                s.settimeout(2)
                s.connect(path)
                s.settimeout(2)
                # greeting
                _ = recv_json(s)
                send_qmp(s, {"execute": "qmp_capabilities"})
                _ = recv_json(s)
                return s
            except Exception:
                time.sleep(0.2)
        else:
            time.sleep(0.2)
    raise RuntimeError(f"QMP socket not ready: {path}")

def recv_json(s):
    buf = b""
    while not buf.endswith(b"\n"):
        chunk = s.recv(4096)
        if not chunk:
            break
        buf += chunk
    for line in buf.splitlines():
        line=line.strip()
        if not line: continue
        try:
            return json.loads(line)
        except Exception:
            continue
    return None

def send_qmp(s, obj):
    s.sendall((json.dumps(obj) + "\n").encode())

def qmp_cmd(s, execute, arguments=None):
    obj = {"execute": execute}
    if arguments:
        obj["arguments"] = arguments
    send_qmp(s, obj)
    # read until response with matching id-less return/error; ignore events
    deadline = time.time() + 5
    while time.time() < deadline:
        try:
            msg = recv_json(s)
        except socket.timeout:
            continue
        if not msg:
            continue
        if "event" in msg:
            continue
        return msg
    return None

def sample_proc(pid):
    out = {"ts": time.time()}
    try:
        with open(f"/proc/{pid}/status") as f:
            for line in f:
                if line.startswith("VmRSS:"): out["vmrss_kb"] = int(line.split()[1])
                if line.startswith("VmHWM:"): out["vmhwm_kb"] = int(line.split()[1])
                if line.startswith("Threads:"): out["threads"] = int(line.split()[1])
        with open(f"/proc/{pid}/stat") as f:
            parts = f.read().split()
        # utime=13 stime=14 (0-based) in /proc/pid/stat
        out["utime_ticks"] = int(parts[13]); out["stime_ticks"] = int(parts[14])
    except Exception as e:
        out["error"] = str(e)
    try:
        load1, load5, load15 = os.getloadavg()
        out["load1"] = load1; out["load5"] = load5; out["load15"] = load15
    except Exception:
        pass
    try:
        # host mem available
        mem = {}
        with open("/proc/meminfo") as f:
            for line in f:
                k,_,v = line.partition(":")
                if k in ("MemAvailable","MemFree","MemTotal"):
                    mem[k] = int(v.strip().split()[0])
        out.update(mem)
    except Exception:
        pass
    return out

ANSI_RE = re.compile(r'\x1b\[[0-9;]*[A-Za-z]')

def tail_new(path, pos):
    with open(path, "rb") as f:
        f.seek(pos)
        data = f.read()
    if not data:
        return pos, ""
    # keep incomplete trailing line for next read (serial log is append-only)
    nl = data.rfind(b"\n")
    if nl == -1:
        return pos, ""
    chunk = data[:nl+1]
    return pos + len(chunk), chunk.decode(errors="replace")

def clean_line(s: str) -> str:
    return ANSI_RE.sub('', s).replace('\r', '')


class SerialTee:
    """Connect to QEMU unix serial socket, tee output to log file, allow writes."""
    def __init__(self, sock_path, log_path):
        self.sock_path = sock_path
        self.log_path = log_path
        self.sock = None
        self._stop = False
        self._buf = b""
        import threading
        self._lock = threading.Lock()
        self._thread = threading.Thread(target=self._run, daemon=True)

    def start(self):
        self._thread.start()

    def _connect(self):
        deadline = time.time() + 30
        while time.time() < deadline and not self._stop:
            if os.path.exists(self.sock_path):
                try:
                    s = socket.socket(socket.AF_UNIX)
                    s.settimeout(1)
                    s.connect(self.sock_path)
                    return s
                except Exception:
                    pass
            time.sleep(0.2)
        return None

    def _run(self):
        s = self._connect()
        if s is None:
            return
        self.sock = s
        with open(self.log_path, "ab") as f:
            while not self._stop:
                try:
                    s.settimeout(0.5)
                    d = s.recv(4096)
                    if not d:
                        break
                    f.write(d); f.flush()
                    with self._lock:
                        self._buf += d
                        if len(self._buf) > 65536:
                            self._buf = self._buf[-65536:]
                except socket.timeout:
                    continue
                except Exception:
                    break

    def send(self, data: bytes):
        if self.sock:
            try:
                self.sock.sendall(data)
            except Exception:
                pass

    def tail_text(self):
        with self._lock:
            return self._buf.decode(errors="replace")

    def stop(self):
        self._stop = True
        try:
            if self.sock:
                self.sock.close()
        except Exception:
            pass

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--name", required=True)
    ap.add_argument("--append", required=True)
    ap.add_argument("--log", required=True)
    ap.add_argument("--qmp", required=True)
    ap.add_argument("--result", required=True)
    ap.add_argument("--disk", default="disks/omarchy-a4-root-a4.raw")
    ap.add_argument("--timeout", type=int, default=900, help="max seconds to wait for login prompt")
    ap.add_argument("--shutdown-timeout", type=int, default=180)
    args = ap.parse_args()

    root = Path(__file__).resolve().parent.parent
    qemu = root/"build-qemu-ios/qemu-system-arm"
    kernel = root/"kernel/build-linux-a4/arch/arm/boot/zImage"
    dtb = root/"kernel/dts/s5l8930-apple-n90.qemu-ios-min.dtb"
    initrd = root/"kernel/initramfs-a4-rootfs.cpio.gz"
    disk = root/args.disk
    log = root/args.log
    qmp_path = args.qmp
    result_path = root/args.result
    for p in [qemu,kernel,dtb,initrd,disk]:
        if not p.exists():
            print(f"missing {p}", file=sys.stderr); sys.exit(2)
    if os.path.exists(qmp_path): os.unlink(qmp_path)
    log.parent.mkdir(parents=True, exist_ok=True)
    result_path.parent.mkdir(parents=True, exist_ok=True)

    # ensure libsndio compat shim (same logic as run-a4-rootfs.sh)
    env = os.environ.copy()
    compat = root/"build-qemu-ios/libcompat/libsndio.so.7"
    if not compat.exists():
        compat.parent.mkdir(parents=True, exist_ok=True)
        for cand in ["/usr/lib/libsndio.so.7","/usr/lib/libsndio.so.9","/usr/lib/libsndio.so"]:
            if os.path.exists(cand):
                os.symlink(cand, compat); break
    if compat.exists():
        env["LD_LIBRARY_PATH"] = str(compat.parent) + (":"+env["LD_LIBRARY_PATH"] if env.get("LD_LIBRARY_PATH") else "")

    serial_sock = qmp_path + ".serial"
    if os.path.exists(serial_sock): os.unlink(serial_sock)
    cmd = [str(qemu), "-M","iPhone-4",
        "-kernel",str(kernel),"-dtb",str(dtb),"-initrd",str(initrd),"-append",args.append,
        "-drive",f"if=none,id=hd0,file={disk},format=raw,readonly=off",
        "-device","virtio-blk-device,drive=hd0,bus=virtio-mmio-bus.0",
        "-device","virtio-keyboard-device,bus=virtio-mmio-bus.1",
        "-device","virtio-mouse-device,bus=virtio-mmio-bus.2",
        "-display","none","-monitor","none",
        "-serial",f"unix:{serial_sock},server,nowait",
        "-qmp",f"unix:{qmp_path},server,nowait"]
    host_before = sample_proc(os.getpid()) # placeholder; real sampling after spawn
    t_start = time.time()
    t_start_iso = datetime.now(timezone.utc).astimezone().isoformat()
    proc = subprocess.Popen(cmd, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    serial_tee = SerialTee(serial_sock, str(log))
    serial_tee.start()
    samples = []
    markers = {}
    log_pos = 0
    login_seen = False
    shutdown_requested = None
    shutdown_clean = False
    timed_out = False
    qmp = None
    try:
        # wait for qmp
        qmp = qmp_connect(qmp_path, timeout=30)
        while True:
            now = time.time()
            if proc.poll() is not None:
                break
            samples.append(sample_proc(proc.pid))
            # drain QMP events to avoid socket buffer blocking (bounded)
            try:
                qmp.settimeout(0.05)
                for _ in range(20):
                    try:
                        d = qmp.recv(4096)
                        if not d:
                            break
                    except Exception:
                        break
            except Exception:
                pass
            # read new log bytes
            try:
                log_pos, chunk = tail_new(log, log_pos)
            except FileNotFoundError:
                chunk = ""
            if chunk:
                for raw_line in chunk.splitlines():
                    line = clean_line(raw_line)
                    m = KERN_TS.match(line)
                    kts = float(m.group(1)) if m else None
                    for name, rx in MARKERS.items():
                        if name not in markers and rx.search(line):
                            markers[name] = {"host_seconds": now - t_start, "kernel_seconds": kts, "line": line.strip()[:240]}
            boot_reached = ("login_prompt" in markers) or ("graphical" in markers and (now - t_start) > 120 and (markers["graphical"].get("host_seconds") is not None) and (now - t_start - markers["graphical"]["host_seconds"] > 60))
            # Fallback: if graphical target reached but no login prompt after 60s, proceed to shutdown.
            if not login_seen and "graphical" in markers and "login_prompt_wait_exceeded" not in markers:
                ghs = markers["graphical"].get("host_seconds")
                if ghs is not None and (now - t_start - ghs) > 60:
                    markers["login_prompt_wait_exceeded"] = {"host_seconds": now - t_start, "note": "graphical reached but no login prompt; proceeding with clean shutdown"}
                    boot_reached = True
            if not login_seen and boot_reached:
                login_seen = True
                shutdown_requested = time.time()
                markers["shutdown_requested"] = {"host_seconds": shutdown_requested - t_start}
                autopoweroff = 'a4.autopoweroff=1' in args.append
                if autopoweroff:
                    markers["shutdown_mode"] = {"mode": "guest_autopoweroff", "host_seconds": shutdown_requested - t_start}
                else:
                    # Try clean guest shutdown via serial console login (tablet/omarchy).
                    try:
                        def _serial_poweroff():
                            def clean(t):
                                return ANSI_RE.sub('', t).replace('\r', '')

                            def wait_for(pattern, timeout=60):
                                deadline = time.time() + timeout
                                pat = pattern.lower()
                                while time.time() < deadline:
                                    txt = clean(serial_tee.tail_text()).lower()
                                    if pat in txt:
                                        return True
                                    time.sleep(1)
                                return False

                            # Nudge getty, then login. Login prompt was already seen in the log.
                            serial_tee.send(b'\n')
                            time.sleep(3)
                            serial_tee.send(b'tablet\n')
                            if not wait_for('password:', timeout=60):
                                # retry once
                                serial_tee.send(b'\n')
                                time.sleep(2)
                                serial_tee.send(b'tablet\n')
                                wait_for('password:', timeout=30)
                            time.sleep(1)
                            serial_tee.send(b'omarchy\n')
                            # Give zsh/starship/atuin time to finish startup on slow TCG.
                            time.sleep(25)

                            # Confirm shell is responsive before poweroff.
                            ready = False
                            for attempt in range(8):
                                serial_tee.send(b'\x03')
                                time.sleep(0.3)
                                serial_tee.send(b'\x15')
                                time.sleep(0.3)
                                serial_tee.send(b'echo __A4_SHUTDOWN_READY__\n')
                                time.sleep(6)
                                txt = clean(serial_tee.tail_text())
                                # Marker must appear twice (command echo + command output).
                                if txt.count('__A4_SHUTDOWN_READY__') >= 2:
                                    ready = True
                                    break
                                time.sleep(4)

                            # Power off via sudo with password on stdin.
                            serial_tee.send(b'\x03')
                            time.sleep(0.3)
                            serial_tee.send(b'\x15')
                            time.sleep(0.3)
                            serial_tee.send(b'echo omarchy | sudo -S systemctl poweroff --no-wall\n')
                            markers["shutdown_poweroff_cmd_sent"] = {"host_seconds": time.time() - t_start, "shell_ready": ready}
                        import threading as _th
                        _th.Thread(target=_serial_poweroff, daemon=True).start()
                        markers["shutdown_serial_sent"] = {"host_seconds": time.time() - t_start}
                    except Exception as e:
                        markers["shutdown_serial_error"] = {"error": str(e), "host_seconds": time.time()-t_start}
                    # Also request QMP powerdown as fallback (may be no-op on iPhone-4).
                    try:
                        qmp_cmd(qmp, "system_powerdown")
                        markers["shutdown_qmp_powerdown"] = {"host_seconds": time.time() - t_start}
                    except Exception as e:
                        markers["shutdown_request_error"] = {"error": str(e), "host_seconds": time.time()-t_start}
            rebooted = "shutdown_rebooted" in markers
            if login_seen and ("shutdown_filesystems" in markers or "shutdown_halted" in markers) and not rebooted:
                shutdown_clean = True
                # give it a moment then quit qemu
                time.sleep(5)
                try:
                    qmp_cmd(qmp, "quit")
                except Exception:
                    pass
                break
            if rebooted and "shutdown_rebooted_seen" not in markers:
                markers["shutdown_rebooted_seen"] = {"host_seconds": now - t_start}
            # fallback: if powerdown didn't trigger shutdown, try ctrl-alt-del (not in autopoweroff mode)
            autopoweroff = 'a4.autopoweroff=1' in args.append
            if (not autopoweroff) and login_seen and shutdown_requested and (now - shutdown_requested) > 60 and "shutdown_ctrl_alt_del" not in markers:
                try:
                    qmp_cmd(qmp, "send-key", {"keys": [{"type":"qcode","data":"ctrl"},{"type":"qcode","data":"alt"},{"type":"qcode","data":"delete"}]})
                    markers["shutdown_ctrl_alt_del"] = {"host_seconds": now - t_start}
                except Exception as e:
                    markers["shutdown_ctrl_alt_del_error"] = {"error": str(e), "host_seconds": now - t_start}
            if (not autopoweroff) and login_seen and shutdown_requested and (now - shutdown_requested) > 150 and "shutdown_powerdown_retry" not in markers:
                try:
                    qmp_cmd(qmp, "system_powerdown")
                    markers["shutdown_powerdown_retry"] = {"host_seconds": now - t_start}
                except Exception:
                    pass
            if not login_seen and (now - t_start) > args.timeout:
                timed_out = True
                markers["timeout"] = {"host_seconds": now - t_start}
                try:
                    qmp_cmd(qmp, "system_powerdown")
                except Exception:
                    pass
                # wait a bit for clean shutdown then quit
                time.sleep(30)
                try:
                    qmp_cmd(qmp, "quit")
                except Exception:
                    pass
                break
            if login_seen and shutdown_requested and (now - shutdown_requested) > args.shutdown_timeout:
                markers["shutdown_timeout"] = {"host_seconds": now - t_start}
                try:
                    qmp_cmd(qmp, "quit")
                except Exception:
                    pass
                break
            time.sleep(2)
    finally:
        try:
            if qmp: qmp.close()
        except Exception: pass
        try:
            serial_tee.stop()
        except Exception: pass
    try:
        proc.wait(timeout=30)
    except Exception:
        proc.kill(); proc.wait(timeout=10)
    t_end = time.time()
    # final log scan
    try:
        _, chunk = tail_new(log, log_pos)
        for raw_line in chunk.splitlines():
            line = clean_line(raw_line)
            m = KERN_TS.match(line)
            kts = float(m.group(1)) if m else None
            for name, rx in MARKERS.items():
                if name not in markers and rx.search(line):
                    markers[name] = {"host_seconds": None, "kernel_seconds": kts, "line": line.strip()[:240]}
    except Exception:
        pass

    # compute host cpu percent (rough)
    utime = [s.get("utime_ticks") for s in samples if "utime_ticks" in s]
    stime = [s.get("stime_ticks") for s in samples if "stime_ticks" in s]
    cpu_ticks = (utime[-1]-utime[0] + stime[-1]-stime[0]) if len(utime)>1 else None
    clk = os.sysconf(os.sysconf_names["SC_CLK_TCK"])
    cpu_seconds = cpu_ticks/clk if cpu_ticks is not None else None
    rss = [s.get("vmrss_kb") for s in samples if "vmrss_kb" in s]
    load1 = [s.get("load1") for s in samples if "load1" in s]
    result = {
        "name": args.name,
        "append": args.append,
        "log": str(log),
        "qmp_socket": qmp_path,
        "disk": str(disk),
        "start_iso": t_start_iso,
        "end_iso": datetime.now(timezone.utc).astimezone().isoformat(),
        "wall_seconds": round(t_end - t_start, 3),
        "exit_code": proc.returncode,
        "timed_out": timed_out,
        "login_seen": login_seen,
        "shutdown_requested": shutdown_requested is not None,
        "shutdown_clean_markers": shutdown_clean,
        "markers": markers,
        "host": {
            "sample_count": len(samples),
            "qemu_cpu_seconds": round(cpu_seconds,3) if cpu_seconds is not None else None,
            "qemu_cpu_pct_avg": round((cpu_seconds/(t_end-t_start))*100,2) if cpu_seconds and (t_end-t_start)>0 else None,
            "qemu_rss_kb_min": min(rss) if rss else None,
            "qemu_rss_kb_max": max(rss) if rss else None,
            "qemu_rss_kb_mean": round(sum(rss)/len(rss),1) if rss else None,
            "host_load1_min": min(load1) if load1 else None,
            "host_load1_max": max(load1) if load1 else None,
            "host_load1_mean": round(sum(load1)/len(load1),3) if load1 else None,
        },
        "cmd": cmd,
    }
    result_path.write_text(json.dumps(result, indent=2) + "\n")
    print(json.dumps(result, indent=2))
    return 0 if login_seen else 1

if __name__ == "__main__":
    raise SystemExit(main())
