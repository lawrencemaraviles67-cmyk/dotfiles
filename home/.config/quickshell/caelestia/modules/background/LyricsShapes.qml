import QtQuick
import qs.services

// Material You animation: every new line pops out a handful of random Material You shapes
// (cookie, flower, clover, burst, ...) in random palette colours. They spring in, spin, drift and shrink away.
Item {
    id: root

    required property var lyr
    required property var stage
    required property var list

    readonly property bool on: ExtrasState.lyrics && ExtrasState.lyricsAnim === "shapes"
    readonly property var kinds: ["square", "circle", "cookie", "flower", "clover", "burst"]
    readonly property var tones: ["m3primary", "m3secondary", "m3tertiary", "m3primaryContainer", "m3tertiaryContainer", "m3secondaryContainer"]
    property var ps: []

    anchors.fill: parent
    z: 4

    Connections {
        function onCurrentLineChanged(): void {
            if (root.on && root.lyr.currentLine >= 0)
                settle.restart();
        }

        target: root.lyr
    }

    Timer {
        id: settle

        interval: 70
        onTriggered: root.burst()
    }

    function burst(): void {
        const it = list.itemAtIndex(lyr.currentLine);
        if (!it)
            return;
        const c = it.mapToItem(root, it.width / 2, it.height / 2);
        const w = Math.min(stage.width * 0.8, it.width - 60);
        const n = Math.round(ExtrasState.lyricsPopCount);
        const next = ps.filter(p => p.age < p.life);
        for (let i = 0; i < n; i++) {
            const k = kinds[Math.floor(Math.random() * kinds.length)];
            next.push({
                kind: k,
                tone: tones[Math.floor(Math.random() * tones.length)],
                x: c.x + (Math.random() - 0.5) * w,
                y: c.y + (Math.random() - 0.5) * it.height * 2.2,
                vx: (Math.random() - 0.5) * 60,
                vy: -20 - Math.random() * 50,
                size: ExtrasState.lyricsPopSize * (0.5 + Math.random() * 0.8),
                rot: Math.random() * 6.28,
                spin: (Math.random() - 0.5) * 5,
                age: -Math.random() * 0.25,
                life: 1.3 + Math.random() * 0.9
            });
        }
        ps = next;
    }

    FrameAnimation {
        running: root.ps.length > 0
        onTriggered: {
            const dt = Math.min(frameTime, 0.05);
            const next = [];
            for (const p of root.ps) {
                p.age += dt;
                p.x += p.vx * dt;
                p.y += p.vy * dt;
                p.rot += p.spin * dt;
                if (p.age < p.life)
                    next.push(p);
            }
            root.ps = next;
            cv.requestPaint();
        }
    }

    function radius(kind: string, a: real): real {
        switch (kind) {
        case "square": {
            const c = Math.cos(a), s = Math.sin(a);
            return 1 / Math.pow(Math.pow(Math.abs(c), 4) + Math.pow(Math.abs(s), 4), 0.25) * 0.86;
        }
        case "cookie": return 0.9 + 0.07 * Math.cos(9 * a);
        case "flower": return 0.78 + 0.2 * Math.cos(6 * a);
        case "clover": return 0.8 + 0.18 * Math.cos(4 * a);
        case "burst": return 0.84 + 0.14 * Math.cos(12 * a) * Math.cos(12 * a);
        default: return 1;
        }
    }

    Canvas {
        id: cv

        anchors.fill: parent
        visible: root.on && root.ps.length > 0

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            for (const p of root.ps) {
                if (p.age < 0)
                    continue;
                const t = p.age / p.life;
                // spring in, hold, shrink out
                const grow = t < 0.18 ? (() => { const q = t / 0.18; return 1 + 2.7 * Math.pow(q - 1, 3) + 1.7 * Math.pow(q - 1, 2); })() : 1;
                const shrink = t > 0.6 ? 1 - (t - 0.6) / 0.4 : 1;
                const R = p.size / 2 * Math.max(0, grow * shrink);
                if (R < 0.5)
                    continue;
                ctx.beginPath();
                for (let i = 0; i <= 90; i++) {
                    const a = i / 90 * Math.PI * 2;
                    const r = root.radius(p.kind, a);
                    const x = p.x + Math.cos(a + p.rot) * r * R, y = p.y + Math.sin(a + p.rot) * r * R;
                    i === 0 ? ctx.moveTo(x, y) : ctx.lineTo(x, y);
                }
                ctx.closePath();
                ctx.fillStyle = Qt.alpha(Colours.palette[p.tone] ?? Colours.palette.m3primary, 0.85 * Math.min(1, shrink * 1.4)).toString();
                ctx.fill();
            }
        }
    }
}
