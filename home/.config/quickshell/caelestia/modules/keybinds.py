#!/usr/bin/env python3
"""Custom Hyprland keybinds, written to their own Lua file so your own keybinds.lua is never edited.

  keybinds.py list                 saved settings and keybinds as JSON
  keybinds.py save [--apply]       replace them (JSON on stdin), check for duplicates, write the Lua file, with --apply reload Hyprland
  keybinds.py test KIND ARG...     run one action now (kinds: dispatch, hyprctl, command)
  keybinds.py hook install|remove  add (or take out) the one require line in ~/.config/hypr/hyprland.lua
  keybinds.py wshook install|remove  make your workspace keybinds (hl.dsp.focus({ workspace = i })) go through the shell's
                                   realistic workspace stepping. Each changed line keeps the original in a comment at its end.

Kinds:  dispatch = hyprctl dispatch <ARG>      hyprctl = hyprctl <ARG>      command = a shell command      lua = a Hyprland Lua dispatcher
Duplicates: the same modifiers + key (+ the same on-release flag) can be used once. Mode "block" keeps the later one switched off,
"warn" saves it and says so, "replace" switches the older custom one off. With checkConfig on, the keybinds Hyprland has loaded from
your own config files are checked too (asked from  hyprctl binds -j , so binds made by loops are seen as well).
"""
import json, os, re, subprocess, sys

HOME = os.path.expanduser("~")
CFG = os.environ.get("XDG_CONFIG_HOME", HOME + "/.config")
STORE = os.path.join(CFG, "caelestia", "keybinds.json")
APPLIED = os.path.join(CFG, "caelestia", "keybinds-applied.json")
HYPR = os.path.join(CFG, "hypr")
LUA = os.path.join(HYPR, "modules", "caelestia-keybinds.lua")
MAIN = os.path.join(HYPR, "hyprland.lua")
MARK = "caelestia-keybinds"
KINDS = ("dispatch", "hyprctl", "command", "lua")
ALIAS = {"SUPER": "SUPER", "WIN": "SUPER", "WINDOWS": "SUPER", "META": "SUPER", "MOD4": "SUPER", "LOGO": "SUPER",
         "CTRL": "CTRL", "CONTROL": "CTRL", "ALT": "ALT", "MOD1": "ALT", "SHIFT": "SHIFT"}
BITS = (("SHIFT", 1), ("CTRL", 4), ("ALT", 8), ("SUPER", 64))


def load():
    try:
        d = json.load(open(STORE))
    except Exception:
        d = {}
    s = d.setdefault("settings", {})
    s.setdefault("dup", "block")
    s.setdefault("checkConfig", True)
    d.setdefault("items", [])
    return d


def norm(keys, release=False):
    """'Super + shift + Q' -> 'SHIFT+SUPER+Q' (+'!' for on-release); None if it has no key."""
    parts = [p.strip() for p in re.split(r"\s*\+\s*", keys.strip()) if p.strip()]
    if not parts:
        return None
    mods, key = set(), None
    for p in parts:
        u = p.upper()
        if u in ALIAS and p is not parts[-1]:
            mods.add(ALIAS[u])
        elif u in ALIAS and len(parts) == 1:
            key = u
        elif u in ALIAS and u != "SUPER":
            mods.add(ALIAS[u])
        else:
            key = u if key is None else key
    # "SUPER + SUPER_L": the last part is the key even when it looks like a modifier
    if key is None:
        key = parts[-1].upper()
        mods.discard(ALIAS.get(key, key))
    return "+".join(sorted(mods) + [key]) + ("!" if release else "")


def live():
    """what Hyprland has loaded, as a list of normalised ids (one per bind)"""
    try:
        out = subprocess.run(["hyprctl", "binds", "-j"], capture_output=True, text=True, timeout=5).stdout
        rows = json.loads(out)
    except Exception:
        return None
    ids = []
    for b in rows:
        if b.get("mouse") and not b.get("key"):
            continue
        mods = sorted(n for n, bit in BITS if int(b.get("modmask", 0)) & bit)
        key = (b.get("key") or "").upper() or ("CODE:" + str(b.get("keycode", "")))
        ids.append("+".join(mods + [key]) + ("!" if b.get("release") else ""))
    return ids


def applied():
    try:
        return json.load(open(APPLIED))
    except Exception:
        return []


def check(d):
    """returns (messages, ids switched off)"""
    s = d["settings"]
    mode = s.get("dup", "block")
    msgs, off = [], []
    seen = {}
    lv = live() if s.get("checkConfig", True) else []
    cfg = {}
    if lv is None:
        msgs.append("Could not ask Hyprland for its keybinds, so only the custom ones were checked.")
        lv = []
    mine = list(applied())
    for i in lv:
        if i in mine:
            mine.remove(i)
        else:
            cfg[i] = cfg.get(i, 0) + 1
    for it in d["items"]:
        it["_id"] = None
        if not it.get("enabled", True):
            continue
        n = norm(it.get("keys", ""), it.get("release"))
        if not n:
            it["enabled"] = False
            off.append(it["id"])
            msgs.append("%s: no key was given, so it stays off." % it.get("name", "?"))
            continue
        it["_id"] = n
        if n in cfg:
            what = "is already used by a keybind in your Hyprland config"
            if mode == "block":
                it["enabled"] = False
                off.append(it["id"])
                msgs.append("%s: %s (%s). It was saved switched off." % (it["name"], what, n))
            else:
                msgs.append("%s: %s (%s). Both will run." % (it["name"], what, n))
            continue
        if n in seen:
            other = seen[n]
            if mode == "replace":
                other["enabled"] = False
                off.append(other["id"])
                msgs.append("%s: replaced %s, which used %s." % (it["name"], other["name"], n))
                seen[n] = it
            elif mode == "block":
                it["enabled"] = False
                off.append(it["id"])
                msgs.append("%s: %s already uses %s. It was saved switched off." % (it["name"], other["name"], n))
            else:
                msgs.append("%s: %s also uses %s. Both will run." % (it["name"], other["name"], n))
                seen[n] = it
            continue
        seen[n] = it
    return msgs, off


def q(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n").replace("\r", "") + '"'


def action(it):
    a = (it.get("arg") or "").strip()
    k = it.get("kind", "command")
    if k == "dispatch":
        return "hl.dsp.exec_cmd(%s)" % q("hyprctl dispatch " + a)
    if k == "hyprctl":
        return "hl.dsp.exec_cmd(%s)" % q("hyprctl " + a)
    if k == "lua":
        return None
    return "hl.dsp.exec_cmd(%s)" % q(a)


def build(d):
    out = ["-- written by the Keybinds tab (Nexus > Keybinds). Edit them there, this file is rewritten on every save.",
           "local function bind(keys, make, opts)",
           "    local ok, err = pcall(function() hl.bind(keys, make(), opts) end)",
           "    if not ok then print('caelestia-keybinds: ' .. keys .. ': ' .. tostring(err)) end",
           "end", ""]
    for it in d["items"]:
        if not it.get("enabled", True) or not it.get("_id"):
            continue
        opts = []
        if it.get("release"):
            opts.append("release = true")
        if it.get("repeating"):
            opts.append("repeating = true")
        if (it.get("description") or "").strip():
            opts.append("description = " + q(it["description"].strip()))
        o = "{ " + ", ".join(opts) + " }" if opts else "nil"
        if it.get("kind") == "lua":
            code = (it.get("arg") or "").strip()
            mk = "function() return assert((loadstring or load)('return ' .. %s))() end" % q(code)
        else:
            mk = "function() return %s end" % action(it)
        out.append("-- %s" % (it.get("name") or "").replace("\n", " "))
        out.append("bind(%s, %s, %s)" % (q(it["keys"].strip()), mk, o))
    return "\n".join(out) + "\n"


def write_lua(d):
    os.makedirs(os.path.dirname(LUA), exist_ok=True)
    tmp = LUA + ".tmp"
    open(tmp, "w").write(build(d))
    os.replace(tmp, LUA)


def save(apply):
    d = json.load(sys.stdin)
    d.setdefault("settings", {})
    d.setdefault("items", [])
    d["settings"].setdefault("dup", "block")
    d["settings"].setdefault("checkConfig", True)
    msgs, off = check(d)
    ids = [it["_id"] for it in d["items"] if it.get("enabled", True) and it.get("_id")]
    for it in d["items"]:
        it.pop("_id", None)
    os.makedirs(os.path.dirname(STORE), exist_ok=True)
    json.dump(d, open(STORE + ".tmp", "w"), indent=1)
    os.replace(STORE + ".tmp", STORE)
    for it in d["items"]:
        it["_id"] = None
    # build() needs the ids, so give them back for the write
    for it in d["items"]:
        if it.get("enabled", True):
            it["_id"] = norm(it.get("keys", ""), it.get("release"))
    write_lua(d)
    for it in d["items"]:
        it.pop("_id", None)
    res = ""
    if apply:
        r = subprocess.run(["hyprctl", "reload"], capture_output=True, text=True)
        res = (r.stdout + r.stderr).strip()
        if r.returncode == 0:
            json.dump(ids, open(APPLIED, "w"))
    print(json.dumps({"items": d["items"], "messages": msgs, "off": off, "reload": res}))


def hook(mode):
    os.makedirs(os.path.dirname(LUA), exist_ok=True)
    if mode == "install":
        if not os.path.exists(LUA):
            open(LUA, "w").write("-- written by the Keybinds tab\n")
        try:
            lines = open(MAIN).read().split("\n")
        except Exception:
            print("keybinds: could not read " + MAIN)
            return 1
        if any(MARK in l for l in lines):
            return 0
        bak = MAIN + ".desktop-extras.bak"
        if not os.path.exists(bak):
            open(bak, "w").write("\n".join(lines))
        add = 'require("modules.caelestia-keybinds")  -- desktop-extras'
        at = next((i for i, l in enumerate(lines) if re.search(r'require\(["\']modules\.keybinds["\']\)', l) and not l.lstrip().startswith("--")), None)
        if at is None:
            at = max(i for i, l in enumerate(lines) if l.strip()) 
        lines.insert(at + 1, add)
        open(MAIN, "w").write("\n".join(lines))
        print("keybinds: added a require line to hyprland.lua (a copy of the original is hyprland.lua.desktop-extras.bak)")
    else:
        try:
            lines = open(MAIN).read().split("\n")
            keep = [l for l in lines if MARK not in l]
            if keep != lines:
                open(MAIN, "w").write("\n".join(keep))
        except Exception:
            pass
        for f in (LUA, LUA + ".tmp"):
            try:
                os.remove(f)
            except OSError:
                pass
    return 0


WSMARK = "desktop-extras-was:"
WSFN = 'local function wsgo(n) return hl.dsp.exec_cmd("python3 $HOME/.config/quickshell/caelestia/modules/wsstep.py " .. n) end  -- desktop-extras'
WSPAT = re.compile(r'hl\.dsp\.focus\(\{ workspace = ([A-Za-z0-9_ +]+?) \}\)')


def wshook(mode):
    path = os.path.join(HYPR, "modules", "keybinds.lua")
    try:
        text = open(path).read()
    except OSError:
        print("keybinds: no %s, workspace keybinds left as they are" % path)
        return 0
    lines = text.split("\n")
    out, n = [], 0
    for l in lines:
        if mode == "install":
            if WSMARK in l or "desktop-extras" in l or l.lstrip().startswith("--") or "hl.bind(" not in l:
                out.append(l)
                continue
            m = WSPAT.search(l)
            if not m:
                out.append(l)
                continue
            out.append(l[:m.start()] + "wsgo(%s)" % m.group(1).strip() + l[m.end():] + "  -- " + WSMARK + l[m.start():m.end()])
            n += 1
        else:
            if "desktop-extras" in l and l.startswith("local function wsgo"):
                continue
            if "-- " + WSMARK in l:
                head, orig = l.split("  -- " + WSMARK, 1)
                head = head.replace("wsgo(", "\0", 1)
                m = re.search(r"\0([A-Za-z0-9_ +]+?)\)", head)
                if m:
                    head = head[:m.start()] + orig + head[m.end():]
                out.append(head)
                n += 1
            else:
                out.append(l)
    if mode == "install" and (n or any("wsgo(" in l for l in out)):
        bak = path + ".desktop-extras.bak"
        if not os.path.exists(bak):
            open(bak, "w").write(text)
        out = [l for l in out if not l.startswith("local function wsgo")]
        at = next((i for i, l in enumerate(out) if re.match(r"local mod\b", l)), 0)
        out.insert(at + 1, WSFN)
    if n or mode == "remove" or (mode == "install" and out != lines):
        open(path, "w").write("\n".join(out))
    if mode == "install":
        print("keybinds: %d workspace keybinds now go through the workspace stepping" % n if n else "keybinds: found no workspace keybinds to change")
    return 0


def main():
    a = sys.argv[1:]
    if not a:
        print(__doc__)
        return 0
    if a[0] == "list":
        print(json.dumps(load()))
    elif a[0] == "save":
        save("--apply" in a)
    elif a[0] == "hook" and len(a) > 1:
        return hook(a[1])
    elif a[0] == "wshook" and len(a) > 1:
        return wshook(a[1])
    elif a[0] == "test" and len(a) > 2:
        k, arg = a[1], " ".join(a[2:])
        cmd = {"dispatch": "hyprctl dispatch " + arg, "hyprctl": "hyprctl " + arg}.get(k, arg)
        r = subprocess.run(["sh", "-c", cmd], capture_output=True, text=True, timeout=15)
        print((r.stdout + r.stderr).strip() or "Ran")
    elif a[0] == "upsert" and len(a) > 4:
        # upsert <id> <name> <keys> <shell command> [--apply]: add, change or (empty keys) remove one of the shell shortcuts
        import io
        d = load()
        items = [it for it in d["items"] if it.get("id") != a[1]]
        if a[3].strip():
            items.append({"id": a[1], "name": a[2], "enabled": True, "keys": a[3], "kind": "command", "arg": a[4], "release": False, "repeating": False, "description": a[2]})
        d["items"] = items
        sys.stdin = io.StringIO(json.dumps(d))
        save("--apply" in a)
    elif a[0] == "norm":
        print(norm(" ".join(a[1:])))
    return 0


if __name__ == "__main__":
    sys.exit(main())
