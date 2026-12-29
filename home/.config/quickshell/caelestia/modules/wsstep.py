#!/usr/bin/env python3
"""Workspace keybinds with realistic stepping, without needing the shell.  wsstep.py N

Hyprland runs this straight from your keybind, so it works even when Quickshell is slow or frozen.
It reads the same settings as the shell (~/.config/caelestia/desktop-extras.json): wsStep, wsStepKeys, wsStepMs, wsStepOccupied.
Pressing another workspace key while it is stepping takes over from where it is."""
import json, os, signal, subprocess, sys, time

HOME = os.path.expanduser("~")
CFG = os.path.join(os.environ.get("XDG_CONFIG_HOME", HOME + "/.config"), "caelestia", "desktop-extras.json")
RUN = os.environ.get("XDG_RUNTIME_DIR", "/tmp")
PID = os.path.join(RUN, "caelestia-wsstep.pid")
LUA = os.path.exists(os.path.join(HOME, ".config", "hypr", "hyprland.lua"))


def hc(*a):
    try:
        return subprocess.run(["hyprctl", *a], capture_output=True, text=True, timeout=2).stdout
    except Exception:
        return ""


def send(n):
    """focus workspace n, in the form this Hyprland understands (Lua config first, then the old dispatcher)"""
    forms = ['hl.dsp.focus({ workspace = "%d" })' % n, "workspace %d" % n] if LUA else ["workspace %d" % n, 'hl.dsp.focus({ workspace = "%d" })' % n]
    for f in forms:
        if hc("dispatch", f).strip() == "ok":
            return


def main():
    if len(sys.argv) < 2 or not sys.argv[1].lstrip("-").isdigit():
        return
    n = int(sys.argv[1])
    try:
        s = json.load(open(CFG))
    except Exception:
        s = {}
    # a stepping run that is still going is stopped first
    try:
        old = int(open(PID).read())
        if old != os.getpid():
            os.kill(old, signal.SIGTERM)
    except Exception:
        pass
    if not (s.get("wsStep") and s.get("wsStepKeys", True)) or s.get("ultraPerf"):
        send(n)
        return
    try:
        cur = int(json.loads(hc("activeworkspace", "-j")).get("id", n))
    except Exception:
        cur = n
    if n < 1 or abs(n - cur) <= 1:
        send(n)
        return
    open(PID, "w").write(str(os.getpid()))
    busy = set()
    if s.get("wsStepOccupied"):
        try:
            busy = {w["id"] for w in json.loads(hc("workspaces", "-j")) if w.get("windows", 0) > 0}
        except Exception:
            busy = set()
    gap = max(20, float(s.get("wsStepMs", 120))) / 1000
    d = 1 if n > cur else -1
    k = cur
    while k != n:
        k += d
        while s.get("wsStepOccupied") and k != n and k not in busy:
            k += d
        send(k)
        if k != n:
            time.sleep(gap)
    try:
        if int(open(PID).read()) == os.getpid():
            os.remove(PID)
    except Exception:
        pass


signal.signal(signal.SIGTERM, lambda *a: sys.exit(0))
main()
