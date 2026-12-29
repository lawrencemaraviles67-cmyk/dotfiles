import QtQuick
import QtQuick.Effects
import Caelestia.Components
import Caelestia.Config
import Caelestia.Services
import qs.services

// Desktop audio visualiser: bars, wave or glow, on any screen edge.
// Drawn once along the bottom, then flipped or rotated onto the chosen edge.
Item {
    id: root

    readonly property string side: ExtrasState.vizSide
    readonly property bool vertical: side === "left" || side === "right"
    readonly property real thick: Math.round((vertical ? width : height) * ExtrasState.vizSize)
    property var levels: []

    property bool front: false

    visible: ExtrasState.viz && front === ExtrasState.vizFront && !ExtrasState.ultraPerf && !(ExtrasState.vizAutoHide && ExtrasState.windowsOpen)

    Loader {
        active: root.visible
        sourceComponent: ServiceRef {
            service: Audio.cava
        }
    }

    function step(dt: real): void {
        const raw = Audio.cava.values ?? [];
        const n = ["bars", "levels", "dots"].includes(ExtrasState.vizType) ? Math.round(ExtrasState.vizBars) : ExtrasState.vizType === "wave" ? 48 : 14;
        const up = 1 - Math.exp(-28 * dt), down = 1 - Math.exp(-7 * dt);
        const next = new Array(n);
        for (let i = 0; i < n; i++) {
            let v = 0;
            if (raw.length > 0) {
                const p = i / Math.max(1, n - 1) * (raw.length - 1);
                const a = Math.floor(p), b = Math.min(raw.length - 1, a + 1);
                v = Math.min(1, (raw[a] + (raw[b] - raw[a]) * (p - a)) * ExtrasState.vizSensitivity);
            }
            const old = levels[i] ?? 0;
            next[i] = old + (v - old) * (v > old ? up : down);
        }
        levels = next;
        canvas.requestPaint();
    }

    FrameAnimation {
        running: root.visible
        onTriggered: root.step(Math.min(frameTime, 0.05))
    }

    // Caelestia's own visualiser (the bars component the built-in background visualiser uses), on any edge
    Item {
        id: own

        visible: ExtrasState.vizType === "caelestia"
        width: root.vertical ? root.height : root.width
        height: Math.max(1, root.thick)
        x: root.side === "left" ? (height - width) / 2 : root.side === "right" ? root.width - (height + width) / 2 : 0
        y: root.vertical ? (root.height - height) / 2 : root.side === "top" ? 0 : root.height - height
        rotation: root.side === "left" ? 90 : root.side === "right" ? -90 : 0
        opacity: ExtrasState.vizOpacity
        transform: Scale {
            origin.y: own.height / 2
            yScale: root.side === "top" ? -1 : 1
        }

        VisualiserBars {
            id: ownBars

            anchors.fill: parent
            values: Audio.cava.values
            primaryColor: Qt.alpha(Colours.palette.m3primary, 0.7)
            secondaryColor: Qt.alpha(Colours.palette.m3inversePrimary, 0.7)
            rounding: Tokens.rounding.medium
            spacing: Tokens.spacing.extraSmall
            animationDuration: Tokens.anim.durations.normal
        }

        FrameAnimation {
            running: own.visible && !ownBars.settled
            onTriggered: ownBars.advance(frameTime)
        }
    }

    // shapes glow: the picture blurred and laid under itself, so every shape gets a soft halo in its own colour
    Repeater {
        model: ExtrasState.vizNeon && ExtrasState.vizType !== "caelestia" ? 2 : 0

        MultiEffect {
            id: halo

            required property int index

            source: canvas
            x: canvas.x
            y: canvas.y
            width: canvas.width
            height: canvas.height
            rotation: canvas.rotation
            opacity: Math.min(1, (index === 0 ? 0.6 : 0.7) * Number(ExtrasState.vizNeonAmt)) * ExtrasState.vizOpacity
            blurEnabled: true
            blurMax: index === 0 ? 48 : 20
            blur: index === 0 ? 1.0 : 0.5
            brightness: index === 0 ? 0.2 : 0.12
            transform: Scale {
                origin.y: halo.height / 2
                yScale: root.side === "top" ? -1 : 1
            }
        }
    }

    Canvas {
        id: canvas

        visible: ExtrasState.vizType !== "caelestia"

        width: root.vertical ? root.height : root.width
        height: Math.max(1, root.thick)
        x: root.side === "left" ? (height - width) / 2 : root.side === "right" ? root.width - (height + width) / 2 : 0
        y: root.vertical ? (root.height - height) / 2 : root.side === "top" ? 0 : root.height - height
        rotation: root.side === "left" ? 90 : root.side === "right" ? -90 : 0
        opacity: ExtrasState.vizOpacity
        transform: Scale {
            origin.y: canvas.height / 2
            yScale: root.side === "top" ? -1 : 1
        }

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const v = root.levels, n = v.length, w = width, h = height;
            if (n < 2)
                return;
            const a = Colours.palette.m3primary, b = Colours.palette.m3tertiary;
            const rgba = (c, o) => "rgba(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + "," + Math.round(c.b * 255) + "," + o + ")";
            const type = ExtrasState.vizType;

            if (type === "bars") {
                const slot = w / n, bw = slot * 0.62, r = bw / 2;
                const g = ctx.createLinearGradient(0, h, 0, 0);
                g.addColorStop(0, rgba(a, 1));
                g.addColorStop(1, rgba(b, 1));
                ctx.fillStyle = g;
                for (let i = 0; i < n; i++) {
                    const bh = Math.max(bw * 0.5, v[i] * h), x = i * slot + (slot - bw) / 2, t = Math.min(r, bh);
                    ctx.beginPath();
                    ctx.moveTo(x, h);
                    ctx.lineTo(x, h - bh + t);
                    ctx.quadraticCurveTo(x, h - bh, x + r, h - bh);
                    ctx.quadraticCurveTo(x + bw, h - bh, x + bw, h - bh + t);
                    ctx.lineTo(x + bw, h);
                    ctx.closePath();
                    ctx.fill();
                }
            } else if (type === "levels" || type === "dots") {
                const S = Math.max(3, Math.min(40, Math.round(ExtrasState.vizSegs)));
                const slot = w / n;
                const lerp = (t) => {
                    const o = (k) => a[k] + (b[k] - a[k]) * t;
                    return "rgba(" + Math.round(o("r") * 255) + "," + Math.round(o("g") * 255) + "," + Math.round(o("b") * 255) + ",";
                };
                for (let i = 0; i < n; i++) {
                    const lit = Math.ceil(Math.min(1, v[i]) * S - 0.001);
                    for (let j = 0; j < S; j++) {
                        ctx.fillStyle = lerp(j / S) + (j < lit ? 1 : 0.07) + ")";
                        if (type === "dots") {
                            const pitch = h / S, r = Math.max(1, Math.min(slot, pitch) * 0.36);
                            ctx.beginPath();
                            ctx.arc((i + 0.5) * slot, h - (j + 0.5) * pitch, r, 0, 6.2832);
                            ctx.fill();
                        } else {
                            const sg = 2, bh = Math.max(1, (h - sg * (S - 1)) / S), bw = slot * 0.7;
                            const x = i * slot + (slot - bw) / 2, y = h - (j + 1) * bh - j * sg, rr = Math.min(3, bh / 2);
                            ctx.beginPath();
                            ctx.moveTo(x + rr, y);
                            ctx.lineTo(x + bw - rr, y);
                            ctx.quadraticCurveTo(x + bw, y, x + bw, y + rr);
                            ctx.lineTo(x + bw, y + bh - rr);
                            ctx.quadraticCurveTo(x + bw, y + bh, x + bw - rr, y + bh);
                            ctx.lineTo(x + rr, y + bh);
                            ctx.quadraticCurveTo(x, y + bh, x, y + bh - rr);
                            ctx.lineTo(x, y + rr);
                            ctx.quadraticCurveTo(x, y, x + rr, y);
                            ctx.closePath();
                            ctx.fill();
                        }
                    }
                }
            } else if (type === "wave") {
                const pt = i => [i / (n - 1) * w, h - 3 - v[i] * (h - 6)];
                const trace = () => {
                    ctx.lineTo(pt(0)[0], pt(0)[1]);
                    for (let i = 1; i < n; i++) {
                        const p = pt(i - 1), q = pt(i), m = (p[0] + q[0]) / 2;
                        ctx.bezierCurveTo(m, p[1], m, q[1], q[0], q[1]);
                    }
                };
                const g = ctx.createLinearGradient(0, h, 0, 0);
                g.addColorStop(0, rgba(a, 0.15));
                g.addColorStop(1, rgba(b, 0.75));
                ctx.beginPath();
                ctx.moveTo(0, h);
                trace();
                ctx.lineTo(w, h);
                ctx.closePath();
                ctx.fillStyle = g;
                ctx.fill();
                ctx.beginPath();
                ctx.moveTo(pt(0)[0], pt(0)[1]);
                trace();
                ctx.strokeStyle = rgba(a, 1);
                ctx.lineWidth = 3;
                ctx.lineJoin = "round";
                ctx.stroke();
            } else {
                const rx = w / n * 1.7;
                for (let i = 0; i < n; i++) {
                    const ry = h * (0.22 + 0.78 * v[i]), c = i % 2 ? b : a;
                    ctx.save();
                    ctx.translate((i + 0.5) / n * w, h);
                    ctx.scale(rx, ry);
                    const g = ctx.createRadialGradient(0, 0, 0, 0, 0, 1);
                    g.addColorStop(0, rgba(c, 0.18 + 0.72 * v[i]));
                    g.addColorStop(0.55, rgba(c, 0.07 + 0.25 * v[i]));
                    g.addColorStop(1, rgba(c, 0));
                    ctx.fillStyle = g;
                    ctx.fillRect(-1, -1, 2, 1);
                    ctx.restore();
                }
            }
        }
    }
}
