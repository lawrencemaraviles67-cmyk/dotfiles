#!/usr/bin/env python3
"""Exports or imports the desktop extras settings.
extras-json.py export FILE [keys]   write the settings to FILE (API keys only with `keys`)
extras-json.py import FILE          read FILE and apply it (a backup of the old settings is kept)"""
import json, os, re, shutil, sys, time

CFG = os.path.join(os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config"), "caelestia", "desktop-extras.json")
SECRET = re.compile(r"key$|token|secret|pinhash", re.I)


def load(p):
    with open(p) as f:
        return json.load(f)


def main():
    if len(sys.argv) < 3:
        print("usage: export|import FILE")
        return 2
    cmd, path = sys.argv[1], os.path.expanduser(sys.argv[2])
    if cmd == "export":
        if not os.path.exists(CFG):
            print("There are no saved settings yet")
            return 1
        cur = load(CFG)
        keep = len(sys.argv) > 3 and sys.argv[3] == "keys"
        out = {k: v for k, v in cur.items() if keep or not SECRET.search(k)}
        os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
        with open(path, "w") as f:
            json.dump({"caelestia_desktop_extras": 1, "settings": out}, f, indent=2, ensure_ascii=False)
        print("Exported %d settings to %s%s" % (len(out), path, "" if keep else " (API keys left out)"))
        return 0
    if cmd == "import":
        if not os.path.exists(path):
            print("File not found: " + path)
            return 1
        try:
            data = load(path)
        except Exception as e:
            print("That is not valid JSON: %s" % e)
            return 1
        data = data.get("settings", data) if isinstance(data, dict) else None
        if not isinstance(data, dict):
            print("The file has no settings in it")
            return 1
        cur = load(CFG) if os.path.exists(CFG) else {}
        if cur:
            shutil.copy(CFG, CFG + ".before-import")
        n = skipped = 0
        for k, v in data.items():
            if re.fullmatch(r"[A-Za-z0-9_]+", k) and isinstance(v, (bool, int, float, str)):
                cur[k] = v
                n += 1
            else:
                skipped += 1
        os.makedirs(os.path.dirname(CFG), exist_ok=True)
        tmp = CFG + ".tmp"
        with open(tmp, "w") as f:
            json.dump(cur, f, indent=2, ensure_ascii=False)
        os.replace(tmp, CFG)
        os.chmod(CFG, 0o600)
        print("Imported %d settings%s. The old ones are in %s.before-import" % (n, " (%d skipped)" % skipped if skipped else "", CFG))
        return 0
    print("unknown command")
    return 2


sys.exit(main())
