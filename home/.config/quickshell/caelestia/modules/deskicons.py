#!/usr/bin/env python3
"""Desktop icons helper.
  deskicons.py list <desktop|custom> [path] [icon theme]   JSON: {"dir": folder, "items": [...], "pos": {id: [x, y]}}
  deskicons.py save <id> <x> <y>              remember where an icon was dropped
  deskicons.py watch <desktop|custom> [path]  prints a line whenever something appears in or disappears from the folder or the trash
  deskicons.py forget                         forget every saved position
"""
import configparser, json, mimetypes, os, subprocess, sys

STORE = os.path.join(os.environ.get("XDG_CONFIG_HOME", os.path.expanduser("~/.config")), "caelestia", "desktop-icons.json")


HOME = os.path.expanduser("~")
ICON_ROOTS = [os.path.join(HOME, ".local/share/icons"), os.path.join(HOME, ".icons"), "/usr/local/share/icons", "/usr/share/icons"]
_idx = {}
_chain = None


def theme_name(override):
    if override:
        return override
    try:
        o = subprocess.run(["gsettings", "get", "org.gnome.desktop.interface", "icon-theme"], capture_output=True, text=True, timeout=2).stdout.strip().strip("'\"")
        if o:
            return o
    except Exception:
        pass
    for f in ("gtk-3.0", "gtk-4.0"):
        try:
            for l in open(os.path.join(HOME, ".config", f, "settings.ini")):
                if l.strip().startswith("gtk-icon-theme-name"):
                    return l.split("=", 1)[1].strip()
        except OSError:
            pass
    for t in ("Papirus-Dark", "Papirus", "Papirus-Light", "breeze", "Adwaita"):
        if any(os.path.isdir(os.path.join(r, t)) for r in ICON_ROOTS):
            return t
    return "hicolor"


def theme_dirs(name):
    return [os.path.join(r, name) for r in ICON_ROOTS if os.path.isdir(os.path.join(r, name))]


def inherits(name):
    out = []
    for d in theme_dirs(name):
        try:
            for l in open(os.path.join(d, "index.theme")):
                if l.startswith("Inherits="):
                    out += [x.strip() for x in l.split("=", 1)[1].split(",") if x.strip()]
        except OSError:
            pass
    return out


def build_chain(name):
    chain, todo = [], [name]
    while todo:
        t = todo.pop(0)
        if t in chain:
            continue
        chain.append(t)
        todo += inherits(t)
    for t in ("hicolor",):
        if t not in chain:
            chain.append(t)
    return chain


def size_score(path):
    """how close an icon file is to 64 pixels; scalable counts as perfect"""
    best = 9999
    for part in path.split(os.sep):
        if part == "scalable":
            return 0
        d = part.split("x")[0]
        if d.isdigit():
            best = min(best, abs(int(d) - 64))
    return best if best != 9999 else 500


def index_theme(name):
    if name in _idx:
        return _idx[name]
    found = {}
    for root in theme_dirs(name):
        for dp, _, files in os.walk(root):
            for f in files:
                if not f.endswith((".svg", ".png", ".xpm")):
                    continue
                n = f.rsplit(".", 1)[0]
                full = os.path.join(dp, f)
                sc = size_score(full) + (0 if f.endswith(".svg") else 3)
                if n not in found or sc < found[n][0]:
                    found[n] = (sc, full)
    _idx[name] = found
    return found


def find_icon(names, override=""):
    global _chain
    if _chain is None:
        _chain = build_chain(theme_name(override))
    for n in names:
        if not n:
            continue
        if n.startswith("/"):
            if os.path.isfile(n):
                return n
            continue
        for t in _chain:
            hit = index_theme(t).get(n)
            if hit:
                return hit[1]
        for ext in (".svg", ".png"):
            q = "/usr/share/pixmaps/" + n + ext
            if os.path.isfile(q):
                return q
    return None


def load():
    try:
        with open(STORE) as f:
            return json.load(f)
    except Exception:
        return {}


def folder(mode, path):
    if mode == "custom" and path:
        return os.path.expanduser(path)
    try:
        d = subprocess.run(["xdg-user-dir", "DESKTOP"], capture_output=True, text=True, timeout=2).stdout.strip()
        if d and os.path.isdir(d):
            return d
    except Exception:
        pass
    return os.path.expanduser("~/Desktop")


def entry(full, name, theme=""):
    if os.path.isdir(full):
        return {"id": name, "name": name, "icon": find_icon(["folder"], theme) or "folder", "kind": "dir", "path": full}
    if name.endswith(".desktop"):
        cp = configparser.ConfigParser(interpolation=None, strict=False)
        try:
            cp.read(full, encoding="utf-8")
            d = cp["Desktop Entry"]
            if d.get("Hidden", "false").lower() == "true":
                return None
            ic = d.get("Icon", "application-x-executable")
            return {"id": name, "name": d.get("Name", name[:-8]), "icon": find_icon([ic, "application-x-executable"], theme) or ic, "kind": "app", "path": full}
        except Exception:
            pass
    mt = mimetypes.guess_type(full)[0] or ""
    if mt.startswith("image/"):
        icon = full
    else:
        major = mt.split("/")[0] if mt else ""
        cands = ([mt.replace("/", "-")] if mt else []) + ([major + "-x-generic"] if major else []) + ["text-x-generic", "unknown"]
        icon = find_icon(cands, theme) or "text-x-generic"
    return {"id": name, "name": name, "icon": icon, "kind": "file", "path": full}


def main():
    a = sys.argv[1:]
    if not a:
        print(__doc__)
        return
    if a[0] == "list":
        d = folder(a[1] if len(a) > 1 else "desktop", a[2] if len(a) > 2 else "")
        theme = a[3] if len(a) > 3 else ""
        items = []
        try:
            for n in sorted(os.listdir(d), key=lambda s: s.lower()):
                if n.startswith("."):
                    continue
                e = entry(os.path.join(d, n), n, theme)
                if e:
                    items.append(e)
        except Exception:
            pass
        items.sort(key=lambda e: (e["kind"] != "app", e["kind"] != "dir", e["name"].lower()))
        tp = os.path.expanduser("~/.local/share/Trash/files")
        try:
            full = len(os.listdir(tp)) > 0
        except Exception:
            full = False
        print(json.dumps({"dir": d, "items": items, "pos": load(), "trash": full, "binIcon": find_icon(["user-trash"], theme), "binFullIcon": find_icon(["user-trash-full", "user-trash"], theme)}))
    elif a[0] == "save" and len(a) >= 4:
        data = load()
        data[a[1]] = [float(a[2]), float(a[3])]
        os.makedirs(os.path.dirname(STORE), exist_ok=True)
        with open(STORE, "w") as f:
            json.dump(data, f)
    elif a[0] == "watch":
        import time
        d = folder(a[1] if len(a) > 1 else "desktop", a[2] if len(a) > 2 else "")
        tp = os.path.expanduser("~/.local/share/Trash/files")

        def key():
            out = []
            for x in (d, tp):
                try:
                    st = os.stat(x)
                    out.append((st.st_mtime_ns, st.st_nlink))
                except OSError:
                    out.append(None)
            return out

        last = key()
        while True:
            time.sleep(0.8)
            k = key()
            if k != last:
                last = k
                print("changed", flush=True)
    elif a[0] == "forget":
        try:
            os.remove(STORE)
        except OSError:
            pass


main()
