pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.launcher

// Every window's shadow follows the music: the shadow grows with the bass or the beat and takes a colour from the shell.
// It drives Hyprland's own shadow settings (decoration.shadow), so it applies to all windows at once.
Scope {
    id: root

    readonly property bool lua: Hypr.usingLua
    readonly property bool on: ExtrasState.wsv && !ExtrasState.windowShadowOff && !ExtrasState.ultraPerf
    property bool touched: false
    property var orig: null
    property int sentRange: -1
    property string sentCol: ""
    property real hue: 0

    function send(cmds: var): void {
        Hypr.extras.batchMessage(cmds);
    }

    function hex2(x: real): string {
        return (256 + Math.max(0, Math.min(255, Math.round(x * 255)))).toString(16).slice(1);
    }

    function rgba(c: color, a: real): string {
        return hex2(c.r) + hex2(c.g) + hex2(c.b) + hex2(a);
    }

    // range in pixels, render_power, colours as rrggbbaa text, and whether shadows are on
    function setShadow(range: int, power: int, col: string, inactive: string, enabled: bool): void {
        const cmds = [];
        if (lua) {
            let s = `enabled = ${enabled}, range = ${range}, render_power = ${power}, color = "rgba(${col})"`;
            if (inactive)
                s += `, color_inactive = "rgba(${inactive})"`;
            cmds.push(`eval hl.config({ decoration = { shadow = { ${s} } } })`);
        } else {
            cmds.push(`keyword decoration:shadow:enabled ${enabled ? 1 : 0}`, `keyword decoration:shadow:range ${range}`, `keyword decoration:shadow:render_power ${power}`, `keyword decoration:shadow:color rgba(${col})`);
            if (inactive)
                cmds.push(`keyword decoration:shadow:color_inactive rgba(${inactive})`);
        }
        send(cmds);
    }

    function pickColour(lv: real): color {
        const s = ExtrasState.wsvColour;
        if (s === "secondary")
            return Colours.palette.m3secondary;
        if (s === "tertiary")
            return Colours.palette.m3tertiary;
        if (s === "mix")
            return Qt.tint(Colours.palette.m3primary, Qt.rgba(Colours.palette.m3tertiary.r, Colours.palette.m3tertiary.g, Colours.palette.m3tertiary.b, lv));
        if (s === "rainbow")
            return Qt.hsla(hue, 0.9, 0.6, 1);
        return Colours.palette.m3primary;
    }

    function tick(): void {
        const lv = Math.min(1, ExtrasState.wsvSource === "beat" ? audio.beat * 1.2 : ExtrasState.wsvSource === "all" ? audio.avg * 4 : audio.bass * ExtrasState.wsvSens);
        hue = (hue + 0.004 + lv * 0.02) % 1;
        const range = Math.round(ExtrasState.wsvRange + ExtrasState.wsvBoost * Math.pow(lv, 1.2));
        const c = pickColour(lv);
        const col = rgba(c, ExtrasState.wsvAlpha * (0.45 + 0.55 * lv));
        const dim = ExtrasState.wsvInactive ? rgba(c, ExtrasState.wsvAlpha * 0.25) : "";
        if (range === sentRange && col === sentCol)
            return;
        sentRange = range;
        sentCol = col;
        setShadow(range, ExtrasState.wsvPower, col, dim, true);
    }

    function start(): void {
        // remember how the shadows were set, so turning this off puts them back
        if (!touched) {
            touched = true;
            reader.running = true;
        }
    }

    function stop(): void {
        if (!touched)
            return;
        touched = false;
        sentRange = -1;
        sentCol = "";
        const o = orig;
        if (o)
            setShadow(o.range, o.power, o.col, o.inactive, o.enabled);
        else
            send(["reload"]);
    }

    onOnChanged: on ? start() : stop()
    Component.onCompleted: if (on)
        start()
    Component.onDestruction: stop()

    LauncherAudio {
        id: audio

        active: root.on
    }

    Timer {
        running: root.on
        repeat: true
        interval: ExtrasState.wsvRate
        onTriggered: root.tick()
    }

    // reads range, render_power, the colours and the on/off state from Hyprland
    Process {
        id: reader

        command: ["sh", "-c", "for o in range render_power color color_inactive enabled; do hyprctl -j getoption decoration:shadow:$o | tr -d '\\n'; echo; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const r = text.trim().split("\n").map(l => JSON.parse(l));
                    const hexc = j => {
                        const v = (j.custom !== undefined ? parseInt(j.custom, 16) : j.int) >>> 0;
                        return root.hex2(((v >> 16) & 255) / 255) + root.hex2(((v >> 8) & 255) / 255) + root.hex2((v & 255) / 255) + root.hex2(((v >>> 24) & 255) / 255);
                    };
                    root.orig = {range: r[0].int, power: r[1].int, col: hexc(r[2]), inactive: hexc(r[3]), enabled: r[4].int !== 0};
                } catch (e) {
                    root.orig = null;
                }
            }
        }
    }
}
