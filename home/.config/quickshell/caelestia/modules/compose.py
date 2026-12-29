#!/usr/bin/env python3
"""Composing tab helper.  compose.py list | save | delete <name> | play | note <midi> | export wav|mid <out>
A song is JSON: {"name","bpm","steps","wave","vol","notes":[[step,midi,length_in_steps],...]}; one step is a 16th note.
Songs are kept in ~/.config/caelestia/compositions.json. save/play/export read the song from stdin."""
import array, json, math, os, random, shutil, signal, struct, subprocess, sys, tempfile, wave

RATE = 22050
DATA = os.path.expanduser("~/.config/caelestia/compositions.json")
RUN = os.environ.get("XDG_RUNTIME_DIR") or tempfile.gettempdir()


def load():
    try:
        d = json.load(open(DATA))
        return d if isinstance(d.get("songs"), list) else {"songs": []}
    except Exception:
        return {"songs": []}


def store(d):
    os.makedirs(os.path.dirname(DATA), exist_ok=True)
    t = DATA + ".tmp"
    json.dump(d, open(t, "w"), indent=1)
    os.replace(t, DATA)


def osc(kind, ph):
    x = ph % 1.0
    if kind == "square":
        return 0.45 if x < 0.5 else -0.45
    if kind == "saw":
        return (2 * x - 1) * 0.5
    if kind == "triangle":
        return (4 * abs(x - 0.5) - 1) * 0.8
    if kind == "organ":
        return (math.sin(6.2832 * ph) + 0.5 * math.sin(12.5664 * ph) + 0.25 * math.sin(25.1327 * ph)) * 0.45
    if kind == "pluck":
        return (math.sin(6.2832 * ph) + 0.4 * math.sin(12.5664 * ph) + 0.2 * math.sin(18.8496 * ph)) * 0.55
    return math.sin(6.2832 * ph) * 0.8


def note_samples(kind, midi, secs, vol):
    f = 440.0 * 2 ** ((midi - 69) / 12)
    n = int(secs * RATE)
    rel = int(0.06 * RATE)
    att = int(0.008 * RATE)
    out = []
    ph = 0.0
    inc = f / RATE
    for i in range(n + rel):
        if kind == "pluck":
            env = math.exp(-i / (RATE * 0.35))
        elif i < att:
            env = i / max(1, att)
        elif i < n:
            env = 1.0
        else:
            env = max(0.0, 1.0 - (i - n) / rel)
        if i < n and kind != "pluck":
            env *= 1.0 if i < att else 0.85 + 0.15 * math.exp(-(i - att) / (RATE * 0.25))
        out.append(osc(kind, ph) * env * vol)
        ph += inc
    return out


def render(song):
    bpm = max(30, min(300, float(song.get("bpm", 120))))
    step = 60.0 / bpm / 4
    steps = int(song.get("steps", 16))
    kind = song.get("wave", "sine")
    vol = float(song.get("vol", 0.7)) * 0.5
    total = int((steps * step + 0.8) * RATE)
    buf = [0.0] * total
    for s, m, ln in song.get("notes", []):
        a = int(s * step * RATE)
        smp = note_samples(kind, int(m), max(1, ln) * step * 0.97, vol)
        for i, v in enumerate(smp):
            if a + i < total:
                buf[a + i] += v
    peak = max([abs(v) for v in buf] + [1e-9])
    g = 0.9 / peak if peak > 0.9 else 1.0
    pcm = array.array("h", (int(max(-1, min(1, v * g)) * 32767) for v in buf))
    return pcm, len(buf) / RATE


def write_wav(path, pcm):
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(pcm.tobytes())


def player(path):
    for c in (["pw-play"], ["paplay"], ["aplay", "-q"], ["ffplay", "-nodisp", "-autoexit", "-loglevel", "quiet"]):
        if shutil.which(c[0]):
            return subprocess.Popen(c + [path])
    return None


def vlq(n):
    b = [n & 0x7F]
    n >>= 7
    while n:
        b.append((n & 0x7F) | 0x80)
        n >>= 7
    return bytes(reversed(b))


def write_mid(path, song):
    ppq, tick = 480, 120
    ev = []
    for s, m, ln in song.get("notes", []):
        ev.append((int(s) * tick, 1, int(m)))
        ev.append(((int(s) + max(1, int(ln))) * tick, 0, int(m)))
    ev.sort()
    tempo = int(60000000 / max(30, min(300, float(song.get("bpm", 120)))))
    trk = b"\x00\xff\x51\x03" + tempo.to_bytes(3, "big")
    last = 0
    for t, on, m in ev:
        trk += vlq(t - last) + bytes([0x90 if on else 0x80, m & 0x7F, 90 if on else 0])
        last = t
    trk += b"\x00\xff\x2f\x00"
    open(path, "wb").write(b"MThd" + struct.pack(">IHHH", 6, 0, 1, ppq) + b"MTrk" + struct.pack(">I", len(trk)) + trk)


def read_song():
    try:
        return json.loads(sys.stdin.read())
    except Exception:
        print(json.dumps({"error": "no song"}))
        sys.exit(1)


def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else "list"
    if cmd == "list":
        print(json.dumps(load()))
    elif cmd == "save":
        s = read_song()
        d = load()
        d["songs"] = [x for x in d["songs"] if x.get("name") != s.get("name")] + [s]
        store(d)
        print(json.dumps({"ok": True, "n": len(d["songs"])}))
    elif cmd == "delete":
        d = load()
        d["songs"] = [x for x in d["songs"] if x.get("name") != sys.argv[2]]
        store(d)
        print(json.dumps({"ok": True}))
    elif cmd in ("play", "note"):
        if cmd == "play":
            song = read_song()
        else:
            song = {"bpm": 120, "steps": 4, "wave": sys.argv[3] if len(sys.argv) > 3 else "sine", "vol": 0.7, "notes": [[0, int(sys.argv[2]), 3]]}
        pcm, _ = render(song)
        f = os.path.join(RUN, "caelestia-compose-%d.wav" % os.getpid())
        write_wav(f, pcm)
        p = player(f)
        if not p:
            print("ERR no audio player (needs pw-play, paplay, aplay or ffplay)", flush=True)
            os.remove(f)
            return
        signal.signal(signal.SIGTERM, lambda *a: (p.kill(), os.path.exists(f) and os.remove(f), sys.exit(0)))
        print("STARTED", flush=True)
        p.wait()
        try:
            os.remove(f)
        except OSError:
            pass
        print("DONE", flush=True)
    elif cmd == "export":
        s = read_song()
        kind, out = sys.argv[2], os.path.expanduser(sys.argv[3])
        os.makedirs(os.path.dirname(out) or ".", exist_ok=True)
        if kind == "mid":
            write_mid(out, s)
        else:
            write_wav(out, render(s)[0])
        print(json.dumps({"ok": True, "path": out}))


main()
