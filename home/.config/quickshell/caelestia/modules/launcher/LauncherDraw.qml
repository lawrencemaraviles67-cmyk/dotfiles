import QtQuick
import qs.services

// Everything the second launcher paints around and behind its card: the outline and the music inside it.
Item {
    id: root

    required property var card
    required property var fx
    property string styleOverride: ""
    property real thickOverride: -1
    property bool inside: true
    readonly property string style: styleOverride || ExtrasState.launcherOutline
    readonly property real thick: thickOverride >= 0 ? thickOverride : ExtrasState.launcherOutlineSize
    readonly property real m: 70
    readonly property real rm: 150
    readonly property color cA: Colours.palette.m3primary
    readonly property color cB: Colours.palette.m3tertiary
    readonly property color cC: Colours.palette.m3secondary
    property string lyric: ExtrasState.lyricLine
    readonly property string vtype: ExtrasState.launcherVizType
    readonly property bool gpu: ExtrasState.launcherAuroraGpu
    readonly property bool ringGpu: style === "aurora" && gpu && ring.status !== ShaderEffect.Error
    readonly property bool innerGpu: vtype === "aurora" && gpu && innerAurora.status !== ShaderEffect.Error
    property real tm: 0

    NumberAnimation on tm {
        from: 0
        to: 100000
        duration: 100000000
        loops: Animation.Infinite
        running: root.gpu && (root.style === "aurora" || (ExtrasState.launcherViz && root.vtype === "aurora"))
    }

    // --- inside the card: lyrics and bars
    Item {
        anchors.fill: parent
        visible: root.inside && (ExtrasState.launcherLyrics || ExtrasState.launcherViz)

        ShaderEffect {
            id: innerAurora

            anchors.fill: parent
            visible: ExtrasState.launcherViz && root.vtype === "aurora" && root.gpu
            property real time: root.tm
            property real bass: root.fx.bass
            property real mid: root.fx.mid
            property real mode: 1
            property real radius: root.card.radius
            property real thick: root.thick
            property vector2d size: Qt.vector2d(width, height)
            property vector2d halfSize: Qt.vector2d(width / 2, height / 2)
            property color colA: root.cA
            property color colB: root.cB
            property color colC: root.cC
            fragmentShader: Qt.resolvedUrl("aurora.frag.qsb")
        }

        Canvas {
            id: inner

            anchors.fill: parent
            visible: ExtrasState.launcherViz && !(root.vtype === "aurora" && root.innerGpu)
            opacity: root.vtype === "bars" ? 0.55 : 0.85

            Connections {
                target: root.fx
                function onLevelsChanged(): void {
                    if (inner.visible)
                        inner.requestPaint();
                }
            }

            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const v = root.fx.levels, W = width, H = height, t = root.vtype, ph = root.fx.phase;
                if (!v || v.length < 2)
                    return;
                const rgba = (c, o) => "rgba(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + "," + Math.round(c.b * 255) + "," + o + ")";
                const lvl = x => {
                    const k = Math.max(0, Math.min(1, x)) * (v.length - 1), i = Math.floor(k), j = Math.min(v.length - 1, i + 1);
                    return v[i] + (v[j] - v[i]) * (k - i);
                };
                const r = root.card.radius;
                ctx.beginPath();
                ctx.moveTo(r, 0);
                ctx.arcTo(W, 0, W, H, r);
                ctx.arcTo(W, H, 0, H, r);
                ctx.arcTo(0, H, 0, 0, r);
                ctx.arcTo(0, 0, W, 0, r);
                ctx.closePath();
                ctx.clip();
                if (t === "wave") {
                    const cols = [root.cA, root.cB, root.cC];
                    for (let k = 2; k >= 0; k--) {
                        ctx.beginPath();
                        ctx.moveTo(0, H);
                        for (let i = 0; i <= 90; i++) {
                            const x = i / 90;
                            const y = H - 8 - (lvl(x) * H * 0.5 * (1 - k * 0.22) + (0.05 + 0.03 * Math.sin(x * 9 + ph * 2 + k * 2)) * H);
                            ctx.lineTo(x * W, y);
                        }
                        ctx.lineTo(W, H);
                        ctx.closePath();
                        const g = ctx.createLinearGradient(0, H, 0, H * 0.3);
                        g.addColorStop(0, rgba(cols[k], 0.55));
                        g.addColorStop(1, rgba(cols[k], 0));
                        ctx.fillStyle = g;
                        ctx.fill();
                        ctx.lineWidth = 2;
                        ctx.strokeStyle = rgba(cols[k], 0.8);
                        ctx.stroke();
                    }
                } else if (t === "glow") {
                    const n = 12;
                    for (let i = 0; i < n; i++) {
                        const x = (i + 0.5) / n, l = lvl(x), c = [root.cA, root.cB, root.cC][i % 3];
                        const rad = 50 + l * H * 0.5;
                        const cy = H * (1.0 - l * 0.3);
                        const g = ctx.createRadialGradient(x * W, cy, 0, x * W, cy, rad);
                        g.addColorStop(0, rgba(c, 0.15 + l * 0.65));
                        g.addColorStop(1, rgba(c, 0));
                        ctx.fillStyle = g;
                        ctx.fillRect(x * W - rad, cy - rad, rad * 2, rad * 2);
                    }
                } else if (t === "aurora") {
                    // fallback when the shader can't load
                    for (let k = 0; k < 2; k++) {
                        ctx.beginPath();
                        ctx.moveTo(0, H);
                        for (let i = 0; i <= 90; i++) {
                            const x = i / 90;
                            ctx.lineTo(x * W, H * (1 - (0.22 + root.fx.bass * 0.4 + lvl(x) * 0.3) + 0.06 * Math.sin(x * 7 + ph * 1.6 + k * 2)));
                        }
                        ctx.lineTo(W, H);
                        ctx.closePath();
                        const g = ctx.createLinearGradient(0, 0, 0, H);
                        g.addColorStop(0, rgba(k ? root.cC : root.cB, 0));
                        g.addColorStop(0.5, rgba(k ? root.cB : root.cA, 0.35));
                        g.addColorStop(1, rgba(k ? root.cA : root.cC, 0.5));
                        ctx.fillStyle = g;
                        ctx.fill();
                    }
                } else {
                    const n = 40;
                    const slot = (W - 40) / n, bw = slot * 0.6;
                    const g = ctx.createLinearGradient(0, H, 0, H * 0.35);
                    g.addColorStop(0, rgba(root.cA, 0.75));
                    g.addColorStop(1, rgba(root.cB, 0));
                    ctx.fillStyle = g;
                    for (let i = 0; i < n; i++) {
                        const h = Math.max(3, v[Math.floor(i / n * v.length)] * H * 0.5);
                        ctx.fillRect(20 + i * slot + (slot - bw) / 2, H - 10 - h, bw, h);
                    }
                }
            }
        }

        Text {
            anchors.centerIn: parent
            width: parent.width - 60
            visible: ExtrasState.launcherLyrics
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            maximumLineCount: 3
            elide: Text.ElideRight
            text: root.lyric
            color: Colours.palette.m3onSurface
            opacity: 0.1 + root.fx.bass * 0.12
            font.pixelSize: 40
            font.bold: true
            scale: 1 + root.fx.bass * 0.05
        }
    }

    // --- outline around the card
    ShaderEffect {
        id: ring

        anchors.fill: parent
        anchors.margins: -root.rm
        visible: root.style === "aurora" && root.gpu
        property real time: root.tm
        property real bass: root.fx.bass
        property real mid: root.fx.mid
        property real mode: 0
        property real radius: root.card.radius
        property real thick: root.thick
        property vector2d size: Qt.vector2d(width, height)
        property vector2d halfSize: Qt.vector2d(root.card.width / 2, root.card.height / 2)
        property color colA: root.cA
        property color colB: root.cB
        property color colC: root.cC
        fragmentShader: Qt.resolvedUrl("aurora.frag.qsb")
    }

    Canvas {
        id: outline

        anchors.fill: parent
        anchors.margins: -root.m
        visible: root.style !== "off" && !root.ringGpu

        Connections {
            target: root.fx
            function onPhaseChanged(): void {
                if (outline.visible)
                    outline.requestPaint();
            }
        }

        function pt(t: real, off: real): var {
            const w = width - 2 * root.m, h = height - 2 * root.m, P = 2 * (w + h);
            let d = ((t % 1) + 1) % 1 * P;
            const x0 = root.m, y0 = root.m;
            if (d < w)
                return {x: x0 + d, y: y0 - off, nx: 0, ny: -1};
            d -= w;
            if (d < h)
                return {x: x0 + w + off, y: y0 + d, nx: 1, ny: 0};
            d -= h;
            if (d < w)
                return {x: x0 + w - d, y: y0 + h + off, nx: 0, ny: 1};
            d -= w;
            return {x: x0 - off, y: y0 + h - d, nx: -1, ny: 0};
        }

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const v = root.fx.levels, bass = root.fx.bass, ph = root.fx.phase;
            if (!v || v.length < 2)
                return;
            const rgba = (c, o) => "rgba(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + "," + Math.round(c.b * 255) + "," + o + ")";
            const th = root.thick, style = root.style, m = root.m;
            const w = width - 2 * m, h = height - 2 * m, r = root.card.radius;
            const lv = t => {
                const k = (t < 0.5 ? t * 2 : (1 - t) * 2) * (v.length - 1), i = Math.floor(k), j = Math.min(v.length - 1, i + 1);
                return v[i] + (v[j] - v[i]) * (k - i);
            };
            const rr = (grow) => {
                const x = m - grow, y = m - grow, ww = w + 2 * grow, hh = h + 2 * grow, q = r + grow;
                ctx.beginPath();
                ctx.moveTo(x + q, y);
                ctx.arcTo(x + ww, y, x + ww, y + hh, q);
                ctx.arcTo(x + ww, y + hh, x, y + hh, q);
                ctx.arcTo(x, y + hh, x, y, q);
                ctx.arcTo(x, y, x + ww, y, q);
                ctx.closePath();
            };
            ctx.lineCap = "round";
            ctx.lineJoin = "round";
            if (style === "aurora") {
                const g = ctx.createConicalGradient(width / 2, height / 2, ph);
                g.addColorStop(0, rgba(root.cA, 1));
                g.addColorStop(0.33, rgba(root.cB, 1));
                g.addColorStop(0.66, rgba(root.cC, 1));
                g.addColorStop(1, rgba(root.cA, 1));
                ctx.strokeStyle = g;
                for (let k = 3; k >= 0; k--) {
                    ctx.globalAlpha = k === 0 ? 1 : 0.1 + bass * 0.15;
                    ctx.lineWidth = th * (1 + k * 2.4);
                    rr(th / 2 + 1);
                    ctx.stroke();
                }
            } else if (style === "glow") {
                for (let k = 4; k >= 0; k--) {
                    ctx.lineWidth = th * (1 + k * 2.2);
                    ctx.strokeStyle = rgba(k % 2 ? root.cB : root.cA, k === 0 ? 0.95 : 0.07 + bass * 0.16);
                    rr(th / 2 + 1);
                    ctx.stroke();
                }
            } else if (style === "wave") {
                ctx.beginPath();
                const steps = 300;
                for (let i = 0; i <= steps; i++) {
                    const t = i / steps, l = lv(t);
                    const p = pt(t, th + 3 + l * 30 * (0.5 + 0.5 * Math.sin(t * 70 + ph * 5)) + bass * 6);
                    if (i === 0)
                        ctx.moveTo(p.x, p.y);
                    else
                        ctx.lineTo(p.x, p.y);
                }
                ctx.closePath();
                ctx.lineWidth = th * 2.2;
                ctx.strokeStyle = rgba(root.cA, 0.3);
                ctx.stroke();
                ctx.lineWidth = th;
                ctx.strokeStyle = rgba(root.cB, 0.95);
                ctx.stroke();
            } else {
                const nb = 110;
                ctx.lineWidth = Math.max(2, th * 1.5);
                for (let i = 0; i < nb; i++) {
                    const t = i / nb, l = lv(t), p = pt(t, 4);
                    const len = 3 + l * 36;
                    ctx.strokeStyle = rgba(l > 0.55 ? root.cB : root.cA, 0.4 + l * 0.6);
                    ctx.beginPath();
                    ctx.moveTo(p.x, p.y);
                    ctx.lineTo(p.x + p.nx * len, p.y + p.ny * len);
                    ctx.stroke();
                }
            }
        }
    }
}
