#!/usr/bin/env python3
"""Privacy mode for Caelestia.  on: hide screen + mute capture, prints a status line.
watch: keep muting anything new that starts recording.  off: undo both."""
import json, os, re, subprocess, sys, time

STATE = os.path.expanduser("~/.local/state/caelestia-privacy.json")
SKIP = re.compile(r"cava|quickshell|caelestia|\bqs\b", re.I)


def run(*cmd):
    try:
        r = subprocess.run(cmd, capture_output=True, timeout=5)
        return r.returncode, r.stdout, r.stderr
    except (OSError, subprocess.TimeoutExpired) as e:
        return 127, b"", str(e).encode()


def rules(on):
    b = "true" if on else "false"
    lua = (
        'hl.window_rule({ name = "caelestia-privacy-windows", match = { class = ".*" }, no_screen_share = true, enabled = %s }) '
        'hl.layer_rule({ name = "caelestia-privacy-layers", match = { namespace = ".*" }, no_screen_share = true, enabled = %s })' % (b, b)
    )
    code, out, err = run("hyprctl", "eval", lua)
    msg = (out + err).decode(errors="replace").strip()
    if code != 0 or re.search(r"error|unknown|invalid|fail", msg, re.I):
        return msg or "hyprctl failed"
    return ""


def is_black():
    """True/False from a real capture, None if we couldn't capture."""
    code, out, _ = run("grim", "-t", "ppm", "-s", "0.1", "-")
    m = re.match(rb"P6\s+(\d+)\s+(\d+)\s+255\s", out) if code == 0 else None
    if not m:
        return None
    px = out[m.end():]
    n = len(px) // 3
    lit = sum(1 for i in range(0, n * 3, 3) if px[i] > 24 or px[i + 1] > 24 or px[i + 2] > 24)
    return n > 0 and lit / n < 0.03


def load():
    try:
        with open(STATE) as f:
            return json.load(f)
    except (OSError, ValueError):
        return {"sources": [], "streams": []}


def save(s):
    os.makedirs(os.path.dirname(STATE), exist_ok=True)
    with open(STATE + ".tmp", "w") as f:
        json.dump(s, f)
    os.replace(STATE + ".tmp", STATE)


def listing(kind):
    code, out, _ = run("pactl", "-f", "json", "list", kind)
    if code != 0:
        return None
    try:
        return json.loads(out)
    except ValueError:
        return None


def mute():
    s = load()
    sources, streams = listing("sources"), listing("source-outputs")
    if sources is None or streams is None:
        return False
    ok = True
    for x in sources:
        name = x.get("name", "")
        if name.endswith(".monitor") or x.get("mute"):
            continue
        if run("pactl", "set-source-mute", name, "1")[0] == 0:
            if name not in s["sources"]:
                s["sources"].append(name)
        else:
            ok = False
    for x in streams:
        p = x.get("properties", {})
        who = " ".join(str(p.get(k, "")) for k in ("application.name", "application.process.binary", "node.name", "media.name"))
        if x.get("mute") or SKIP.search(who):
            continue
        i = x.get("index")
        if run("pactl", "set-source-output-mute", str(i), "1")[0] == 0:
            if i not in s["streams"]:
                s["streams"].append(i)
        else:
            ok = False
    save(s)
    return ok


def unmute():
    s = load()
    for name in s["sources"]:
        run("pactl", "set-source-mute", name, "0")
    for i in s["streams"]:
        run("pactl", "set-source-output-mute", str(i), "0")
    save({"sources": [], "streams": []})


mode = sys.argv[1]
if mode == "on":
    err = rules(True)
    muted = mute()
    audio = "Recording audio is muted." if muted else "COULD NOT mute recording audio (is pactl installed?)."
    if err:
        print("NOT HIDDEN: Hyprland refused the rule (%s). %s" % (err[:160], audio))
    else:
        time.sleep(0.8)
        b = is_black()
        if b:
            print("On. Checked: a screen capture comes out black. " + audio)
        elif b is None:
            print("On, but I couldn't take a test capture to confirm it's black. " + audio)
        else:
            print("NOT HIDDEN: a test capture still shows your screen. " + audio)
elif mode == "watch":
    while True:
        mute()
        time.sleep(0.5)
elif mode == "off":
    err = rules(False)
    unmute()
    print("Off" if not err else "Audio unmuted, but Hyprland didn't remove the rule (%s). Run: hyprctl reload" % err[:160])
