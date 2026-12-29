#!/usr/bin/env python3
"""Custom palettes: your own templates filled with Caelestia's current Material 3 colours.

  palettes.py list                 the saved palettes as JSON
  palettes.py colours              every colour name and its hex, from the current scheme
  palettes.py save                 replace the saved palettes (JSON on stdin)
  palettes.py render [id|all] [--force]   write the output files (only the ones whose text changed) and run their scripts
  palettes.py watch [seconds]      keep the palettes filled in as the colours change (the shell runs this)
  palettes.py terminals            send Caelestia's colour sequences (~/.local/state/caelestia/sequences.txt) to every open terminal
  palettes.py import-matugen       add your matugen templates as palettes (the cava ones are added switched off)

A template can use  {{ primary.hex }}  {{ onSurface.rgb }}  {{ surfaceContainer.hsl }}  and also matugen's own
{{colors.on_surface.default.hex}}, so templates from matugen work as they are.
Formats: hex (no #), hex_stripped, rgb, rgba, hsl, red, green, blue (0-255), hue, saturation, lightness.
Other words: {{ mode }} {{ name }} {{ variant }} {{ wallpaper }}.  Matugen's  colors.x.default.hex  gives  #hex.
The script box is filled the same way, runs with bash, and sees every colour as C_<name> (for example C_primary).
"""
import colorsys, hashlib, json, os, re, subprocess, sys, time

HOME = os.path.expanduser("~")
CFG = os.environ.get("XDG_CONFIG_HOME", HOME + "/.config")
STATE = os.path.join(os.environ.get("XDG_STATE_HOME", HOME + "/.local/state"), "caelestia")
SCHEME = os.path.join(STATE, "scheme.json")
WALL = os.path.join(STATE, "wallpaper", "path.txt")
STORE = os.path.join(CFG, "caelestia", "palettes.json")
MAT = os.path.join(CFG, "matugen", "config.toml")
SEEN = os.path.join(STATE, "palettes-seen.json")


def load():
    try:
        d = json.load(open(STORE))
    except Exception:
        d = {}
    d.setdefault("items", [])
    d.setdefault("settings", {}).setdefault("terminals", True)
    return d


def scheme():
    try:
        return json.load(open(SCHEME))
    except Exception:
        return {"colours": {}, "mode": "dark", "name": "", "variant": ""}


def camel(n):
    p = n.split("_")
    return p[0] + "".join(x[:1].upper() + x[1:] for x in p[1:])


def fmt(h, f, hashed):
    h = h.lstrip("#").lower()[:6]
    r, g, b = (int(h[i:i + 2], 16) for i in (0, 2, 4))
    hh, ll, ss = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
    if f in ("hex", "hex_stripped"):
        return ("#" if hashed and f == "hex" else "") + h
    if f == "rgb":
        return "rgb(%d, %d, %d)" % (r, g, b)
    if f == "rgba":
        return "rgba(%d, %d, %d, 1)" % (r, g, b)
    if f == "hsl":
        return "hsl(%d, %d%%, %d%%)" % (round(hh * 360), round(ss * 100), round(ll * 100))
    return {"red": str(r), "green": str(g), "blue": str(b), "hue": str(round(hh * 360)), "saturation": str(round(ss * 100)), "lightness": str(round(ll * 100))}.get(f)


def render_text(text, sch, wall):
    cols = sch.get("colours", {})
    left = []

    def one(m):
        e = m.group(1).strip()
        if "|" in e:
            left.append(m.group(0))
            return m.group(0)
        words = {"mode": sch.get("mode", ""), "name": sch.get("name", ""), "variant": sch.get("variant", ""), "wallpaper": wall, "image": wall}
        if e in words:
            return words[e]
        p = e.split(".")
        hashed = False
        if p[0] in ("colors", "colours") and len(p) >= 3:
            hashed = True
            name, f = camel(p[1]), p[-1]
        elif len(p) == 2:
            name, f = camel(p[0]), p[1]
        else:
            left.append(m.group(0))
            return m.group(0)
        h = cols.get(name)
        out = fmt(h, f, hashed) if h else None
        if out is None:
            left.append(m.group(0))
            return m.group(0)
        return out

    return re.sub(r"\{\{(.*?)\}\}", one, text, flags=re.S), left


def expand(p):
    return os.path.expanduser(p.strip())


def render(only=None, force=False):
    d, sch = load(), scheme()
    try:
        wall = open(WALL).read().strip()
    except OSError:
        wall = ""
    try:
        seen = json.load(open(SEEN))
    except Exception:
        seen = {}
    env = dict(os.environ, C_mode=sch.get("mode", ""))
    for k, v in sch.get("colours", {}).items():
        env["C_" + k] = v
    for it in d["items"]:
        if only and it.get("id") != only:
            continue
        if not it.get("enabled", True) or not it.get("output"):
            continue
        src = ""
        if it.get("input") and os.path.isfile(expand(it["input"])):
            src = open(expand(it["input"]), encoding="utf-8", errors="replace").read()
        else:
            src = it.get("template", "")
        text, left = render_text(src, sch, wall)
        out = expand(it["output"])
        h = hashlib.sha1(text.encode()).hexdigest()
        old = ""
        try:
            old = open(out, encoding="utf-8", errors="replace").read()
        except OSError:
            pass
        if old == text and not force:
            continue
        try:
            os.makedirs(os.path.dirname(out), exist_ok=True)
            tmp = out + ".palette.tmp"
            open(tmp, "w", encoding="utf-8").write(text)
            os.replace(tmp, out)
        except OSError as e:
            print("%s: could not write %s: %s" % (it.get("name"), out, e), file=sys.stderr)
            continue
        print("wrote", out)
        for t in left:
            print("  not filled in:", t, file=sys.stderr)
        sc = it.get("script", "").strip()
        if sc:
            sc, _ = render_text(sc, sch, wall)
            subprocess.Popen(["bash", "-c", sc], env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        seen[it.get("id", "")] = h
    os.makedirs(os.path.dirname(SEEN), exist_ok=True)
    json.dump(seen, open(SEEN, "w"))


SEQ = os.path.join(STATE, "sequences.txt")


def terminals(wait=0.0):
    """Like `cat sequences.txt > /dev/pts/N` for every terminal you own: recolours open terminals (kitty, foot, alacritty...) at once.
    With wait, first gives the Caelestia CLI up to that many seconds to finish writing sequences.txt after the scheme changed."""
    end = time.time() + wait
    while wait and time.time() < end:
        try:
            if os.stat(SEQ).st_mtime >= os.stat(SCHEME).st_mtime - 0.05:
                break
        except OSError:
            break
        time.sleep(0.2)
    try:
        data = open(SEQ, "rb").read()
    except OSError:
        print("no %s yet" % SEQ, file=sys.stderr)
        return 0
    n = 0
    for name in os.listdir("/dev/pts"):
        if not name.isdigit():
            continue
        path = "/dev/pts/" + name
        try:
            if os.stat(path).st_uid != os.getuid():
                continue
            fd = os.open(path, os.O_WRONLY | os.O_NONBLOCK | os.O_NOCTTY)
        except OSError:
            continue
        try:
            os.write(fd, data)
            n += 1
        except OSError:
            pass
        finally:
            os.close(fd)
    print("recoloured %d terminals" % n)
    return n


def import_matugen():
    try:
        import tomllib
        cfg = tomllib.load(open(MAT, "rb"))
    except Exception as e:
        print("no matugen config to import (%s)" % e)
        return
    d = load()
    names = {i.get("name") for i in d["items"]}
    custom = cfg.get("config", {}).get("custom_keywords", {}) or cfg.get("custom_keywords", {}) or {}
    added = 0
    for name, t in cfg.get("templates", {}).items():
        label = "matugen: " + name
        if label in names:
            continue
        src = os.path.expanduser(t.get("input_path", ""))
        if not os.path.isfile(src):
            print("skipped %s, template missing: %s" % (name, src))
            continue
        try:
            text = open(src, encoding="utf-8").read()
        except UnicodeDecodeError:
            continue
        for k, v in custom.items():
            text = re.sub(r"\{\{\s*custom\.%s\s*\}\}" % re.escape(k), str(v), text)
        out = t.get("output_path", "")
        d["items"].append({
            "id": "m" + hashlib.sha1(label.encode()).hexdigest()[:8],
            "name": label,
            # cava and glava keep their own colours unless you switch these on
            "enabled": not re.search(r"/(cava|glava)/", out),
            "input": "", "template": text, "output": out, "script": t.get("post_hook", ""),
        })
        added += 1
    os.makedirs(os.path.dirname(STORE), exist_ok=True)
    json.dump(d, open(STORE, "w"), indent=1)
    print("imported %d matugen templates into the Palette tab" % added)


def watch(gap):
    """Looks at scheme.json once a second. When its colours changed (the palette engine, a wallpaper change or the Caelestia CLI),
    the palettes are filled in again, with at least `gap` seconds between two rounds and one last round after the final change."""
    last_m, last_run, pending = None, 0.0, True
    while True:
        try:
            m = os.stat(SCHEME).st_mtime_ns
        except OSError:
            m = None
        if m != last_m:
            last_m, pending = m, True
        if pending and time.time() - last_run >= gap:
            pending, last_run = False, time.time()
            try:
                render(None, False)
            except Exception as e:
                print("render failed:", e, file=sys.stderr, flush=True)
            try:
                if load()["settings"].get("terminals", True):
                    terminals(3.0)
            except Exception as e:
                print("terminals failed:", e, file=sys.stderr, flush=True)
        time.sleep(1)


def main():
    a = sys.argv[1:]
    if not a:
        print(__doc__)
    elif a[0] == "list":
        print(json.dumps(load()))
    elif a[0] == "colours":
        print(json.dumps(scheme().get("colours", {})))
    elif a[0] == "mode":
        print(scheme().get("mode", ""))
    elif a[0] == "save":
        d = json.loads(sys.stdin.read())
        os.makedirs(os.path.dirname(STORE), exist_ok=True)
        json.dump(d, open(STORE + ".tmp", "w"), indent=1)
        os.replace(STORE + ".tmp", STORE)
    elif a[0] == "render":
        only = next((x for x in a[1:] if not x.startswith("--") and x != "all"), None)
        render(only, "--force" in a)
    elif a[0] == "terminals":
        terminals()
    elif a[0] == "watch":
        watch(float(a[1]) if len(a) > 1 else 15)
    elif a[0] == "import-matugen":
        import_matugen()


main()
