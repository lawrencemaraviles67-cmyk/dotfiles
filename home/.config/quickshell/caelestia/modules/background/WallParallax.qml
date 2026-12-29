pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Caelestia.Services
import qs.services

// Parallax for still wallpapers (the same zoom, workspace slide and cursor drift as the video one) and a glow
// that softly blooms off the wallpaper and pulses with the music.
Item {
    id: root

    required property Item target
    readonly property bool para: ExtrasState.parallax && ExtrasState.parallaxStatic
    readonly property bool glow: ExtrasState.wallGlow
    readonly property real zoom: para ? ExtrasState.zoom : 1
    readonly property real maxPan: (1 - 1 / zoom) / 2
    readonly property real cursorShare: para && ExtrasState.followCursor ? ExtrasState.cursorShare : 0
    readonly property int liveWs: Number(Hypr.focusedMonitor?.activeWorkspace?.name) || 0
    property int ws: 1
    onLiveWsChanged: if (liveWs > 0) ws = liveWs
    readonly property real t: ExtrasState.wsCount > 1 ? Math.min((ws - 1) % 10, ExtrasState.wsCount - 1) / (ExtrasState.wsCount - 1) : 0.5
    property real wsPan: (0.5 - t) * 2 * maxPan * (ExtrasState.wsSlide ? 1 : 0) * (1 - cursorShare) * (ExtrasState.reverse ? -1 : 1)
    Behavior on wsPan {
        NumberAnimation { duration: ExtrasState.duration; easing.type: Easing.OutExpo }
    }
    property real cx: -1
    property real cy: -1
    property real curX: 0
    property real curY: 0
    readonly property bool vertical: ExtrasState.wsAxis === "vertical"
    readonly property real nx: Math.max(-1, Math.min(1, (cx - (Hypr.focusedMonitor?.x ?? 0)) / Math.max(1, root.target.width) * 2 - 1))
    readonly property real ny: Math.max(-1, Math.min(1, (cy - (Hypr.focusedMonitor?.y ?? 0)) / Math.max(1, root.target.height) * 2 - 1))
    readonly property real tx: cx < 0 ? 0 : -nx * maxPan * cursorShare
    readonly property real ty: cy < 0 ? 0 : -ny * maxPan * (ExtrasState.wsSlide && vertical ? cursorShare : 1)

    Process {
        running: root.para && root.cursorShare > 0
        command: ["sh", "-c", "while :; do hyprctl cursorpos; sleep 0.04; done"]
        stdout: SplitParser {
            onRead: line => {
                const p = line.split(",").map(Number);
                if (p.length === 2 && !isNaN(p[0]) && !isNaN(p[1])) {
                    root.cx = p[0];
                    root.cy = p[1];
                }
            }
        }
    }

    Timer {
        interval: 16
        repeat: true
        running: root.para && (Math.abs(root.tx - root.curX) > 0.0001 || Math.abs(root.ty - root.curY) > 0.0001)
        onTriggered: {
            const k = 1 - Math.exp(-ExtrasState.cursorSmooth * 0.016);
            root.curX += (root.tx - root.curX) * k;
            root.curY += (root.ty - root.curY) * k;
        }
    }

    readonly property real panX: (vertical ? 0 : wsPan) + curX + ExtrasState.shakeX / Math.max(1, root.target.width)
    readonly property real panY: curY + (vertical ? wsPan : 0) + ExtrasState.shakeY / Math.max(1, root.target.height)

    Scale {
        id: sc

        origin.x: root.target.width / 2
        origin.y: root.target.height / 2
        xScale: root.zoom
        yScale: root.zoom
    }

    Translate {
        id: tr

        x: root.panX * root.target.width * root.zoom
        y: root.panY * root.target.height * root.zoom
    }

    Component.onCompleted: target.transform = [sc, tr]

    // ---- glow
    property real bass: 0
    Loader {
        active: root.glow && ExtrasState.wallGlowMusic
        sourceComponent: ServiceRef {
            service: Audio.cava
        }
    }
    FrameAnimation {
        running: root.glow && ExtrasState.wallGlowMusic
        onTriggered: {
            const raw = Audio.cava.values ?? [];
            const n = Math.min(6, raw.length);
            let b = 0;
            for (let i = 0; i < n; i++)
                b += raw[i] / n;
            root.bass += (b - root.bass) * (b > root.bass ? 0.4 : 0.08);
        }
    }

    ShaderEffectSource {
        id: snap

        parent: root.target
        anchors.fill: parent
        visible: root.glow
        live: true
        hideSource: false
        sourceItem: root.target.current ?? null
        opacity: Math.min(1, ExtrasState.wallGlowAmt * (ExtrasState.wallGlowMusic ? 0.4 + root.bass * 1.6 : 1))
        layer.enabled: root.glow
        layer.effect: MultiEffect {
            autoPaddingEnabled: false
            blurEnabled: true
            blurMax: 64
            blur: ExtrasState.wallGlowSize
            brightness: 0.25
            saturation: 0.4
        }
    }
}
