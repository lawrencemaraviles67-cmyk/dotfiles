import QtQuick
import Quickshell
import qs.services

// Listener: a cube that spins while nobody's singing and rolls to each word as it's sung.
// Lives inside Lyrics.qml and reads its lines and timing.
Item {
    id: root

    required property Item lyr

    readonly property real size: ExtrasState.listenerSize
    property string word: ""
    property string wordKey: ""
    property var faces: ["", "", "", ""]
    property int turn: 0
    property int seenLine: -1
    property real seenAt: 0

    property real morph: 0
    property real boxW: size * 0.8
    property real targetW: size
    property real roll: 0
    property real yaw: 0.6
    property real tumble: 0.45

    anchors.fill: parent
    visible: ExtrasState.listener && lyr.player !== null
    z: 4

    function split(text: string): var {
        const w = text.trim().split(/\s+/).filter(x => x);
        if (w.length === 1 && /[\u3040-\u9fff\uac00-\ud7af]/.test(w[0]))
            return Array.from(w[0]);
        return w;
    }

    // Lyrics are timed per line; words are spread over the line by their length
    function wordAt(t: real): var {
        const i = lyr.currentLine;
        const lines = lyr.lines;
        if (i < 0 || i >= lines.length)
            return null;
        const ws = split(lines[i]);
        if (ws.length === 0 || ws.every(w => /^[♪♫.…-]+$/.test(w)))
            return null;

        let start, end;
        const timed = lyr.useLrclib ? lyr.lrcLines : null;
        if (timed && timed[i]) {
            start = timed[i].time;
            end = i + 1 < timed.length ? timed[i + 1].time : start + 6;
        } else {
            if (seenLine !== i || t < seenAt) {
                seenLine = i;
                seenAt = t;
            }
            start = seenAt;
            end = start + ws.length * 0.45 + 0.5;
        }

        const weights = ws.map(w => w.length + 2);
        const total = weights.reduce((a, b) => a + b, 0);
        const sing = Math.max(0.3, Math.min((end - start) * 0.92, total * 0.11 + 0.3));
        const elapsed = t - start;
        if (elapsed < 0 || elapsed > sing + 1.2)
            return null;
        let acc = 0, n = 0;
        for (; n < ws.length - 1; n++) {
            acc += weights[n];
            if (elapsed < acc / total * sing)
                break;
        }
        return { text: ws[n], key: i + ":" + n };
    }

    function show(hit: var): void {
        if (!hit) {
            word = "";
            wordKey = "";
            return;
        }
        if (hit.key === wordKey)
            return;
        wordKey = hit.key;
        word = hit.text;
        turn++;
        const f = faces.slice();
        f[turn & 3] = word;
        faces = f;
        metrics.text = word;
        targetW = Math.min(root.width * 0.8, Math.max(size * 0.62, metrics.advanceWidth + size * 0.5));
    }

    function step(dt: real): void {
        const p = lyr.player;
        show(p && p.isPlaying ? wordAt((p.position ?? 0) + lyr.lyricLead * 0.6) : null);

        const ease = k => 1 - Math.exp(-k * dt);
        const on = word !== "";
        morph += ((on ? 1 : 0) - morph) * ease(7);
        boxW += ((on ? targetW : size * 0.8) - boxW) * ease(12);
        roll += (-turn * Math.PI / 2 - roll) * ease(15);
        if (on) {
            const turnFull = 2 * Math.PI;
            yaw += (Math.round(yaw / turnFull) * turnFull - yaw) * ease(8);
            tumble += (Math.round(tumble / turnFull) * turnFull - tumble) * ease(8);
        } else {
            yaw += dt * 0.9;
            tumble += dt * 0.55;
        }
        canvas.requestPaint();
    }

    FontLoader {
        id: face

        source: Quickshell.shellPath("assets/google-sans-flex/GoogleSansFlex-VariableFont_GRAD,ROND,opsz,slnt,wdth,wght.ttf")
    }

    TextMetrics {
        id: metrics

        font.family: face.status === FontLoader.Ready ? face.name : "sans-serif"
        font.pixelSize: Math.round(root.size * 0.3)
        font.weight: 600
    }

    FrameAnimation {
        running: root.visible
        onTriggered: root.step(Math.min(frameTime, 0.05))
    }

    Canvas {
        id: canvas

        width: Math.max(root.size * 2.2, root.boxW + root.size)
        height: root.size * 2.2
        x: root.size * 0.9 + (root.width - root.size * 1.8) * ExtrasState.listenerX - width / 2
        y: root.size * 0.9 + (root.height - root.size * 1.8) * ExtrasState.listenerY - height / 2

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const h = root.size * (0.8 - 0.22 * root.morph) / 2;
            const w = root.boxW / 2;
            const cam = root.size * 7;
            const pitch = root.roll + root.tumble;
            const cp = Math.cos(pitch), sp = Math.sin(pitch), cy = Math.cos(root.yaw), sy = Math.sin(root.yaw);
            const rot = v => {
                const y = v[1] * cp - v[2] * sp, z = v[1] * sp + v[2] * cp;
                return [v[0] * cy + z * sy, y, -v[0] * sy + z * cy];
            };
            const proj = v => {
                const k = cam / (cam - v[2]);
                return [width / 2 + v[0] * k, height / 2 - v[1] * k];
            };
            const list = [];
            for (let f = 0; f < 4; f++) {
                const a = f * Math.PI / 2;
                list.push({ n: [0, -Math.sin(a), Math.cos(a)], u: [0, Math.cos(a), Math.sin(a)], r: [1, 0, 0], du: h, dr: w, dn: h, text: root.faces[f] });
            }
            list.push({ n: [1, 0, 0], u: [0, 1, 0], r: [0, 0, -1], du: h, dr: h, dn: w, text: "" });
            list.push({ n: [-1, 0, 0], u: [0, 1, 0], r: [0, 0, 1], du: h, dr: h, dn: w, text: "" });

            const base = Colours.palette.m3primary;
            for (const s of list) {
                const n = rot(s.n);
                const c = [n[0] * s.dn, n[1] * s.dn, n[2] * s.dn];
                if (n[0] * -c[0] + n[1] * -c[1] + n[2] * (cam - c[2]) <= 0)
                    continue; // facing away
                const u = rot(s.u), r = rot(s.r);
                const at = (x, y) => proj([c[0] + r[0] * x + u[0] * y, c[1] + r[1] * x + u[1] * y, c[2] + r[2] * x + u[2] * y]);
                const q = [at(-s.dr, -s.du), at(s.dr, -s.du), at(s.dr, s.du), at(-s.dr, s.du)];
                const light = Math.max(0, n[0] * -0.35 + n[1] * 0.45 + n[2] * 0.82);
                ctx.beginPath();
                ctx.moveTo(q[0][0], q[0][1]);
                for (let i = 1; i < 4; i++)
                    ctx.lineTo(q[i][0], q[i][1]);
                ctx.closePath();
                ctx.fillStyle = Qt.darker(base, 1 + (1 - light) * 1.3).toString();
                ctx.strokeStyle = ctx.fillStyle;
                ctx.lineJoin = "round";
                ctx.lineWidth = root.size * 0.05;
                ctx.fill();
                ctx.stroke();

                if (s.text && root.morph > 0.05) {
                    const o = at(0, 0), ex = at(1, 0), ey = at(0, -1);
                    ctx.save();
                    ctx.setTransform(ex[0] - o[0], ex[1] - o[1], ey[0] - o[0], ey[1] - o[1], o[0], o[1]);
                    let px = metrics.font.pixelSize;
                    ctx.font = "600 " + px + "px '" + metrics.font.family + "'";
                    const tw = ctx.measureText(s.text).width, room = s.dr * 2 - root.size * 0.2;
                    if (tw > room && tw > 0) {
                        px = Math.max(8, Math.floor(px * room / tw));
                        ctx.font = "600 " + px + "px '" + metrics.font.family + "'";
                    }
                    ctx.globalAlpha = Math.min(1, root.morph * 1.3);
                    ctx.fillStyle = Colours.palette.m3onPrimary.toString();
                    ctx.textAlign = "center";
                    ctx.textBaseline = "middle";
                    ctx.fillText(s.text, 0, 0);
                    ctx.restore();
                }
            }
        }
    }
}
