#!/usr/bin/env python3
"""Tiny QMP client for the project VM (QMP unix socket in run/qmp.sock).

Usage:
  vmctl.py status
  vmctl.py screendump OUT.ppm [--convert OUT.png]
  vmctl.py key <qcode> [<qcode> ...]        e.g. vmctl.py key 1 2 3 4 5 6 ret
  vmctl.py text 'hello'                     (US layout typing)
  vmctl.py move X Y                         absolute tablet move, 0..32767
  vmctl.py click [left|right]               click at current pointer position
  vmctl.py quit
QMP input-send-event feeds the same input queue as QEMU's own input handlers
(used by the GTK window and VNC): this injects at the QEMU input layer, i.e.
exactly what a host keyboard/mouse would produce for the guest.
"""
import json, os, socket, subprocess, sys, time

PROJ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
QMP_SOCK = os.path.join(PROJ, "run", "qmp.sock")

KEYMAP = {
    '1':'1','2':'2','3':'3','4':'4','5':'5','6':'6','7':'7','8':'8','9':'9','0':'0',
    'a':'a','b':'b','c':'c','d':'d','e':'e','f':'f','g':'g','h':'h','i':'i','j':'j',
    'k':'k','l':'l','m':'m','n':'n','o':'o','p':'p','q':'q','r':'r','s':'s','t':'t',
    'u':'u','v':'v','w':'w','x':'x','y':'y','z':'z','-':'minus','=':'equal',
    '[':'bracket_left',']':'bracket_right',';':'semicolon',"'":'apostrophe',',':'comma',
    '.':'dot','/':'slash','\\':'backslash',' ':'spc','\n':'ret','\t':'tab',
}
SHIFTED = {'!':'1','@':'2','#':'3','$':'4','%':'5','^':'6','&':'7','*':'8','(':'9',')':'0',
           '_':'minus','+':'equal','{':'bracket_left','}':'bracket_right',':':'semicolon',
           '"':'apostrophe','<':'comma','>':'dot','?':'slash','|':'backslash','~':'grave_accent'}


class QMP:
    def __init__(self):
        self.s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        self.s.connect(QMP_SOCK)
        self.f = self.s.makefile("rwb")
        self.readline()
        self.cmd("qmp_capabilities")

    def readline(self):
        line = self.f.readline()
        if not line:
            raise RuntimeError("QMP closed")
        return line.decode()

    def cmd(self, name, args=None):
        msg = {"execute": name}
        if args is not None:
            msg["arguments"] = args
        self.f.write((json.dumps(msg) + "\n").encode())
        self.f.flush()
        while True:
            line = self.readline()
            if not line.strip():
                continue
            try:
                obj = json.loads(line)
            except Exception:
                continue
            if "event" in obj:
                continue
            if "error" in obj:
                raise RuntimeError(f"{name}: {obj['error']}")
            return obj.get("return")


def press(q, qcode, down=True):
    q.cmd("input-send-event", {"events": [{"type": "key", "data": {"key": {"type": "qcode", "data": qcode}, "down": down}}]})


def tap(q, qcode):
    press(q, qcode, True)
    time.sleep(0.03)
    press(q, qcode, False)


def send_text(q, s):
    for ch in s:
        if ch in SHIFTED:
            tap(q, 'shift')
            time.sleep(0.02)
            tap(q, SHIFTED[ch])
        elif ch in KEYMAP:
            tap(q, KEYMAP[ch])
        else:
            raise SystemExit(f"unsupported char {ch!r}")
        time.sleep(0.03)


def main():
    if len(sys.argv) < 2:
        raise SystemExit(__doc__)
    cmd = sys.argv[1]
    q = QMP()
    if cmd == "status":
        print(q.cmd("query-status"))
        print("cpus:", q.cmd("query-cpus-fast"))
    elif cmd == "screendump":
        out = sys.argv[2]
        conv = None
        if "--convert" in sys.argv:
            conv = sys.argv[sys.argv.index("--convert") + 1]
        # human-monitor-command screendump writes a PPM relative to server cwd or abs
        q.cmd("human-monitor-command", {"command-line": f"screendump {out}"})
        print("wrote", out)
        if conv:
            subprocess.run(["convert", out, conv], check=False)
    elif cmd == "key":
        for k in sys.argv[2:]:
            # allow repetitions like 1x3
            if "x" in k and k.split("x")[0].isdigit():
                code, n = k.split("x")
                for _ in range(int(n)):
                    tap(q, code); time.sleep(0.05)
            else:
                tap(q, k)
    elif cmd == "text":
        send_text(q, sys.argv[2])
    elif cmd == "move":
        x, y = int(sys.argv[2]), int(sys.argv[3])
        q.cmd("input-send-event", {"events": [{"type": "abs", "data": {"axis": "x", "value": x}},
                                              {"type": "abs", "data": {"axis": "y", "value": y}}]})
    elif cmd == "click":
        btn = sys.argv[2] if len(sys.argv) > 2 else "left"
        q.cmd("input-send-event", {"events": [{"type": "btn", "data": {"down": True, "button": btn}}]})
        time.sleep(0.05)
        q.cmd("input-send-event", {"events": [{"type": "btn", "data": {"down": False, "button": btn}}]})
    elif cmd == "quit":
        print(q.cmd("quit"))
    else:
        raise SystemExit(__doc__)


if __name__ == "__main__":
    main()
