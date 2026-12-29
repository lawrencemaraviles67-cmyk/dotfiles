import QtQuick
import QtQuick.Layouts
import qs.services

// Shows the curve of an animation, and lets you draw your own when the style is "Custom graph".
// Time goes left to right, progress goes bottom to top. Drag the two dots.
Rectangle {
    id: root

    property string title
    property string style: "linear"
    property string curve: "0.25,0.1,0.25,1"
    readonly property bool editable: style === "custom"
    readonly property var pts: {
        const c = (curve || "0.25,0.1,0.25,1").split(",").map(Number);
        return [c[0] ?? 0.25, c[1] ?? 0.1, c[2] ?? 0.25, c[3] ?? 1];
    }
    property real demo: 0
    signal edited(string value)

    Layout.fillWidth: true
    implicitHeight: 256
    radius: 6
    color: Colours.tPalette.m3surfaceContainer

    CurveFx {
        id: fx
    }

    Text {
        x: 20
        y: 14
        text: root.title
        color: Colours.palette.m3onSurface
        font.pixelSize: 14
    }

    Text {
        anchors.right: parent.right
        anchors.rightMargin: 20
        y: 16
        visible: root.editable
        text: "Reset"
        color: Colours.palette.m3primary
        font.pixelSize: 13

        MouseArea {
            anchors.fill: parent
            anchors.margins: -6
            cursorShape: Qt.PointingHandCursor
            onClicked: root.edited("0.25,0.1,0.25,1")
        }
    }

    Canvas {
        id: cv

        // y goes from -0.4 to 1.4 so a curve can overshoot
        readonly property real lo: -0.4
        readonly property real hi: 1.4

        x: 20
        y: 44
        width: parent.width - 40
        height: 180

        function px(v: real): real {
            return 14 + v * (width - 28);
        }
        function py(v: real): real {
            return 10 + (hi - v) / (hi - lo) * (height - 20);
        }

        Connections {
            function onStyleChanged(): void { cv.requestPaint(); }
            function onCurveChanged(): void { cv.requestPaint(); }
            function onDemoChanged(): void { cv.requestPaint(); }

            target: root
        }

        onWidthChanged: requestPaint()

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            ctx.fillStyle = Qt.alpha(Colours.palette.m3surfaceContainerHighest, 0.7).toString();
            ctx.fillRect(0, 0, width, height);
            // the 0 and 1 lines
            ctx.strokeStyle = Qt.alpha(Colours.palette.m3outline, 0.5).toString();
            ctx.lineWidth = 1;
            ctx.setLineDash([4, 4]);
            for (const v of [0, 1]) {
                ctx.beginPath();
                ctx.moveTo(px(0), py(v));
                ctx.lineTo(px(1), py(v));
                ctx.stroke();
            }
            ctx.setLineDash([]);
            // the curve
            ctx.strokeStyle = Colours.palette.m3primary.toString();
            ctx.lineWidth = 3;
            ctx.lineJoin = "round";
            ctx.beginPath();
            for (let i = 0; i <= 80; i++) {
                const t = i / 80, v = fx.ease(root.style, root.curve, t);
                i === 0 ? ctx.moveTo(px(t), py(v)) : ctx.lineTo(px(t), py(v));
            }
            ctx.stroke();
            if (root.editable) {
                const p = root.pts;
                ctx.strokeStyle = Qt.alpha(Colours.palette.m3tertiary, 0.8).toString();
                ctx.lineWidth = 1.5;
                ctx.beginPath();
                ctx.moveTo(px(0), py(0));
                ctx.lineTo(px(p[0]), py(p[1]));
                ctx.moveTo(px(1), py(1));
                ctx.lineTo(px(p[2]), py(p[3]));
                ctx.stroke();
                ctx.fillStyle = Colours.palette.m3tertiary.toString();
                for (let k = 0; k < 2; k++) {
                    ctx.beginPath();
                    ctx.arc(px(p[k * 2]), py(p[k * 2 + 1]), 8, 0, Math.PI * 2);
                    ctx.fill();
                }
            }
            // the dot that plays the animation
            const d = fx.ease(root.style, root.curve, Math.min(1, root.demo));
            ctx.fillStyle = Colours.palette.m3primary.toString();
            ctx.beginPath();
            ctx.arc(px(Math.min(1, root.demo)), py(d), 6, 0, Math.PI * 2);
            ctx.fill();
        }

        MouseArea {
            property int grab: -1

            anchors.fill: parent
            enabled: root.editable
            cursorShape: grab >= 0 ? Qt.ClosedHandCursor : Qt.ArrowCursor

            function setPoint(mx: real, my: real): void {
                const x = Math.max(0, Math.min(1, (mx - 14) / (cv.width - 28)));
                const y = Math.max(cv.lo, Math.min(cv.hi, cv.hi - (my - 10) / (cv.height - 20) * (cv.hi - cv.lo)));
                const p = root.pts.slice();
                p[grab * 2] = Math.round(x * 100) / 100;
                p[grab * 2 + 1] = Math.round(y * 100) / 100;
                root.edited(p.join(","));
            }

            onPressed: e => {
                const p = root.pts;
                let best = -1, bd = 22;
                for (let k = 0; k < 2; k++) {
                    const d = Math.hypot(cv.px(p[k * 2]) - e.x, cv.py(p[k * 2 + 1]) - e.y);
                    if (d < bd) {
                        bd = d;
                        best = k;
                    }
                }
                grab = best;
                if (grab >= 0)
                    setPoint(e.x, e.y);
            }
            onPositionChanged: e => {
                if (grab >= 0)
                    setPoint(e.x, e.y);
            }
            onReleased: grab = -1
        }
    }

    Text {
        x: 20
        y: 44 + 180 + 8
        width: parent.width - 40
        text: root.editable ? "Drag the two dots. Above the top line means it overshoots." : "Pick Custom graph to draw your own."
        color: Colours.palette.m3onSurfaceVariant
        font.pixelSize: 12
        elide: Text.ElideRight
    }

    // plays the animation in a loop
    FrameAnimation {
        running: root.visible
        onTriggered: {
            root.demo += Math.min(frameTime, 0.05) / 1.4;
            if (root.demo > 1.5)
                root.demo = 0;
        }
    }
}
