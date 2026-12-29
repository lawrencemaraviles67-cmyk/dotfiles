import QtQuick
import qs.services

// Real collapse: when a line is sung, its words (or letters) fall off one at a time with gravity,
// spin, bounce on the bottom of the screen, then fade away.
Item {
    id: root

    required property var lyr
    required property var stage
    required property var list

    readonly property bool on: ExtrasState.lyrics && (ExtrasState.lyricsAnim === "fall" || ExtrasState.lyricsAnim === "drop")
    // drop: no gravity, the piece travels down along the animation graph
    readonly property bool eased: ExtrasState.lyricsAnim === "drop"
    property int prev: -1
    property int snapIdx: -1
    property real snapX: 0
    property real snapY: 0
    property real snapW: 0
    property int doneCount: 0

    anchors.fill: parent
    z: 6

    FontMetrics {
        id: fm

        font.family: root.lyr.fontFamily
        font.pointSize: root.lyr.fontSize
        font.weight: Font.Bold
    }

    ListModel {
        id: bits
    }

    CurveFx {
        id: cfx
    }

    // remember where the current line sits, so its words can start from exactly there
    Timer {
        interval: 80
        repeat: true
        running: root.on
        onTriggered: root.snap()
    }

    function snap(): void {
        const i = lyr.currentLine;
        const it = i >= 0 ? list.itemAtIndex(i) : null;
        if (!it || it.empty) {
            snapIdx = -1;
            return;
        }
        const p = it.mapToItem(root, it.width / 2, it.height / 2);
        snapIdx = i;
        snapX = p.x;
        snapY = p.y;
        snapW = it.width - 60;
    }

    Connections {
        function onCurrentLineChanged(): void {
            const old = root.prev;
            root.prev = root.lyr.currentLine;
            if (!root.on || old < 0 || root.lyr.currentLine <= old || root.snapIdx !== old) {
                root.lyr.fallHide = -1;
                return;
            }
            root.lyr.fallHide = old;
            root.spawn(root.lyr.lines[old] ?? "");
        }

        target: root.lyr
    }

    function spawn(text: string): void {
        const words = text.trim().split(/\s+/).filter(w => w);
        if (!words.length)
            return;
        const unit = ExtrasState.lyricsFallUnit;
        const maxW = Math.max(100, snapW);
        const space = fm.advanceWidth(" ");
        const rows = [];
        let row = [], rw = 0;
        for (const w of words) {
            const ww = fm.advanceWidth(w);
            if (row.length && rw + space + ww > maxW) {
                rows.push({items: row, w: rw});
                row = [];
                rw = 0;
            }
            rw += (row.length ? space : 0) + ww;
            row.push({t: w, w: ww});
        }
        if (row.length)
            rows.push({items: row, w: rw});
        const lh = fm.height;
        const totalH = rows.length * lh;
        const out = [];
        rows.forEach((r, ri) => {
            let x = snapX - r.w / 2;
            const y = snapY - totalH / 2 + ri * lh;
            for (const it of r.items) {
                if (unit === "letters" || (unit === "mix" && Math.random() < 0.5)) {
                    let cx = x;
                    for (const ch of Array.from(it.t)) {
                        const cw = fm.advanceWidth(ch);
                        out.push({t: ch, x0: cx, y0: y});
                        cx += cw;
                    }
                } else {
                    out.push({t: it.t, x0: x, y0: y});
                }
                x += it.w + space;
            }
        });
        if (out.length > 140)
            out.length = 140;
        // who falls next: left to right, or any order
        const order = out.map((_, i) => i);
        if (ExtrasState.lyricsFallOrder === "random") {
            for (let i = order.length - 1; i > 0; i--) {
                const j = Math.floor(Math.random() * (i + 1));
                [order[i], order[j]] = [order[j], order[i]];
            }
        }
        const step = Math.min(ExtrasState.lyricsFallStagger, 2200 / out.length);
        out.forEach((o, i) => bits.append({
            t: o.t,
            x0: o.x0,
            y0: o.y0,
            delay: 60 + order.indexOf(i) * step,
            vx: (Math.random() - 0.5) * 220,
            spin: (Math.random() - 0.5) * 520
        }));
    }

    function finished(): void {
        doneCount++;
        if (doneCount >= bits.count) {
            bits.clear();
            doneCount = 0;
        }
    }

    Repeater {
        model: bits

        Text {
            id: b

            required property string t
            required property real x0
            required property real y0
            required property int delay
            required property real vx
            required property real spin

            property bool started: false
            property bool done: false
            property real dx: 0
            property real dy: 0
            property real speedX: vx
            property real speedY: 0
            property real turn: spin
            property real rest: 0
            property real p: 0
            readonly property real e: cfx.ease(ExtrasState.lyricsLineEase, ExtrasState.lyricsLineCurve, p)
            readonly property real dist: ExtrasState.lyricsFallGround ? Math.max(0, Math.min(ExtrasState.lyricsDropDist, root.height - 18 - y0 - height)) : Math.max(0, ExtrasState.lyricsDropDist)

            x: x0 + (root.eased ? vx * 0.3 * e : dx)
            y: y0 + (root.eased ? dist * e : dy)
            rotation: root.eased && ExtrasState.lyricsFallSpin ? spin * 0.15 * e : 0
            opacity: root.eased ? 1 - Math.max(0, (p - 0.7) / 0.3) : 1
            text: t
            color: root.lyr.activeColour
            font.family: root.lyr.fontFamily
            font.pointSize: root.lyr.fontSize
            font.weight: Font.Bold
            transformOrigin: Item.Center
            visible: !done

            Timer {
                interval: b.delay
                running: true
                onTriggered: {
                    b.started = true;
                    b.speedY = -40 - Math.random() * 60;
                    if (root.eased)
                        ride.start();
                }
            }

            NumberAnimation {
                id: ride

                target: b
                property: "p"
                from: 0
                to: 1
                duration: ExtrasState.lyricsLineMs
                onFinished: {
                    b.done = true;
                    root.finished();
                }
            }

            FrameAnimation {
                running: b.started && !b.done && !root.eased
                onTriggered: {
                    const dt = Math.min(frameTime, 0.033);
                    b.speedY += 2600 * ExtrasState.lyricsFallGravity * dt;
                    b.dy += b.speedY * dt;
                    b.dx += b.speedX * dt;
                    if (ExtrasState.lyricsFallSpin)
                        b.rotation += b.turn * dt;
                    const floorY = root.height - 18 - b.height;
                    if (!ExtrasState.lyricsFallGround) {
                        // no floor: it keeps falling out of the screen and fades on the way
                        const left = root.height - (b.y0 + b.dy);
                        b.opacity = Math.max(0, Math.min(1, left / 140));
                        if (left <= 0) {
                            b.done = true;
                            root.finished();
                        }
                    } else if (b.y0 + b.dy >= floorY) {
                        b.dy = floorY - b.y0;
                        if (Math.abs(b.speedY) > 140) {
                            b.speedY = -b.speedY * 0.4;
                            b.speedX *= 0.65;
                            b.turn *= 0.55;
                        } else {
                            b.speedY = 0;
                            b.speedX *= 0.8;
                            b.turn *= 0.7;
                            b.rest += dt;
                        }
                    }
                    if (b.rest > 0.7) {
                        b.opacity = Math.max(0, 1 - (b.rest - 0.7) / 0.5);
                        if (b.opacity <= 0) {
                            b.done = true;
                            root.finished();
                        }
                    }
                }
            }
        }
    }
}
