#!/usr/bin/env python3
"""Windows-style snapping for floating windows on Hyprland.

  snap.py watch [edge px] [restore 0|1]   daemon: drag a floating window to a screen edge or corner and let go
  snap.py <zone>                          snap the focused window: left right top bottom tl tr bl br max center

Hyprland has no drag event, so the daemon guesses: a floating window that moves along with the mouse is
being dragged, and when it then stops moving while the mouse is inside an edge zone, that is the drop.
It prints  "preview x y w h"  while you hover a zone and  "clear"  otherwise, for the preview overlay.
Zones: left edge = left half, right edge = right half, top edge = whole screen, corners = quarters.
"""
import json, subprocess, sys, time


def hc(*a):
    try:
        return subprocess.run(["hyprctl", *a], capture_output=True, text=True, timeout=2).stdout
    except Exception:
        return ""


def hj(*a):
    try:
        return json.loads(hc("-j", *a))
    except Exception:
        return None


def work_area(mon):
    sc = mon.get("scale", 1) or 1
    rl, rt, rr, rb = mon.get("reserved", [0, 0, 0, 0])
    w, h = int(mon["width"] / sc), int(mon["height"] / sc)
    return mon["x"] + rl, mon["y"] + rt, w - rl - rr, h - rt - rb, mon["x"], mon["y"], w, h


def zone_rect(zone, wa):
    x, y, w, h = wa[:4]
    hw, hh = w // 2, h // 2
    return {
        "left": (x, y, hw, h), "right": (x + hw, y, w - hw, h), "top": (x, y, w, h), "max": (x, y, w, h),
        "bottom": (x, y + hh, w, h - hh),
        "tl": (x, y, hw, hh), "tr": (x + hw, y, w - hw, hh), "bl": (x, y + hh, hw, h - hh), "br": (x + hw, y + hh, w - hw, h - hh),
        "center": (x + w // 6, y + h // 6, w * 2 // 3, h * 2 // 3),
    }.get(zone)


def apply(addr, rect, floating=True):
    x, y, w, h = rect
    sel = "address:%s" % addr
    if not floating:
        hc("dispatch", "hl.dsp.window.float({window=\"%s\", action=\"enable\"})" % sel)
    # Lua config (Hyprland 0.55+) first, then the older dispatchers
    r = hc("dispatch", "hl.dsp.window.resize({x=%d,y=%d,relative=false,window=\"%s\"})" % (w, h, sel))
    if "error" in r.lower() or "invalid" in r.lower():
        hc("dispatch", "resizewindowpixel", "exact %d %d,%s" % (w, h, sel))
        hc("dispatch", "movewindowpixel", "exact %d %d,%s" % (x, y, sel))
        return
    hc("dispatch", "hl.dsp.window.move({x=%d,y=%d,relative=false,window=\"%s\"})" % (x, y, sel))


def pick(cx, cy, m, edge):
    """zone for a cursor at (cx, cy) on monitor geometry m = (mx, my, mw, mh), or None"""
    mx, my, mw, mh = m
    l, r = cx - mx < edge, mx + mw - cx <= edge
    t, b = cy - my < edge, my + mh - cy <= edge
    cor = edge * 3
    nl, nr = cx - mx < cor, mx + mw - cx <= cor
    nt, nb = cy - my < cor, my + mh - cy <= cor
    if (l and nt) or (t and nl):
        return "tl"
    if (r and nt) or (t and nr):
        return "tr"
    if (l and nb) or (b and nl):
        return "bl"
    if (r and nb) or (b and nr):
        return "br"
    if l:
        return "left"
    if r:
        return "right"
    if t:
        return "top"
    return None


def manual(zone):
    w = hj("activewindow")
    if not w or not w.get("address"):
        return
    mons = hj("monitors") or []
    mon = next((m for m in mons if m["id"] == w.get("monitor")), mons[0] if mons else None)
    if not mon:
        return
    rect = zone_rect(zone, work_area(mon))
    if rect:
        apply(w["address"], rect, w.get("floating", False))


def watch(edge, restore):
    prev = None          # (address, x, y)
    dragging = False
    still = 0
    shown = None
    orig = {}            # address -> (w, h) before it was snapped
    snapped = {}         # address -> rect
    while True:
        time.sleep(0.07)
        w = hj("activewindow")
        c = hj("cursorpos")
        if not w or not c or not w.get("address") or not w.get("floating"):
            if shown:
                print("clear", flush=True)
                shown = None
            prev, dragging, still = None, False, 0
            continue
        addr = w["address"]
        wx, wy = w["at"]
        cx, cy = c["x"], c["y"]
        moved = prev is not None and prev[0] == addr and (abs(wx - prev[1]) > 2 or abs(wy - prev[2]) > 2)
        prev = (addr, wx, wy)
        if moved:
            if not dragging and restore and addr in orig and addr in snapped:
                ow, oh = orig.pop(addr)
                snapped.pop(addr, None)
                sel = "address:" + addr
                hc("dispatch", "hl.dsp.window.resize({x=%d,y=%d,relative=false,window=\"%s\"})" % (ow, oh, sel))
            dragging = True
            still = 0
        elif dragging:
            still += 1
        if not dragging:
            continue
        mons = hj("monitors") or []
        mon = None
        for m in mons:
            wa = work_area(m)
            if wa[4] <= cx < wa[4] + wa[6] and wa[5] <= cy < wa[5] + wa[7]:
                mon = m
                break
        zone = pick(cx, cy, work_area(mon)[4:], edge) if mon else None
        if zone and mon:
            rect = zone_rect(zone, work_area(mon))
            if shown != zone:
                print("preview %d %d %d %d" % rect, flush=True)
                shown = zone
            if still >= 5:  # stopped for about a quarter of a second inside a zone: dropped
                orig[addr] = tuple(w["size"])
                snapped[addr] = rect
                apply(addr, rect)
                print("clear", flush=True)
                shown, dragging, still = None, False, 0
                prev = None
                time.sleep(0.3)
        else:
            if shown:
                print("clear", flush=True)
                shown = None
            if still >= 5:
                dragging, still = False, 0


if __name__ == "__main__":
    a = sys.argv[1:]
    if not a:
        print(__doc__)
    elif a[0] == "watch":
        watch(int(a[1]) if len(a) > 1 else 12, (a[2] != "0") if len(a) > 2 else True)
    else:
        manual(a[0])
