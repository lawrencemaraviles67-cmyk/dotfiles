#!/usr/bin/env python3
"""Sounds for the shell: keyboard and mouse clicks, notifications, buttons, startup and shutdown.

  sfx.py gen                 make the built-in sounds (synthesised, nothing is downloaded)
  sfx.py play <file> [vol]   play one file (wav, ogg, flac or mp3)
  sfx.py daemon <json>       the background engine the shell runs. A line "ui" on stdin plays the button sound.

Keyboard and mouse sounds read /dev/input directly, which needs your user to be in the "input" group.
"""
import ctypes, hashlib, json, math, os, random, select, shutil, signal, struct, subprocess, sys, threading, time, wave

CACHE = os.path.join(os.environ.get("XDG_CACHE_HOME", os.path.expanduser("~/.cache")), "caelestia", "sfx")
RATE = 44100
PROFILES = ["reaper", "creamy", "deepfried", "membrane"]
LIBC = ctypes.CDLL("libc.so.6", use_errno=True)


# ------------------------------------------------------------------ synthesis
def write_wav(path, samples):
    peak = max(1e-9, max(abs(s) for s in samples))
    g = min(1.0, 0.95 / peak) if peak > 0.95 else 1.0
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, math.tanh(s * g * 1.1))) * 32000)) for s in samples))


def noise(n, rng, lp, hp=0.0):
    out, y, x1, hy = [], 0.0, 0.0, 0.0
    for _ in range(n):
        x = rng.uniform(-1, 1)
        y += lp * (x - y)                    # low pass
        if hp:
            hy = hp * (hy + y - x1)          # high pass on the result
            x1 = y
            out.append(hy)
        else:
            out.append(y)
    return out


def thock(rng, freq, decay, amp=1.0, n_amt=0.4, n_lp=0.3, n_decay=0.007, ping=0.0, ping_hz=3200, ping_decay=0.02, length=0.16, drop=0.3, hp=0.0):
    """one key: a body that drops in pitch, a burst of noise for the click and an optional ring"""
    n = int(RATE * length)
    freq *= rng.uniform(0.94, 1.06)
    amp *= rng.uniform(0.9, 1.08)
    nz = noise(n, rng, n_lp, hp)
    out = []
    ph = 0.0
    for i in range(n):
        t = i / RATE
        f = freq * (1 + drop * math.exp(-t / 0.008))
        ph += 2 * math.pi * f / RATE
        body = (math.sin(ph) + 0.35 * math.sin(ph * 1.97 + 0.6)) * math.exp(-t / decay)
        click = nz[i] * math.exp(-t / n_decay) * n_amt * 2.2
        ring = ping * math.sin(2 * math.pi * ping_hz * t) * math.exp(-t / ping_decay) if ping else 0.0
        out.append((body * 0.8 + click + ring) * amp)
    # no click at the very start
    for i in range(min(40, n)):
        out[i] *= i / 40
    return out


KEY = {
    "creamy": dict(freq=235, decay=0.058, n_amt=0.30, n_lp=0.22, n_decay=0.006, length=0.17),
    "deepfried": dict(freq=160, decay=0.080, n_amt=0.45, n_lp=0.30, n_decay=0.010, ping=0.10, ping_hz=1700, ping_decay=0.012, length=0.21, drop=0.4),
    "reaper": dict(freq=330, decay=0.044, n_amt=0.40, n_lp=0.55, n_decay=0.005, ping=0.13, ping_hz=3400, ping_decay=0.018, length=0.13, hp=0.9),
    "membrane": dict(freq=118, decay=0.040, amp=0.75, n_amt=0.55, n_lp=0.10, n_decay=0.013, length=0.12, drop=0.2),
}
MOUSE = {
    "creamy": dict(freq=700, decay=0.016, n_amt=0.45, n_lp=0.45, n_decay=0.004, length=0.07),
    "deepfried": dict(freq=520, decay=0.022, n_amt=0.55, n_lp=0.4, n_decay=0.006, length=0.09),
    "reaper": dict(freq=1100, decay=0.012, n_amt=0.6, n_lp=0.7, n_decay=0.003, ping=0.15, ping_hz=4200, ping_decay=0.01, length=0.06, hp=0.9),
    "membrane": dict(freq=400, decay=0.018, amp=0.7, n_amt=0.5, n_lp=0.15, n_decay=0.008, length=0.07),
}


def tone(freqs, start, dur, amp, rate_total, out, harm=0.3):
    for f in freqs:
        n = int(RATE * dur)
        s0 = int(RATE * start)
        for i in range(n):
            t = i / RATE
            e = math.exp(-t * 5.5 / dur) * min(1, t / 0.004)
            v = (math.sin(2 * math.pi * f * t) + harm * math.sin(4 * math.pi * f * t)) * e * amp
            if s0 + i < len(out):
                out[s0 + i] += v


def chime(notes, step, dur, total, amp=0.25):
    out = [0.0] * int(RATE * total)
    for k, f in enumerate(notes):
        tone([f], k * step, dur, amp, total, out)
    return out


def gen(force=False):
    os.makedirs(CACHE, exist_ok=True)
    if not force and os.path.exists(os.path.join(CACHE, "done-v1")):
        return
    rng = random.Random(7)
    for p in PROFILES:
        for i in range(4):
            write_wav(os.path.join(CACHE, f"key-{p}-down-{i}.wav"), thock(rng, **KEY[p]))
        for i in range(2):
            up = dict(KEY[p])
            up["freq"] = up["freq"] * 1.45
            up["amp"] = up.get("amp", 1.0) * 0.38
            up["decay"] = up["decay"] * 0.55
            up["length"] = up["length"] * 0.6
            up["n_amt"] = up["n_amt"] * 0.7
            write_wav(os.path.join(CACHE, f"key-{p}-up-{i}.wav"), thock(rng, **up))
        # the long keys (space, enter, backspace, shift): deeper
        big = dict(KEY[p])
        big["freq"] = big["freq"] * 0.78
        big["decay"] = big["decay"] * 1.25
        big["length"] = big["length"] * 1.2
        write_wav(os.path.join(CACHE, f"key-{p}-bigdown.wav"), thock(rng, **big))
        bu = dict(big)
        bu["freq"] = bu["freq"] * 1.4
        bu["amp"] = bu.get("amp", 1.0) * 0.4
        bu["length"] = bu["length"] * 0.5
        write_wav(os.path.join(CACHE, f"key-{p}-bigup.wav"), thock(rng, **bu))
        write_wav(os.path.join(CACHE, f"mouse-{p}-down.wav"), thock(rng, **MOUSE[p]))
        mu = dict(MOUSE[p])
        mu["freq"] = mu["freq"] * 1.3
        mu["amp"] = mu.get("amp", 1.0) * 0.45
        mu["length"] = mu["length"] * 0.7
        write_wav(os.path.join(CACHE, f"mouse-{p}-up.wav"), thock(rng, **mu))
    # button sounds in the shell: a softer, shorter version of three styles
    ui = {
        "creamy": dict(KEY["creamy"], amp=0.55, length=0.11, decay=0.04),
        "mechanical": dict(KEY["reaper"], amp=0.6, length=0.09, decay=0.03, ping=0.2, ping_hz=2600, n_amt=0.55),
        "membrane": dict(KEY["membrane"], amp=0.55, length=0.09),
    }
    for k, v in ui.items():
        write_wav(os.path.join(CACHE, f"ui-{k}.wav"), thock(rng, **v))
    # a notification, the startup and the shutdown
    write_wav(os.path.join(CACHE, "notify.wav"), chime([880, 1318.5], 0.11, 0.55, 0.75, 0.3))
    write_wav(os.path.join(CACHE, "startup.wav"), chime([523.25, 659.25, 783.99, 1046.5], 0.16, 1.0, 1.9, 0.22))
    write_wav(os.path.join(CACHE, "shutdown.wav"), chime([1046.5, 783.99, 659.25, 523.25], 0.16, 1.0, 1.9, 0.22))
    open(os.path.join(CACHE, "done-v1"), "w").write("1")


# ------------------------------------------------------------------ playback
def have(x):
    return shutil.which(x) is not None


def player_cmd(path, vol):
    ext = os.path.splitext(path)[1].lower()
    v = max(0.0, min(1.0, vol))
    if ext == ".mp3":
        if have("mpg123"):
            return ["mpg123", "-q", "-f", str(int(32768 * v)), path]
        if have("ffplay"):
            return ["ffplay", "-nodisp", "-autoexit", "-loglevel", "quiet", "-volume", str(int(100 * v)), path]
        if have("mpv"):
            return ["mpv", "--no-video", "--really-quiet", "--volume=%d" % int(100 * v), path]
    if have("pw-play"):
        return ["pw-play", "--volume", "%.2f" % v, path]
    if have("paplay"):
        return ["paplay", "--volume=%d" % int(65536 * v), path]
    if have("ffplay"):
        return ["ffplay", "-nodisp", "-autoexit", "-loglevel", "quiet", "-volume", str(int(100 * v)), path]
    if have("mpv"):
        return ["mpv", "--no-video", "--really-quiet", "--volume=%d" % int(100 * v), path]
    if have("aplay") and ext == ".wav":
        return ["aplay", "-q", path]
    return None


def play(path, vol=1.0, wait=False):
    if not path or not os.path.isfile(path):
        return
    cmd = player_cmd(path, vol)
    if not cmd:
        return
    try:
        p = subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, stdin=subprocess.DEVNULL)
        if wait:
            p.wait(timeout=8)
        else:
            threading.Thread(target=p.wait, daemon=True).start()   # no zombies
    except Exception:
        pass


# ------------------------------------------------------------------ Mechvibes packs
# Mechvibes numbers keys with its own codes: the main block is the same as Linux's, the grey keys differ.
MV_EXTRA = {103: 57416, 108: 57424, 105: 57419, 106: 57421, 102: 57415, 107: 57423, 104: 57417, 109: 57425, 110: 57426, 111: 57427,
            125: 57435, 126: 57436, 97: 3613, 100: 3640, 96: 3612, 98: 3637, 99: 3639, 119: 3653}


def to_wav(src, dst):
    if src.lower().endswith(".wav"):
        shutil.copyfile(src, dst)
        return True
    for cmd in (["ffmpeg", "-loglevel", "error", "-y", "-i", src, "-f", "wav", dst], ["sox", src, dst]):
        if have(cmd[0]):
            if subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode == 0 and os.path.getsize(dst) > 100:
                return True
    return False


def load_mechvibes(folder):
    """{key code: wav file}. Handles both pack kinds: one file cut into pieces ('single') and one file per key ('multi')."""
    folder = os.path.expanduser(folder)
    cfgp = os.path.join(folder, "config.json")
    try:
        cfg = json.load(open(cfgp, encoding="utf-8"))
    except Exception:
        return {}
    key = hashlib.sha1((folder + str(os.path.getmtime(cfgp))).encode()).hexdigest()[:12]
    out_dir = os.path.join(CACHE, "mv-" + key)
    done = os.path.join(out_dir, "done")
    defs = cfg.get("defines", {})
    out = {}
    if cfg.get("key_define_type") == "multi":
        for code, fn in defs.items():
            if isinstance(fn, str):
                out[int(code)] = os.path.join(folder, fn)
        return out
    if os.path.exists(done):
        return {int(f[:-4]): os.path.join(out_dir, f) for f in os.listdir(out_dir) if f.endswith(".wav") and f[:-4].isdigit()}
    os.makedirs(out_dir, exist_ok=True)
    full = os.path.join(out_dir, "sprite.wav")
    if not to_wav(os.path.join(folder, cfg.get("sound", "")), full):
        subprocess.run(["notify-send", "-a", "Caelestia", "Mechvibes pack", "Could not read the pack's sound. Install ffmpeg (sudo pacman -S ffmpeg) or sox."])
        return {}
    with wave.open(full, "rb") as w:
        ch, sw, fr, n = w.getnchannels(), w.getsampwidth(), w.getframerate(), w.getnframes()
        raw = w.readframes(n)
    fsz = ch * sw
    for code, d in defs.items():
        try:
            a = int(fr * d[0] / 1000) * fsz
            b = a + int(fr * d[1] / 1000) * fsz
            seg = raw[a:b]
            if not seg:
                continue
            p = os.path.join(out_dir, "%d.wav" % int(code))
            with wave.open(p, "wb") as o:
                o.setnchannels(ch)
                o.setsampwidth(sw)
                o.setframerate(fr)
                o.writeframes(seg)
            out[int(code)] = p
        except Exception:
            continue
    os.remove(full)
    open(done, "w").write("1")
    return out


def find_mechsim_pack(name):
    """MechSim keeps its packs in a directory that `mechsim help` names. Returns one short click sound from the pack, or None."""
    import re
    roots = ["/usr/share/mechsim", "/usr/local/share/mechsim", "/opt/mechsim", os.path.expanduser("~/.local/share/mechsim"), os.path.expanduser("~/.config/mechsim")]
    try:
        out = subprocess.run(["mechsim", "help"], capture_output=True, text=True, timeout=4)
        for m in re.findall(r"(~?/[\w./+-]+)", out.stdout + out.stderr):
            roots.insert(0, os.path.expanduser(m.rstrip(".,:;)")))
    except Exception:
        pass
    seen = set()
    for r in roots:
        if r in seen or not os.path.isdir(r):
            continue
        seen.add(r)
        for dp, dns, fns in os.walk(r):
            if dp[len(r):].count(os.sep) > 4:
                dns[:] = []
                continue
            if os.path.basename(dp) == name:
                if "config.json" in fns:
                    pk = load_mechvibes(dp)
                    if pk:
                        return pk.get(28) or pk.get(57) or random.choice(list(pk.values()))
                audio = [os.path.join(dp, f) for f in fns if f.lower().endswith((".wav", ".ogg", ".flac", ".mp3"))]
                if audio:
                    return min(audio, key=os.path.getsize)
            for f in fns:
                if f.rsplit(".", 1)[0] == name and f.lower().endswith((".wav", ".ogg", ".flac", ".mp3")):
                    return os.path.join(dp, f)
    return None


# ------------------------------------------------------------------ the engine
def custom_files(folder):
    """files in a folder named down*, up*, bigdown*, bigup*, mdown*, mup*"""
    pool = {}
    try:
        for n in sorted(os.listdir(os.path.expanduser(folder))):
            low = n.lower()
            if not low.endswith((".wav", ".ogg", ".flac", ".mp3")):
                continue
            for key in ("bigdown", "bigup", "mdown", "mup", "down", "up"):
                if low.startswith(key):
                    pool.setdefault(key, []).append(os.path.join(os.path.expanduser(folder), n))
                    break
    except OSError:
        pass
    return pool


def parent_dies_with_me():
    try:
        LIBC.prctl(1, signal.SIGTERM)   # PR_SET_PDEATHSIG
    except Exception:
        pass


def spawn_monitor(args):
    return subprocess.Popen(args, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, bufsize=1, preexec_fn=parent_dies_with_me)


def input_devices():
    """(path, kind) for every keyboard and mouse, from /proc/bus/input/devices"""
    out = []
    try:
        blocks = open("/proc/bus/input/devices").read().split("\n\n")
    except OSError:
        return out
    for b in blocks:
        ev = ""
        hand = ""
        for l in b.splitlines():
            if l.startswith("B: EV="):
                ev = l[6:].strip()
            elif l.startswith("H: Handlers="):
                hand = l[12:]
        ev_ = hand.split()
        node = next((h for h in ev_ if h.startswith("event")), None)
        if not node or not ev:
            continue
        try:
            bits = int(ev, 16)
        except ValueError:
            continue
        if "kbd" in ev_ and bits & (1 << 20):         # has key repeat: a real keyboard
            out.append(("/dev/input/" + node, "key"))
        elif "mouse" in ev_:
            out.append(("/dev/input/" + node, "mouse"))
    return out


class Engine:
    def __init__(self, cfg):
        self.c = cfg
        self.last = 0.0
        self.pool = custom_files(cfg["customDir"]) if cfg.get("profile") == "custom" else {}
        self.mv = load_mechvibes(cfg.get("mvDir", "~/.mechvibes/custom")) if cfg.get("profile") == "mechvibes" else {}
        self.held = set()

    def sound(self, kind, big=False, code=None):
        """the file for key/mouse down/up under the chosen profile"""
        p = self.c.get("profile", "creamy")
        if p == "mechvibes":
            if kind.endswith("up") or not self.mv:
                return None
            if kind == "mouse-down":
                return self.mv.get(28) or random.choice(list(self.mv.values()))
            return self.mv.get(MV_EXTRA.get(code, code)) or random.choice(list(self.mv.values()))
        if p == "custom":
            order = {"key-down": (["bigdown"] if big else []) + ["down"], "key-up": (["bigup"] if big else []) + ["up"], "mouse-down": ["mdown", "down"], "mouse-up": ["mup", "up"]}[kind]
            for k in order:
                if self.pool.get(k):
                    return random.choice(self.pool[k])
            p = "creamy"
        if kind == "key-down":
            return os.path.join(CACHE, f"key-{p}-bigdown.wav" if big else f"key-{p}-down-{random.randrange(4)}.wav")
        if kind == "key-up":
            return os.path.join(CACHE, f"key-{p}-bigup.wav" if big else f"key-{p}-up-{random.randrange(2)}.wav")
        return os.path.join(CACHE, f"mouse-{p}-{kind.split('-')[1]}.wav")

    def click(self, kind, big=False, code=None):
        now = time.monotonic()
        if now - self.last < 0.008:
            return
        self.last = now
        play(self.sound(kind, big, code), self.c.get("keyVol", 0.6))

    def input_loop(self):
        devs = {}
        noperm = False
        for path, kind in input_devices():
            if kind == "key" and not self.c.get("keys"):
                continue
            if kind == "mouse" and not self.c.get("mouse"):
                continue
            try:
                devs[os.open(path, os.O_RDONLY | os.O_NONBLOCK)] = kind
            except PermissionError:
                noperm = True
            except OSError:
                pass
        if not devs:
            if noperm:
                subprocess.run(["notify-send", "-a", "Caelestia", "Keyboard sounds need access to your keyboard", "Run:  sudo usermod -aG input $USER  then log out and back in."])
            return
        BIG = {57, 28, 14, 42, 54, 15, 58}
        size = struct.calcsize("llHHi")
        while True:
            r, _, _ = select.select(list(devs), [], [], 5)
            for fd in r:
                try:
                    data = os.read(fd, size * 32)
                except BlockingIOError:
                    continue
                except OSError:
                    devs.pop(fd, None)
                    continue
                for i in range(0, len(data) - size + 1, size):
                    _, _, t, code, val = struct.unpack("llHHi", data[i:i + size])
                    if t != 1 or val == 2:
                        continue
                    if devs[fd] == "key" and code < 256:
                        if val == 1:
                            self.click("key-down", code in BIG, code)
                        elif self.c.get("release", True):
                            self.click("key-up", code in BIG)
                    elif devs[fd] == "mouse" and 272 <= code <= 274:
                        self.click("mouse-down" if val == 1 else "mouse-up")

    def notif_loop(self):
        p = spawn_monitor(["dbus-monitor", "interface='org.freedesktop.Notifications',member='Notify'"])
        last = 0.0
        for line in p.stdout:
            if "member=Notify" in line and line.startswith("method call"):
                if time.monotonic() - last > 0.3:
                    last = time.monotonic()
                    f = self.c.get("notifFile") if self.c.get("notifCustom") else ""
                    play(f if f and os.path.isfile(os.path.expanduser(f)) else os.path.join(CACHE, "notify.wav"), self.c.get("notifVol", 0.8))

    def shutdown_loop(self):
        inh = None
        try:
            inh = subprocess.Popen(["systemd-inhibit", "--what=shutdown", "--who=Caelestia", "--why=Shutdown sound", "--mode=delay", "sleep", "100000"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, preexec_fn=parent_dies_with_me)
        except Exception:
            pass
        p = spawn_monitor(["dbus-monitor", "--system", "type='signal',interface='org.freedesktop.login1.Manager',member='PrepareForShutdown'"])
        seen = False
        for line in p.stdout:
            if "member=PrepareForShutdown" in line:
                seen = True
            elif seen and "boolean" in line:
                seen = False
                if "true" in line:
                    f = self.c.get("stopFile") if self.c.get("stopCustom") else ""
                    play(os.path.expanduser(f) if f and os.path.isfile(os.path.expanduser(f)) else os.path.join(CACHE, "shutdown.wav"), self.c.get("sysVol", 0.8), wait=True)
                    if inh:
                        inh.terminate()

    def stdin_loop(self):
        style = self.c.get("uiStyle", "creamy")
        mine = os.path.expanduser(self.c.get("uiFile", "") or "")
        ui = mine if style == "custom" and os.path.isfile(mine) else os.path.join(CACHE, "ui-%s.wav" % (style if style not in ("custom", "mechsim") else "creamy"))
        if style == "mechsim":
            found = find_mechsim_pack(self.c.get("msPack", "leobog-reaper"))
            if found:
                ui = found
            else:
                subprocess.run(["notify-send", "-a", "Caelestia", "Button sounds", "Could not find the MechSim pack %s. Using Creamy instead. Send the output of: mechsim help" % self.c.get("msPack", "")])
        for line in sys.stdin:
            if line.strip() == "ui" and self.c.get("ui"):
                play(ui, self.c.get("uiVol", 0.6))

    def startup(self):
        gate = os.path.join(CACHE, "startup-played")
        sig = os.environ.get("HYPRLAND_INSTANCE_SIGNATURE") or str(int(time.time() // 3600))
        try:
            if open(gate).read() == sig:
                return
        except OSError:
            pass
        open(gate, "w").write(sig)
        f = self.c.get("startFile") if self.c.get("startCustom") else ""
        play(os.path.expanduser(f) if f and os.path.isfile(os.path.expanduser(f)) else os.path.join(CACHE, "startup.wav"), self.c.get("sysVol", 0.8))

    def run(self):
        c = self.c
        for fn, on in ((self.input_loop, c.get("keys") or c.get("mouse")), (self.notif_loop, c.get("notif")), (self.shutdown_loop, c.get("stop")), (self.stdin_loop, True)):
            if on:
                threading.Thread(target=fn, daemon=True).start()
        if c.get("start"):
            self.startup()
        signal.signal(signal.SIGTERM, lambda *_: os._exit(0))
        while True:
            time.sleep(3600)


def main():
    a = sys.argv[1:]
    if not a:
        print(__doc__)
    elif a[0] == "gen":
        gen(force="--force" in a)
    elif a[0] == "play" and len(a) > 1:
        play(os.path.expanduser(a[1]), float(a[2]) if len(a) > 2 else 1.0, wait=True)
    elif a[0] == "daemon":
        gen()
        Engine(json.loads(a[1]) if len(a) > 1 else {}).run()


main()
