import QtQuick
import qs.services

// Draws the current lyric line word by word so each spoken word can slide, glitch or collapse into place.
// The real line text stays in place, invisible, so the layout never changes.
Item {
    id: root

    required property Item lyr
    required property Text label
    property string text
    property bool enabledFx: false

    readonly property var ws: text.trim().split(/\s+/).filter(x => x)
    readonly property var ks: enabledFx ? lyr.wordProg(ws, 0.4) : []
    readonly property string kind: ExtrasState.lyricsWordAnim

    anchors.fill: parent
    visible: enabledFx

    FontMetrics {
        id: fm

        font: root.label.font
    }

    readonly property var pos: {
        const W = label.width, sp = fm.advanceWidth(" "), lh = fm.lineSpacing || fm.height;
        const lines = [];
        let cur = [], cw = 0;
        ws.forEach((w, i) => {
            const ww = fm.advanceWidth(w);
            if (cur.length && cw + sp + ww > W) {
                lines.push({it: cur, w: cw});
                cur = [];
                cw = 0;
            }
            cw += (cur.length ? sp : 0) + ww;
            cur.push({i: i, w: ww});
        });
        if (cur.length)
            lines.push({it: cur, w: cw});
        const out = new Array(ws.length);
        lines.forEach((l, li) => {
            let x = (W - l.w) / 2;
            l.it.forEach(o => {
                out[o.i] = {x: x, y: li * lh, w: o.w};
                x += o.w + sp;
            });
        });
        return out;
    }

    Repeater {
        model: root.enabledFx ? root.ws.length : 0

        Item {
            id: word

            required property int index
            readonly property real k: root.ks[index] ?? 0
            readonly property var p: root.pos[index] ?? {x: 0, y: 0, w: 0}
            readonly property real j: Math.sin(root.lyr.wordTime * 47 + index * 5.3)
            readonly property color tint: Qt.rgba(root.lyr.inactiveColour.r + (root.lyr.activeColour.r - root.lyr.inactiveColour.r) * k, root.lyr.inactiveColour.g + (root.lyr.activeColour.g - root.lyr.inactiveColour.g) * k, root.lyr.inactiveColour.b + (root.lyr.activeColour.b - root.lyr.inactiveColour.b) * k, 1)
            readonly property real base: ExtrasState.lyricsHide ? 0 : 0.32
            readonly property real shown: base * (1 - k) + k

            x: p.x
            y: p.y
            width: p.w
            height: root.label.height

            Text {
                id: main

                x: root.kind === "slide" ? (1 - word.k) * -30 : root.kind === "glitch" && word.k < 1 ? (1 - word.k) * word.j * 12 : 0
                y: root.kind === "slide" ? (1 - word.k) * 12 : root.kind === "collapse" ? -(1 - word.k) * 8 : 0
                text: root.ws[word.index]
                font: root.label.font
                color: word.tint
                opacity: word.shown * (root.kind === "glitch" && word.k < 1 ? (word.j > 0 ? 1 : 0.35) : 1)
                scale: root.kind === "collapse" ? 1 + (1 - word.k) * 1.4 : 1
                transformOrigin: Item.Center
            }

            Repeater {
                model: root.kind === "glitch" && word.k > 0.02 && word.k < 0.98 ? 2 : 0

                Text {
                    required property int index

                    x: main.x + (index ? 1 : -1) * (1 - word.k) * 10
                    y: (index ? -1 : 1) * (1 - word.k) * 3
                    text: main.text
                    font: main.font
                    color: index ? Colours.palette.m3tertiary : Colours.palette.m3error
                    opacity: (1 - word.k) * 0.8
                }
            }
        }
    }
}
