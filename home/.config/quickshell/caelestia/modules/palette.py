#!/usr/bin/env python3
"""Keeps the colour palette in step with what the wallpaper looks like right now.

  palette.py daemon <json>   every few seconds: take a frame, work out a palette, apply it
  palette.py once  <json>    one round, for testing
  palette.py debug <json>    grab one frame to caelestia-palette-debug.png and say where it came from

Where the frame comes from: the running mpv / mpvpaper (if it has an IPC socket), else the wallpaper file
(a video gets a frame cut out of it with ffmpeg), else a screenshot of the screen (source "screen").
The palette is made with the same library Caelestia uses (materialyoucolor) in the scheme's own variant and mode,
and written to Caelestia's scheme.json, which the shell watches, so its colours change live.
"""
import json, os, random, re, shutil, socket, subprocess, sys, tempfile, time, warnings
warnings.filterwarnings("ignore")

STATE = os.path.join(os.environ.get("XDG_STATE_HOME", os.path.expanduser("~/.local/state")), "caelestia")
SCHEME = os.path.join(STATE, "scheme.json")
WALLPATH = os.path.join(STATE, "wallpaper", "path.txt")
RUN = os.environ.get("XDG_RUNTIME_DIR", tempfile.gettempdir())
FRAME = os.path.join(RUN, "caelestia-palette-frame.png")
VIDEO = (".mp4", ".mkv", ".webm", ".mov", ".avi", ".m4v", ".gif")


def have(x):
    return shutil.which(x) is not None


def mpv_sockets():
    out = []
    try:
        for pid in os.listdir("/proc"):
            if not pid.isdigit():
                continue
            try:
                cmd = open("/proc/%s/cmdline" % pid, "rb").read().replace(b"\0", b" ").decode("utf-8", "ignore")
            except OSError:
                continue
            if "mpv" not in cmd:
                continue
            for m in re.findall(r"input-ipc-server[= ]([^\s\"']+)", cmd):
                if os.path.exists(m) and m not in out:
                    out.append(m)
    except OSError:
        pass
    return out


def ipc_cmd(s, cmd):
    s.sendall((json.dumps({"command": cmd}) + "\n").encode())
    end = time.time() + 3
    buf = b""
    while time.time() < end:
        try:
            buf += s.recv(4096)
        except socket.timeout:
            break
        if b'"error"' in buf:
            break
    return buf


def ipc_shot(path, out):
    tmp = out + ".tmp.png"
    try:
        os.remove(tmp)
    except OSError:
        pass
    try:
        s = socket.socket(socket.AF_UNIX)
        s.settimeout(3)
        s.connect(path)
        ipc_cmd(s, ["set_property", "screenshot-format", "png"])
        ipc_cmd(s, ["screenshot-to-file", tmp, "video"])
        s.close()
        if os.path.exists(tmp) and os.path.getsize(tmp) > 0:
            os.replace(tmp, out)
            return True
    except Exception:
        pass
    return False


def current_wall():
    try:
        p = open(WALLPATH).read().strip()
        return p if os.path.isfile(p) else None
    except OSError:
        return None


SRC = ["?"]


def grab(source):
    if source != "screen":
        for sock in mpv_sockets():
            if ipc_shot(sock, FRAME):
                SRC[0] = "mpv socket " + sock
                return FRAME
        w = current_wall()
        if w and w.lower().endswith(VIDEO) and have("ffmpeg"):
            t = random.uniform(0, 20)
            tmp = FRAME + ".tmp.png"
            subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-ss", "%.1f" % t, "-i", w, "-frames:v", "1", tmp])
            if os.path.exists(tmp):
                os.replace(tmp, FRAME)
                SRC[0] = "ffmpeg cut from " + w
                return FRAME
        if w and not w.lower().endswith(VIDEO):
            SRC[0] = "wallpaper file " + w
            return w
    if have("grim"):
        tmp = FRAME + ".tmp.png"
        subprocess.run(["grim", "-s", "0.25", tmp])
        if os.path.exists(tmp):
            os.replace(tmp, FRAME)
            SRC[0] = "grim screenshot"
            return FRAME
    return None


def pixels(img):
    try:
        from PIL import Image
        im = Image.open(img).convert("RGB").resize((96, 96))
        return [0xFF000000 | (r << 16) | (g << 8) | b for r, g, b in im.getdata()]
    except Exception:
        pass
    if have("ffmpeg"):
        raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", img, "-vf", "scale=96:96", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], capture_output=True).stdout
        if len(raw) >= 96 * 96 * 3:
            return [0xFF000000 | (raw[i] << 16) | (raw[i + 1] << 8) | raw[i + 2] for i in range(0, 96 * 96 * 3, 3)]
    return []


def schemes():
    from materialyoucolor.scheme import scheme_tonal_spot as ts
    out = {"tonalspot": ts.SchemeTonalSpot}
    for name, mod, cls in (("vibrant", "scheme_vibrant", "SchemeVibrant"), ("expressive", "scheme_expressive", "SchemeExpressive"), ("content", "scheme_content", "SchemeContent"),
                           ("fidelity", "scheme_fidelity", "SchemeFidelity"), ("neutral", "scheme_neutral", "SchemeNeutral"), ("monochrome", "scheme_monochrome", "SchemeMonochrome"),
                           ("rainbow", "scheme_rainbow", "SchemeRainbow"), ("fruitsalad", "scheme_fruit_salad", "SchemeFruitSalad")):
        try:
            m = __import__("materialyoucolor.scheme." + mod, fromlist=[cls])
            out[name] = getattr(m, cls)
        except Exception:
            pass
    return out


def make_palette(img, cur):
    from materialyoucolor.hct import Hct
    from materialyoucolor.dynamiccolor.material_dynamic_colors import MaterialDynamicColors as M
    from materialyoucolor.quantize import QuantizeCelebi
    from materialyoucolor.score.score import Score
    px = pixels(img)
    if not px:
        return None, None
    try:
        q = QuantizeCelebi(px, 128)
    except TypeError:
        # newer materialyoucolor builds only take [r, g, b] triples
        q = QuantizeCelebi([[(p >> 16) & 255, (p >> 8) & 255, p & 255] for p in px], 128)
    best = Score.score(q)[0]
    cls = schemes().get(cur.get("variant", "tonalspot"), schemes()["tonalspot"])
    sch = cls(Hct.from_int(best), cur.get("mode", "dark") == "dark", 0.0)
    cols = {}
    for k in cur["colours"]:
        dc = getattr(M, k, None)
        if dc is not None and hasattr(dc, "get_hct"):
            try:
                cols[k] = "%06x" % (dc.get_hct(sch).to_int() & 0xFFFFFF)
            except Exception:
                pass
    return best, cols


def write_scheme(data):
    tmp = SCHEME + ".tmp"
    with open(tmp, "w") as f:
        json.dump(data, f)
    os.replace(tmp, SCHEME)


def lerp(a, b, t):
    ca = [int(a[i:i + 2], 16) for i in (0, 2, 4)]
    cb = [int(b[i:i + 2], 16) for i in (0, 2, 4)]
    return "".join("%02x" % round(x + (y - x) * t) for x, y in zip(ca, cb))


def apply(cur, cols, fade_ms):
    old = dict(cur["colours"])
    steps = max(1, min(12, fade_ms // 90)) if fade_ms > 0 else 1
    for s in range(1, steps + 1):
        t = s / steps
        cur["colours"] = {k: (lerp(old[k], cols[k], t) if k in cols and k in old and re.fullmatch(r"[0-9a-fA-F]{6}", old[k]) else old[k] if k not in cols else cols[k]) for k in old}
        write_scheme(cur)
        if s < steps:
            time.sleep(fade_ms / 1000 / steps)


def round_once(c, last):
    img = grab(c.get("source", "auto"))
    if not img:
        return last, False
    try:
        cur = json.load(open(SCHEME))
    except Exception:
        return last, False
    best, cols = make_palette(img, cur)
    if not cols:
        return last, False
    if c.get("skip", True) and last is not None:
        d = sum(abs(((best >> s) & 255) - ((last >> s) & 255)) for s in (0, 8, 16))
        if d < 24:
            return last, False
    if c.get("shell", True):
        apply(cur, cols, int(c.get("fadeMs", 900)))
    return best, True


def main():
    a = sys.argv[1:]
    if not a:
        print(__doc__)
        return
    c = json.loads(a[1]) if len(a) > 1 else {}
    if a[0] == "debug":
        global FRAME
        FRAME = os.path.join(RUN, "caelestia-palette-debug.png")
        img = grab(c.get("source", "auto"))
        print("source:", SRC[0])
        print("file:", img)
        try:
            from PIL import Image, ImageStat
            im = Image.open(img)
            print("mode/size:", im.mode, im.size)
            print("mean RGB:", [round(x) for x in ImageStat.Stat(im.convert("RGB")).mean])
        except Exception as e:
            print("could not read it:", e)
        return
    if a[0] == "once":
        print(round_once(c, None)[1])
        return
    last = None
    while True:
        last, changed = round_once(c, last)
        if changed:
            print("changed", flush=True)
        lo, hi = float(c.get("minS", 5)), float(c.get("maxS", 10))
        time.sleep(random.uniform(min(lo, hi), max(lo, hi)))


main()
