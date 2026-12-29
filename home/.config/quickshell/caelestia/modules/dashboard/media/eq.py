#!/usr/bin/env python3
"""Ten band equalizer through a PipeWire filter-chain.
eq.py apply g1 .. g10   turn it on or change the gains (decibels)
eq.py off               remove it
"""
import json, os, subprocess, sys, time

CONF = os.path.expanduser("~/.config/pipewire/pipewire.conf.d/caelestia-eq.conf")
FREQ = [31, 62, 125, 250, 500, 1000, 2000, 4000, 8000, 16000]
NAME = "caelestia_eq_sink"


def sh(*a):
    return subprocess.run(a, capture_output=True, text=True)


def node_id():
    r = sh("pw-dump")
    try:
        for o in json.loads(r.stdout):
            if o.get("type") == "PipeWire:Interface:Node" and o.get("info", {}).get("props", {}).get("node.name") == NAME:
                return o["id"]
    except Exception:
        pass
    return None


def args(g):
    nodes = "\n".join('      { type = builtin name = eq_band_%d label = bq_peaking control = { "Freq" = %d "Q" = 1.1 "Gain" = %.1f } }' % (i + 1, FREQ[i], g[i]) for i in range(10))
    links = "\n".join('      { output = "eq_band_%d:Out" input = "eq_band_%d:In" }' % (i, i + 1) for i in range(1, 10))
    return f"""{{
      node.description = "Caelestia Equalizer"
      media.name = "Caelestia Equalizer"
      filter.graph = {{
        nodes = [
{nodes}
        ]
        links = [
{links}
        ]
        inputs = [ "eq_band_1:In" ]
        outputs = [ "eq_band_10:Out" ]
      }}
      audio.channels = 2
      audio.position = [ FL FR ]
      capture.props = {{ node.name = "{NAME}" media.class = Audio/Sink }}
      playback.props = {{ node.name = "caelestia_eq_out" node.passive = true }}
    }}"""


def conf(g):
    # kept on disk so it comes back after you log in again
    return "context.modules = [\n  { name = libpipewire-module-filter-chain\n    args = " + args(g) + "\n  }\n]\n"


def unload():
    # take the filter chain out of the running PipeWire. Nothing is restarted, so Bluetooth stays connected
    try:
        for o in json.loads(sh("pw-dump").stdout):
            p = o.get("info", {}).get("props", {})
            if o.get("type") == "PipeWire:Interface:Node" and p.get("node.name") in (NAME, "caelestia_eq_out"):
                m = p.get("pipewire.module.id", p.get("module.id"))
                if m is not None:
                    sh("pw-cli", "destroy", str(m))
                    return
    except Exception:
        pass
    nid = node_id()
    if nid is not None:
        sh("pw-cli", "destroy", str(nid))


def main():
    if len(sys.argv) < 2:
        return 2
    if sys.argv[1] == "off":
        if os.path.exists(CONF):
            os.remove(CONF)
        unload()
        return 0
    g = [max(-12.0, min(12.0, float(x))) for x in sys.argv[2:12]]
    g += [0.0] * (10 - len(g))
    new = conf(g)
    old = open(CONF).read() if os.path.exists(CONF) else None
    nid = node_id()
    if old != new:
        os.makedirs(os.path.dirname(CONF), exist_ok=True)
        open(CONF, "w").write(new)
    if nid is not None:
        # already loaded: change the gains live
        params = " ".join('"eq_band_%d:Gain" %.1f' % (i + 1, g[i]) for i in range(10))
        r = sh("pw-cli", "s", str(nid), "Props", "{ params = [ %s ] }" % params)
        if r.returncode == 0:
            return 0
        unload()
        time.sleep(0.5)
    # load it into the running PipeWire. No restart of pipewire or wireplumber, so headphones stay connected
    sh("pw-cli", "load-module", "libpipewire-module-filter-chain", args(g))
    for _ in range(20):
        time.sleep(0.4)
        nid = node_id()
        if nid is not None:
            sh("wpctl", "set-default", str(nid))
            return 0
    return 1


sys.exit(main())
