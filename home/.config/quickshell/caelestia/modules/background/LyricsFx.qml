import QtQuick
import Quickshell
import Caelestia.Services
import qs.services

// Lyrics effects: audio-reactive text glow, a spinning Material-style shape that turns into each word
// (or sweeps along the line), and a Caelestia visualiser under the lyrics. Lives inside Lyrics.qml.
Item {
    id: root

    required property Item lyr
    required property Item stage

    readonly property string mode: ExtrasState.shapeMode
    readonly property real size: ExtrasState.shapeSize
    readonly property var kinds: ["square", "circle", "cookie", "flower", "clover", "burst"]
    readonly property var tones: ["m3primary", "m3tertiary", "m3secondary"]

    property real level: 0
    property var bars: []
    property string word: ""
    property string wordKey: ""
    property string shownWord: ""
    property string kind: "square"
    property string tone: "m3primary"
    property real spin: 0
    property real pop: 1
    property real morph: 0
    property real sweep: 0
    property real sweepTarget: 0
    property real textX: 0
    property real textOpacity: 1
    property real textScale: 1
    property real glitch: 0
    property int seenLine: -1
    property real seenAt: 0

    anchors.fill: parent
    z: 3

    Loader {
        active: ExtrasState.lyrics && (ExtrasState.lyricsGlow || ExtrasState.lyricsViz || root.mode !== "off")

        sourceComponent: ServiceRef {
            service: Audio.cava
        }
    }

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
        return { text: ws[n], key: i + ":" + n, progress: Math.max(0, Math.min(1, elapsed / sing)) };
    }

    function hash(s: string): int {
        let h = 7;
        for (let i = 0; i < s.length; i++)
            h = (h * 31 + s.charCodeAt(i)) % 100003;
        return h;
    }

    function choose(key: string): void {
        const h = hash(key + Math.random());
        kind = ExtrasState.shapeKind === "random" ? kinds[h % kinds.length] : ExtrasState.shapeKind;
        tone = ExtrasState.shapeRandomColour ? tones[(h >> 3) % tones.length] : "m3primary";
    }

    function change(hit: var): void {
        word = hit ? hit.text : "";
        if (!hit)
            return;
        choose(hit.key);
        pop = 0.6;
        const anim = ExtrasState.shapeWordAnim;
        if (anim === "fade")
            fadeSwap.restart();
        else if (anim === "glitch")
            glitchSwap.restart();
        else if (anim === "collapse")
            collapseSwap.restart();
        else
            slideSwap.restart();
    }

    SequentialAnimation {
        id: slideSwap

        NumberAnimation { target: root; property: "textX"; to: -26; duration: 90; easing.type: Easing.InCubic }
        ParallelAnimation {
            NumberAnimation { target: root; property: "textOpacity"; to: 0; duration: 1 }
        }
        ScriptAction { script: { root.shownWord = root.word; root.textX = 26; } }
        ParallelAnimation {
            NumberAnimation { target: root; property: "textOpacity"; to: 1; duration: 80 }
            NumberAnimation { target: root; property: "textX"; to: 0; duration: 260; easing.type: Easing.OutBack }
        }
    }

    SequentialAnimation {
        id: collapseSwap

        NumberAnimation { target: root; property: "textOpacity"; to: 0; duration: 80 }
        ScriptAction { script: { root.shownWord = root.word; root.textScale = 1.9; } }
        ParallelAnimation {
            NumberAnimation { target: root; property: "textOpacity"; to: 1; duration: 140 }
            NumberAnimation { target: root; property: "textScale"; to: 1; duration: 300; easing.type: Easing.OutCubic }
        }
    }

    SequentialAnimation {
        id: fadeSwap

        NumberAnimation { target: root; property: "textOpacity"; to: 0; duration: 110 }
        ScriptAction { script: root.shownWord = root.word }
        NumberAnimation { target: root; property: "textOpacity"; to: 1; duration: 220 }
    }

    SequentialAnimation {
        id: glitchSwap

        PropertyAction { target: root; property: "glitch"; value: 1 }
        PropertyAction { target: root; property: "textX"; value: -9 }
        PauseAnimation { duration: 45 }
        ScriptAction { script: root.shownWord = root.word }
        PropertyAction { target: root; property: "textX"; value: 7 }
        PropertyAction { target: root; property: "textOpacity"; value: 0.5 }
        PauseAnimation { duration: 45 }
        PropertyAction { target: root; property: "textX"; value: -3 }
        PropertyAction { target: root; property: "textOpacity"; value: 1 }
        PauseAnimation { duration: 40 }
        PropertyAction { target: root; property: "textX"; value: 0 }
        NumberAnimation { target: root; property: "glitch"; to: 0; duration: 140 }
    }

    function step(dt: real): void {
        const raw = Audio.cava.values ?? [];
        let sum = 0;
        for (let i = 0; i < raw.length; i++)
            sum += raw[i];
        const lv = raw.length ? Math.min(1, sum / raw.length * 2.2) : 0;
        level += (lv - level) * (1 - Math.exp(-(lv > level ? 22 : 6) * dt));
        lyr.glowLevel = level;
        lyr.glowHue = (lyr.glowHue + dt * 0.08) % 1;

        const p = lyr.player;
        const playing = p && p.isPlaying;
        const hit = ExtrasState.lyrics && mode !== "off" && playing ? wordAt((p.position ?? 0) + lyr.lyricLead * 0.6) : null;
        if ((hit ? hit.key : "") !== wordKey) {
            wordKey = hit ? hit.key : "";
            if (mode === "words")
                change(hit);
            else if (!hit)
                word = "";
        }
        sweepTarget = hit ? hit.progress : 0;
        sweep += (sweepTarget - sweep) * (1 - Math.exp(-10 * dt));

        const ease = k => 1 - Math.exp(-k * dt);
        morph += ((mode === "words" && word !== "" ? 1 : 0) - morph) * ease(8);
        pop += (1 - pop) * ease(9);
        if (ExtrasState.shapeSpin)
            spin += dt * ExtrasState.shapeSpeed * (1 + level * 2.5);

        if (ExtrasState.lyricsViz) {
            const n = 56;
            const next = new Array(n);
            const up = 1 - Math.exp(-28 * dt), down = 1 - Math.exp(-7 * dt);
            for (let i = 0; i < n; i++) {
                let v = 0;
                if (raw.length) {
                    const q = i / (n - 1) * (raw.length - 1), a = Math.floor(q), b = Math.min(raw.length - 1, a + 1);
                    v = Math.min(1, (raw[a] + (raw[b] - raw[a]) * (q - a)) * 1.4);
                }
                const old = bars[i] ?? 0;
                next[i] = old + (v - old) * (v > old ? up : down);
            }
            bars = next;
            vizCanvas.requestPaint();
        }
        if (mode !== "off")
            shapeCanvas.requestPaint();
    }

    FrameAnimation {
        running: ExtrasState.lyrics && (ExtrasState.lyricsGlow || ExtrasState.lyricsViz || root.mode !== "off")
        onTriggered: root.step(Math.min(frameTime, 0.05))
    }

    FontLoader {
        id: face

        source: Quickshell.shellPath("assets/google-sans-flex/GoogleSansFlex-VariableFont_GRAD,ROND,opsz,slnt,wdth,wght.ttf")
    }

    // Caelestia visualiser under the lyrics
    Canvas {
        id: vizCanvas

        visible: ExtrasState.lyrics && ExtrasState.lyricsViz
        x: root.stage.x
        y: root.stage.y + root.stage.height - height
        width: root.stage.width
        height: Math.max(40, root.stage.height * 0.35)
        opacity: 0.55

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const n = root.bars.length;
            if (!n)
                return;
            const col = Colours.palette.m3primary;
            ctx.fillStyle = col.toString();
            ctx.strokeStyle = col.toString();
            if (ExtrasState.lyricsVizType === "wave") {
                ctx.lineWidth = 3;
                ctx.lineJoin = "round";
                ctx.beginPath();
                for (let i = 0; i < n; i++) {
                    const x = i / (n - 1) * width, y = height - 4 - root.bars[i] * (height - 8);
                    i === 0 ? ctx.moveTo(x, y) : ctx.lineTo(x, y);
                }
                ctx.stroke();
                ctx.lineTo(width, height);
                ctx.lineTo(0, height);
                ctx.closePath();
                ctx.globalAlpha = 0.25;
                ctx.fill();
                return;
            }
            const gap = 4, bw = Math.max(2, (width - gap * (n - 1)) / n);
            for (let i = 0; i < n; i++) {
                const h = Math.max(3, root.bars[i] * (height - 4));
                const x = i * (bw + gap), r = Math.min(bw / 2, 4);
                ctx.beginPath();
                ctx.roundedRect ? ctx.roundedRect(x, height - h, bw, h, r, r) : ctx.rect(x, height - h, bw, h);
                ctx.fill();
            }
        }
    }

    // The shape: sits at the bottom of the lyrics card, turns into the word, or sweeps along the line
    Item {
        id: holder

        readonly property real s: root.size * (root.mode === "sweep" ? 0.55 : 1) * root.pop * (1 + root.level * 0.12)
        readonly property real boxW: root.mode === "words" ? Math.max(s, Math.min(root.stage.width * 0.9, label.implicitWidth + s * 0.7)) : s

        visible: ExtrasState.lyrics && root.mode !== "off"
        width: root.size * 3
        height: root.size * 3
        x: root.mode === "sweep" ? root.stage.x + root.stage.width * 0.15 + root.stage.width * 0.7 * root.sweep - width / 2 : root.stage.x + (root.stage.width - width) / 2
        y: ExtrasState.shapePlace === "top" ? root.stage.y - height / 2 + root.size * 0.1 : root.stage.y + root.stage.height - height / 2 - root.size * 0.1

        Canvas {
            id: shapeCanvas

            anchors.fill: parent
            rotation: 0

            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const cx = width / 2, cy = height / 2;
                const base = Colours.palette[root.tone] ?? Colours.palette.m3primary;
                const R = holder.s / 2 * 1.2;
                const rot = root.spin;
                const steps = 120;
                ctx.beginPath();
                for (let i = 0; i <= steps; i++) {
                    const a = i / steps * Math.PI * 2;
                    let r = 1;
                    switch (root.kind) {
                    case "square": {
                        const c = Math.cos(a), s2 = Math.sin(a);
                        r = 1 / Math.pow(Math.pow(Math.abs(c), 4) + Math.pow(Math.abs(s2), 4), 0.25) * 0.86;
                        break;
                    }
                    case "circle": r = 1; break;
                    case "cookie": r = 0.9 + 0.07 * Math.cos(9 * a); break;
                    case "flower": r = 0.78 + 0.2 * Math.cos(6 * a); break;
                    case "clover": r = 0.8 + 0.18 * Math.cos(4 * a); break;
                    case "burst": r = 0.84 + 0.14 * Math.cos(12 * a) * Math.cos(12 * a); break;
                    }
                    const x = cx + Math.cos(a + rot) * r * R, y = cy + Math.sin(a + rot) * r * R;
                    i === 0 ? ctx.moveTo(x, y) : ctx.lineTo(x, y);
                }
                ctx.closePath();
                ctx.fillStyle = Qt.alpha(base, root.mode === "words" ? 0.25 + 0.75 * root.morph : 0.9).toString();
                ctx.fill();
            }
        }

        // The word, always upright, in a pill that grows around it
        Rectangle {
            id: pill

            visible: root.mode === "words" && root.morph > 0.02
            anchors.centerIn: parent
            width: holder.boxW
            height: holder.s * 0.5
            radius: height / 2
            opacity: Math.min(1, root.morph * 1.3)
            color: Qt.alpha(Colours.palette[root.tone] ?? Colours.palette.m3primary, 0.92)

            Text {
                id: label

                anchors.centerIn: parent
                anchors.horizontalCenterOffset: root.textX
                text: root.shownWord
                opacity: root.textOpacity
                scale: root.textScale
                color: root.tone === "m3tertiary" ? Colours.palette.m3onTertiary : root.tone === "m3secondary" ? Colours.palette.m3onSecondary : Colours.palette.m3onPrimary
                font.family: face.status === FontLoader.Ready ? face.name : "sans-serif"
                font.pixelSize: Math.round(root.size * 0.3)
                font.weight: 600
            }

            Repeater {
                model: root.glitch > 0.01 ? 2 : 0

                Text {
                    required property int index

                    anchors.centerIn: parent
                    anchors.horizontalCenterOffset: root.textX + (index ? 1 : -1) * root.glitch * 6
                    anchors.verticalCenterOffset: (index ? -1 : 1) * root.glitch * 2
                    text: root.shownWord
                    opacity: root.glitch * 0.7
                    color: index ? Colours.palette.m3tertiary : Colours.palette.m3error
                    font: label.font
                }
            }
        }
    }
}
