#!/usr/bin/env python3
"""Moves your matugen templates over to Caelestia, without touching matugen.

  matugen2caelestia.py convert   copy every matugen template into ~/.config/caelestia/templates, rewritten in Caelestia's syntax
  matugen2caelestia.py link      point each of your old output files at the Caelestia version (the old file is kept as .matugen-bak)
  matugen2caelestia.py unlink    undo link
  matugen2caelestia.py remove    delete what convert made (never anything you wrote yourself)
  matugen2caelestia.py cava off|restore   stop (or allow again) Caelestia recolouring cava, through cli.json

Matugen:    {{colors.on_primary.default.hex}}      Caelestia:    #{{ onPrimary.hex }}
Caelestia writes its results to ~/.local/state/caelestia/theme/<file name of the template>.
"""
import json, os, re, sys

HOME = os.path.expanduser("~")
CFG = os.path.join(os.environ.get("XDG_CONFIG_HOME", HOME + "/.config"))
MAT = os.path.join(CFG, "matugen", "config.toml")
TPL = os.path.join(CFG, "caelestia", "templates")
OUT = os.path.join(os.environ.get("XDG_STATE_HOME", HOME + "/.local/state"), "caelestia", "theme")
MANI = os.path.join(TPL, ".converted-from-matugen.json")
CLI = os.path.join(CFG, "caelestia", "cli.json")
CAVA_WAS = os.path.join(CFG, "caelestia", ".cava-was")
CHANNELS = {"red", "green", "blue", "hue", "saturation", "lightness"}


def camel(n):
    p = n.split("_")
    return p[0] + "".join(x[:1].upper() + x[1:] for x in p[1:])


def convert_text(text, custom):
    todo = []

    def one(m):
        e = m.group(1).strip()
        if "|" in e:
            todo.append(m.group(0))
            return m.group(0)
        if e.startswith("custom."):
            v = custom.get(e[7:])
            if v is not None:
                return str(v)
            todo.append(m.group(0))
            return m.group(0)
        p = e.split(".")
        if p[0] != "colors" or len(p) < 3:
            todo.append(m.group(0))
            return m.group(0)
        name, fmt = camel(p[1]), p[-1]
        if fmt == "hex":
            return "#{{ %s.hex }}" % name
        if fmt == "hex_stripped":
            return "{{ %s.hex }}" % name
        if fmt in ("rgb", "hsl"):
            return "{{ %s.%s }}" % (name, fmt)
        if fmt == "rgba":
            return "rgba({{ %s.red }}, {{ %s.green }}, {{ %s.blue }}, 1)" % (name, name, name)
        if fmt in CHANNELS:
            return "{{ %s.%s }}" % (name, fmt)
        todo.append(m.group(0))
        return m.group(0)

    return re.sub(r"\{\{(.*?)\}\}", one, text, flags=re.S), todo


def load_matugen():
    import tomllib
    with open(MAT, "rb") as f:
        return tomllib.load(f)


def expand(p, base):
    p = os.path.expanduser(p)
    return p if os.path.isabs(p) else os.path.join(base, p)


def convert():
    if not os.path.isfile(MAT):
        print("no matugen config at", MAT)
        return
    cfg = load_matugen()
    custom = cfg.get("config", {}).get("custom_keywords", {}) or cfg.get("custom_keywords", {}) or {}
    tpls = cfg.get("templates", {})
    os.makedirs(TPL, exist_ok=True)
    try:
        mani = json.load(open(MANI))
    except Exception:
        mani = {}
    for name, t in tpls.items():
        src = expand(t.get("input_path", ""), os.path.dirname(MAT))
        if not os.path.isfile(src):
            print("skipped %s: %s is missing" % (name, src))
            continue
        fname = os.path.basename(src)
        dst = os.path.join(TPL, fname)
        if os.path.exists(dst) and fname not in mani:
            fname = name + "-" + fname
            dst = os.path.join(TPL, fname)
            if os.path.exists(dst) and fname not in mani:
                print("skipped %s: %s already exists and is not one of ours" % (name, dst))
                continue
        try:
            txt = open(src, encoding="utf-8").read()
        except UnicodeDecodeError:
            print("skipped %s: not a text file" % name)
            continue
        out, todo = convert_text(txt, custom)
        open(dst, "w", encoding="utf-8").write(out)
        mani[fname] = {"matugen": name, "output": expand(t.get("output_path", ""), os.path.dirname(MAT)) if t.get("output_path") else "", "hook": t.get("post_hook", "")}
        print("converted %s -> %s" % (name, dst))
        print("    Caelestia writes it to: %s" % os.path.join(OUT, fname))
        if t.get("output_path"):
            print("    matugen writes it to:   %s   (run: matugen2caelestia.py link, to point that at the Caelestia one)" % mani[fname]["output"])
        if t.get("post_hook"):
            print("    its post_hook, which Caelestia does not run for you: %s" % t["post_hook"])
        if todo:
            print("    left as they were, Caelestia has no equivalent: " + ", ".join(sorted(set(todo))[:6]))
    json.dump(mani, open(MANI, "w"), indent=1)
    print("done. Apply them with: caelestia scheme set -n <your scheme>")


def link(undo=False):
    try:
        mani = json.load(open(MANI))
    except Exception:
        print("run convert first")
        return
    for fname, m in mani.items():
        o, new = m.get("output"), os.path.join(OUT, fname)
        if not o:
            continue
        if undo:
            if os.path.islink(o) and os.readlink(o) == new:
                os.remove(o)
                if os.path.exists(o + ".matugen-bak"):
                    os.replace(o + ".matugen-bak", o)
                print("restored", o)
            continue
        os.makedirs(os.path.dirname(o), exist_ok=True)
        if os.path.exists(o) and not os.path.islink(o):
            os.replace(o, o + ".matugen-bak")
        if os.path.islink(o):
            os.remove(o)
        os.symlink(new, o)
        print("linked %s -> %s" % (o, new))


def remove():
    try:
        mani = json.load(open(MANI))
    except Exception:
        return
    link(undo=True)
    for fname in mani:
        p = os.path.join(TPL, fname)
        if os.path.isfile(p):
            os.remove(p)
    os.remove(MANI)


def cava(mode):
    try:
        data = json.load(open(CLI))
    except Exception:
        data = None
    if mode == "off":
        if data is None:
            keys = ["enableTerm", "enableHypr", "enableDiscord", "enableSpicetify", "enablePandora", "enableFuzzel", "enableBtop", "enableNvtop", "enableHtop", "enableGtk", "enableQt", "enableWarp", "enableChromium", "enableZed"]
            data = {"theme": {k: True for k in keys}}
            was = "absent"
        else:
            was = json.dumps(data.get("theme", {}).get("enableCava", "unset"))
        data.setdefault("theme", {})["enableCava"] = False
        os.makedirs(os.path.dirname(CLI), exist_ok=True)
        if not os.path.exists(CAVA_WAS):
            open(CAVA_WAS, "w").write(was)
        json.dump(data, open(CLI, "w"), indent=4)
        print("cava: Caelestia no longer recolours it (enableCava is false in cli.json)")
    elif mode == "restore" and os.path.exists(CAVA_WAS):
        was = open(CAVA_WAS).read()
        os.remove(CAVA_WAS)
        if data is None:
            return
        theme = data.setdefault("theme", {})
        if was == "absent":
            theme.pop("enableCava", None)
            if all(v is True for v in theme.values()):
                os.remove(CLI)  # we made this file, nothing of yours is in it
                return
        elif was == '"unset"':
            theme.pop("enableCava", None)
        else:
            theme["enableCava"] = json.loads(was)
        json.dump(data, open(CLI, "w"), indent=4)


def main():
    a = sys.argv[1:]
    if not a:
        print(__doc__)
    elif a[0] == "convert":
        convert()
    elif a[0] == "link":
        link()
    elif a[0] == "unlink":
        link(undo=True)
    elif a[0] == "remove":
        remove()
    elif a[0] == "cava" and len(a) > 1:
        cava(a[1])


main()
