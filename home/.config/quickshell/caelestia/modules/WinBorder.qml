pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.launcher

// A spinning gradient border on the focused window (Hyprland draws it, so it is on every window you focus).
// The gradient turns faster with the music, can pulse thicker and can glow. Like borders3.lua, but driven from here.
Scope {
    id: root

    readonly property bool lua: Hypr.usingLua
    readonly property bool on: ExtrasState.bdr && !ExtrasState.ultraPerf
    property bool touched: false
    property var orig: null
    property real angle: 0
    property real hue: 0
    property int sentThick: -1
    property string sentGlow: ""

    function send(cmds: var): void {
        Hypr.extras.batchMessage(cmds);
    }

    function hex(c: color): string {
        const h = x => (256 + Math.round(Math.max(0, Math.min(1, x)) * 255)).toString(16).slice(1);
        return h(c.r) + h(c.g) + h(c.b);
    }

    function colours(lv: real): var {
        const p = Colours.palette;
        switch (ExtrasState.bdrColour) {
        case "rainbow":
            return [0, 1 / 3, 2 / 3, 1].map(o => hex(Qt.hsla((hue + o) % 1, 0.9, 0.6, 1)));
        case "primary":
            return [hex(p.m3primary), hex(p.m3primaryContainer), hex(p.m3primary)];
        case "tertiary":
            return [hex(p.m3tertiary), hex(p.m3tertiaryContainer), hex(p.m3tertiary)];
        default:
            return [hex(p.m3primary), hex(p.m3tertiary), hex(p.m3secondary), hex(p.m3primary)];
        }
    }

    function setBorder(cols: var, ang: real, thick: int): void {
        const a = Math.round(ang) % 360;
        if (lua) {
            send([`eval hl.config({ general = { border_size = ${thick}, col = { active_border = { colors = { ${cols.map(c => `'#${c}'`).join(", ")} }, angle = ${a} } } } })`]);
        } else {
            send([`keyword general:border_size ${thick}`, `keyword general:col.active_border ${cols.map(c => "rgba(" + c + "ff)").join(" ")} ${a}deg`]);
        }
    }

    function setGlow(on: bool, range: int, col: string): void {
        const key = `${on}${range}${col}`;
        if (key === sentGlow)
            return;
        sentGlow = key;
        if (lua)
            send([`eval hl.config({ decoration = { glow = { enabled = ${on}, range = ${range}, color = "rgba(${col}ff)" } } })`]);
        else
            send([`keyword decoration:glow:enabled ${on ? 1 : 0}`, `keyword decoration:glow:range ${range}`, `keyword decoration:glow:color rgba(${col}ff)`]);
    }

    function tick(dt: real): void {
        const a = audio;
        const lv = Math.min(1, ExtrasState.bdrSource === "beat" ? a.beat * 1.2 : ExtrasState.bdrSource === "all" ? a.avg * 4 : a.bass * 1.5);
        angle = (angle + dt * ExtrasState.bdrSpeed * (1 + ExtrasState.bdrReact * lv)) % 360;
        hue = (hue + dt * 0.05 * (1 + ExtrasState.bdrReact * lv)) % 1;
        const thick = Math.round(ExtrasState.bdrThick + ExtrasState.bdrPulse * lv);
        const cols = colours(lv);
        setBorder(cols, angle, Math.max(1, thick));
        if (ExtrasState.bdrGlow)
            setGlow(true, Math.round(ExtrasState.bdrGlowRange * (0.4 + 0.6 * lv)), cols[0]);
    }

    function start(): void {
        if (!touched) {
            touched = true;
            reader.running = true;
        }
    }

    function stop(): void {
        if (!touched)
            return;
        touched = false;
        sentGlow = "";
        const o = orig;
        if (o && o.cols.length) {
            setBorder(o.cols, o.angle, o.size);
            if (o.glow !== null)
                setGlow(o.glow, 10, "ffffff");
            sentGlow = "";
        } else {
            send(["reload"]);
        }
    }

    onOnChanged: on ? start() : stop()
    Component.onCompleted: if (on)
        start()
    Component.onDestruction: stop()

    LauncherAudio {
        id: audio

        active: root.on
    }

    // a time based timer, so the speed is the same at any update rate
    property real last: 0
    Timer {
        running: root.on
        repeat: true
        interval: ExtrasState.bdrRate
        onTriggered: {
            const now = Date.now();
            const dt = root.last ? Math.min(0.2, (now - root.last) / 1000) : interval / 1000;
            root.last = now;
            root.tick(dt);
        }
    }

    // remembers your own border, so turning this off puts it back
    Process {
        id: reader

        command: ["sh", "-c", "hyprctl -j getoption general:border_size | tr -d '\\n'; echo; hyprctl -j getoption general:col.active_border | tr -d '\\n'; echo; hyprctl -j getoption decoration:glow:enabled 2>/dev/null | tr -d '\\n'; echo"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const l = text.split("\n");
                    const size = JSON.parse(l[0]).int;
                    const j = JSON.parse(l[1]);
                    // "ffd8f2ff 332930ff 90deg"
                    const parts = (j.custom ?? "").trim().split(/\s+/);
                    const cols = parts.filter(x => /^[0-9a-f]{8}$/i.test(x)).map(x => x.slice(0, 6));
                    const deg = parts.find(x => /deg$/.test(x));
                    let glow = null;
                    try {
                        glow = JSON.parse(l[2]).int !== 0;
                    } catch (e) {}
                    root.orig = {size: size, cols: cols, angle: deg ? parseInt(deg) : 0, glow: glow};
                } catch (e) {
                    root.orig = null;
                }
            }
        }
    }
}
