import QtQuick
import Caelestia.Services
import qs.services

// An audio visualiser that follows the edge of the whole screen: lightning, wave, glow or bars.
Item {
    id: root

    property var levels: []
    property real phase: 0
    property real bass: 0

    property bool front: false

    visible: ExtrasState.outline && !ExtrasState.ultraPerf && front === ExtrasState.outlineFront && !(ExtrasState.vizAutoHide && ExtrasState.windowsOpen)

    Loader {
        active: root.visible
        sourceComponent: ServiceRef {
            service: Audio.cava
        }
    }

    function step(dt: real): void {
        const raw = Audio.cava.values ?? [];
        const n = 96;
        const up = 1 - Math.exp(-26 * dt), down = 1 - Math.exp(-6 * dt);
        const next = new Array(n);
        let b = 0;
        for (let i = 0; i < n; i++) {
            let v = 0;
            if (raw.length > 0) {
                const p = i / (n - 1) * (raw.length - 1);
                const a = Math.floor(p), c = Math.min(raw.length - 1, a + 1);
                v = Math.min(1, (raw[a] + (raw[c] - raw[a]) * (p - a)) * ExtrasState.outlineSensitivity);
            }
            const old = levels[i] ?? 0;
            next[i] = old + (v - old) * (v > old ? up : down);
        }
        for (let i = 0; i < 8; i++)
            b += next[i] / 8;
        bass = bass + (b - bass) * 0.3;
        levels = next;
        phase += dt * (1.5 + bass * 5);
        canvas.requestPaint();
    }

    FrameAnimation {
        running: root.visible
        onTriggered: root.step(Math.min(frameTime, 0.05))
    }

    Canvas {
        id: canvas

        anchors.fill: parent
        opacity: ExtrasState.outlineOpacity

        // point on the screen perimeter for t in 0..1 plus the inward normal
        function pt(t: real, inset: real): var {
            const w = width, h = height, P = 2 * (w + h);
            let d = ((t % 1) + 1) % 1 * P;
            if (d < w)
                return {x: d, y: inset, nx: 0, ny: 1};
            d -= w;
            if (d < h)
                return {x: w - inset, y: d, nx: -1, ny: 0};
            d -= h;
            if (d < w)
                return {x: w - d, y: h - inset, nx: 0, ny: -1};
            d -= w;
            return {x: inset, y: h - d, nx: 1, ny: 0};
        }

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const v = root.levels, n = v.length;
            if (n < 2 || width < 10)
                return;
            const a = Colours.palette.m3primary, b = Colours.palette.m3tertiary, s = Colours.palette.m3secondary;
            const rgba = (c, o) => "rgba(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + "," + Math.round(c.b * 255) + "," + o + ")";
            const th = ExtrasState.outlineThickness, style = ExtrasState.outlineStyle;
            const depth = Math.min(width, height) * 0.09;
            // levels mirror around the perimeter so the loop is seamless
            const lv = t => {
                const k = (t < 0.5 ? t * 2 : (1 - t) * 2) * (n - 1);
                const i = Math.floor(k), j = Math.min(n - 1, i + 1);
                return v[i] + (v[j] - v[i]) * (k - i);
            };
            const steps = 360;
            ctx.lineCap = "round";
            ctx.lineJoin = "round";

            if (style === "bars") {
                const bars = 140;
                ctx.lineWidth = Math.max(2, th * 1.6);
                for (let i = 0; i < bars; i++) {
                    const t = i / bars, l = lv(t), p = pt(t, th);
                    const len = 4 + l * depth * 1.4;
                    ctx.strokeStyle = rgba(l > 0.6 ? b : a, 0.35 + l * 0.65);
                    ctx.beginPath();
                    ctx.moveTo(p.x, p.y);
                    ctx.lineTo(p.x + p.nx * len, p.y + p.ny * len);
                    ctx.stroke();
                }
                return;
            }

            const path = (amp, jag) => {
                ctx.beginPath();
                for (let i = 0; i <= steps; i++) {
                    const t = i / steps, l = lv(t);
                    let off = th;
                    if (jag)
                        off += l * amp * (Math.sin(i * 1.7 + root.phase * 22) * 0.5 + 0.5 + (((i * 7919) % 13) / 13 - 0.5) * 0.9) * (i % 3 === 0 ? 1 : 0.45);
                    else
                        off += l * amp * (0.55 + 0.45 * Math.sin(t * 60 + root.phase * 4));
                    const p = pt(t, off);
                    if (i === 0)
                        ctx.moveTo(p.x, p.y);
                    else
                        ctx.lineTo(p.x, p.y);
                }
                ctx.closePath();
            };

            if (style === "glow") {
                for (let k = 3; k >= 0; k--) {
                    ctx.lineWidth = th * (1 + k * 2.6);
                    ctx.strokeStyle = rgba(k % 2 ? b : a, 0.08 + (3 - k) * 0.07 + root.bass * 0.18);
                    path(depth * 0.5, false);
                    ctx.stroke();
                }
                ctx.lineWidth = Math.max(1.5, th * 0.6);
                ctx.strokeStyle = rgba(s, 0.9);
                path(depth * 0.5, false);
                ctx.stroke();
            } else if (style === "wave") {
                ctx.lineWidth = th * 2.2;
                ctx.strokeStyle = rgba(a, 0.35);
                path(depth, false);
                ctx.stroke();
                ctx.lineWidth = th;
                ctx.strokeStyle = rgba(b, 0.95);
                path(depth, false);
                ctx.stroke();
            } else {
                // lightning: a soft halo plus a jagged bright core that crackles harder on the beat
                ctx.lineWidth = th * 4;
                ctx.strokeStyle = rgba(a, 0.12 + root.bass * 0.2);
                path(depth * 1.2, true);
                ctx.stroke();
                ctx.lineWidth = th * 1.6;
                ctx.strokeStyle = rgba(b, 0.55);
                path(depth * 1.2, true);
                ctx.stroke();
                ctx.lineWidth = Math.max(1, th * 0.55);
                ctx.strokeStyle = "rgba(255,255,255,0.9)";
                path(depth * 1.2, true);
                ctx.stroke();
            }
        }
    }
}
