#!/usr/bin/env python3
"""Tests for scripts/artifact-manifest.py (deterministic evidence manifest)."""
import importlib.util, json, os, subprocess, sys, tempfile, shutil

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCRIPT = os.path.join(ROOT, "scripts", "artifact-manifest.py")


def load_mod(root):
    spec = importlib.util.spec_from_file_location("manifest_mod", SCRIPT)
    m = importlib.util.module_from_spec(spec)
    # Patch ROOT before executing main by monkeypatching module globals after load.
    spec.loader.exec_module(m)
    m.ROOT = root
    m.OUT = os.path.join(root, "docs", "generated", "artifacts-manifest.json")
    return m


def touch(root, rel, data):
    p = os.path.join(root, rel)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "wb") as f:
        f.write(data)


def base_repo(root):
    for r in ["patches/qemu/ipad1-linux-loader.patch", "logs/a4-serial-1.log",
              "logs/a4-omarchy-3.log", "logs/a4-omarchy-graphical-3.log",
              "logs/a4-probe-fb.log", "logs/a4-probe-vda.log",
              "dependencies.lock", "requirements.txt", "mkdocs.yml"]:
        touch(root, r, b"x\n")


def test_deterministic_and_hashes():
    d = tempfile.mkdtemp()
    try:
        base_repo(d)
        touch(d, "logs/serial-empty.log", b"")
        touch(d, "logs/with-unicode.log", "[    1.000000] \u00e9\u4e2d\u6587\n".encode())
        touch(d, "logs/with space.log", b"hello\n")
        touch(d, "logs/bad-ts.log", b"not a timestamp\n")
        m = load_mod(d)
        m.main(); a = open(m.OUT, "rb").read()
        m.main(); b = open(m.OUT, "rb").read()
        assert a == b, "output not deterministic"
        data = json.loads(a)
        paths = {e["path"]: e for e in data["logs"]}
        assert paths["logs/a4-serial-1.log"]["line_count" if "line_count" in paths["logs/a4-serial-1.log"] else "lines"] == 1
        assert paths["logs/bad-ts.log"]["first_boot_ts_s"] is None
        assert "logs/with space.log" in paths
        assert paths["logs/with-unicode.log"]["bytes"] > 0
        # change source -> hash must change
        h1 = paths["logs/a4-serial-1.log"]["sha256"]
        touch(d, "logs/a4-serial-1.log", b"changed\n")
        m.main(); data2 = json.load(open(m.OUT))
        h2 = {e["path"]: e for e in data2["logs"]}["logs/a4-serial-1.log"]["sha256"]
        assert h1 != h2, "hash did not change after modification"
    finally:
        shutil.rmtree(d)


def test_missing_evidence_fails():
    d = tempfile.mkdtemp()
    try:
        base_repo(d)
        os.remove(os.path.join(d, "logs/a4-probe-fb.log"))
        m = load_mod(d)
        rc = m.main()
        assert rc == 1, "expected failure on missing required evidence"
    finally:
        shutil.rmtree(d)


def test_empty_logs_ok():
    d = tempfile.mkdtemp()
    try:
        base_repo(d)
        touch(d, "logs/empty.log", b"")
        m = load_mod(d)
        assert m.main() == 0
    finally:
        shutil.rmtree(d)


if __name__ == "__main__":
    for name, fn in list(globals().items()):
        if name.startswith("test_"):
            fn(); print("PASS", name)
    print("ALL PASS")
