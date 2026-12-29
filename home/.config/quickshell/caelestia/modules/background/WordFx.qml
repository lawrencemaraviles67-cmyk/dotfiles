import QtQuick
import qs.services

// The line being sung, word by word. Each word slides, falls or glitches into place while it is spoken,
// with the duration and curve from the settings. Sits on top of the (invisible) normal line.
Item {
    id: root

    required property var lyr
    property string text
    property bool active

    readonly property real lh: fm.height
    readonly property var words: root.text.trim().split(/\s+/).filter(w => w)
    readonly property real maxW: Math.max(60, width - 60)

    visible: active

    FontMetrics {
        id: fm

        font.family: root.lyr.fontFamily
        font.pointSize: root.lyr.fontSize
        font.weight: Font.Bold
    }

    CurveFx {
        id: curve
    }

    // where every word sits, wrapped and centred like the real line
    readonly property var placed: {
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
        const out = [];
        const top = (height - rows.length * lh) / 2;
        rows.forEach((r, ri) => {
            let x = (width - r.w) / 2;
            for (const it of r.items) {
                out.push({t: it.t, x: x, y: top + ri * lh});
                x += it.w + space;
            }
        });
        return out;
    }

    readonly property var ks: active ? lyr.wordProg(words, Math.max(0.05, ExtrasState.lyricsWordMs / 1000), true) : []

    readonly property int cur: {
        let c = -1;
        for (let i = 0; i < ks.length; i++)
            if (ks[i] > 0.02)
                c = i;
        return c;
    }

    Repeater {
        model: root.active ? root.placed : []

        Item {
            id: w

            required property var modelData
            required property int index

            readonly property real k: root.ks[index] ?? 0
            readonly property real e: curve.ease(ExtrasState.lyricsWordEase, ExtrasState.lyricsWordCurve, k)
            readonly property string style: ExtrasState.lyricsWordAnim
            readonly property bool spoken: k > 0.02
            readonly property real rest: ExtrasState.lyricsHide ? 0 : 0.32
            readonly property real jit: style === "glitch" && k > 0 && k < 1 ? Math.sin(k * 90 + index * 7) * (1 - k) * 16 : 0

            x: modelData.x + (style === "slide" ? (1 - e) * -70 : 0) + jit
            y: modelData.y + (style === "fall" ? -(1 - e) * root.lh * 1.8 : 0)
            width: txt.implicitWidth
            height: txt.implicitHeight
            transformOrigin: Item.Center
            z: w.index === root.cur ? 2 : 0
            readonly property real mag: Number(ExtrasState.lyricsWordMag)
            readonly property real magK: ExtrasState.lyricsWordMagHold ? (w.index === root.cur ? 1 : 0) : (k > 0 && k < 1 ? Math.sin(k * Math.PI) : 0)
            scale: 1 + mag * magK

            Behavior on scale {
                enabled: ExtrasState.lyricsWordMagHold
                NumberAnimation { duration: 140; easing.type: Easing.OutBack }
            }

            opacity: style === "glitch" && k > 0 && k < 1 && Math.sin(k * 150 + index * 3) > 0.4 ? 0.35 : rest + (1 - rest) * Math.min(1, Math.max(0, k) * 3)

            Text {
                id: txt

                text: w.modelData.t
                color: w.spoken ? root.lyr.activeColour : root.lyr.inactiveColour
                font.family: root.lyr.fontFamily
                font.pointSize: root.lyr.fontSize
                font.weight: Font.Bold
            }

            // colour split while a word glitches in
            Repeater {
                model: w.style === "glitch" && w.k > 0 && w.k < 1 ? 2 : 0

                Text {
                    required property int index

                    x: (index ? 1 : -1) * (1 - w.k) * 9
                    y: (index ? -1 : 1) * (1 - w.k) * 2
                    text: w.modelData.t
                    color: index ? Colours.palette.m3tertiary : Colours.palette.m3error
                    opacity: (1 - w.k) * 0.7
                    font: txt.font
                }
            }
        }
    }
}
