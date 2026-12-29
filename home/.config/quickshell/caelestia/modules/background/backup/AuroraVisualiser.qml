pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Caelestia.Config
import Caelestia.Services
import qs.components
import qs.services

// Aurora visualiser drawn inside Caelestia's wallpaper (modules/background).
// Drop-in replacement for Visualiser.qml: same enable/autoHide settings,
// same audio source (Audio.cava), colours follow the scheme live.

Item {
    id: root

    required property ShellScreen screen
    required property Item wallpaper

    // ---------- Config ----------
    property real heightRatio: 0.5         // fraction of screen height the aurora may use
    property bool fromTop: false           // true = curtains hang from the top edge
    property real idleOpacity: 0.3         // brightness when silent (0 = vanish)
    property real sensitivity: 1.0
    property real attack: 0.35             // rise speed (0..1)
    property real decay: 0.07              // fall speed (0..1)
    property real driftSpeed: 1.0
    property bool rays: true
    // Curtains, back to front
    property var colours: [
        Colours.palette.m3primaryContainer,
        Colours.palette.m3primary
    ]

    // ---------- Same show/hide rules as the stock visualiser ----------
    readonly property bool shouldBeActive: Config.background.visualiser.enabled && (!Config.background.visualiser.autoHide || (Hypr.monitorFor(screen)?.activeWorkspace?.toplevels?.values.every(t => t.lastIpcObject?.floating) ?? true))
    property real offset: shouldBeActive ? 0 : screen.height * 0.2

    opacity: shouldBeActive ? 1 : 0
    visible: opacity > 0

    Behavior on offset { Anim {} }
    Behavior on opacity { Anim { type: Anim.DefaultEffects } }

    // Keep Caelestia's cava running while we're shown
    Loader {
        active: root.visible
        sourceComponent: ServiceRef { service: Audio.cava }
    }

    // ---------- Internals ----------
    property var smooth: []
    property real level: 0
    property real time: 0

    function step(dt) {
        time += dt * driftSpeed;
        const raw = Audio.cava.values ?? [];
        const n = raw.length;
        if (smooth.length !== n)
            smooth = new Array(n).fill(0);
        let sum = 0;
        for (let i = 0; i < n; i++) {
            const v = Math.min(1, raw[i] * sensitivity);
            const k = v > smooth[i] ? attack : decay;
            smooth[i] += (v - smooth[i]) * k;
            sum += smooth[i];
        }
        const target = n > 0 ? Math.min(1, (sum / n) * 3) : 0;
        level += (target - level) * 0.08;
        canvas.requestPaint();
    }

    function sample(fx) {
        const n = smooth.length;
        if (n === 0)
            return 0;
        fx = ((fx % 1) + 1) % 1;
        const p = fx * (n - 1);
        const i = Math.floor(p);
        const j = Math.min(n - 1, i + 1);
        return smooth[i] + (smooth[j] - smooth[i]) * (p - i);
    }

    function rgba(col, a) {
        const c = Qt.lighter(col, 1.0);
        return `rgba(${Math.round(c.r * 255)},${Math.round(c.g * 255)},${Math.round(c.b * 255)},${a})`;
    }

    FrameAnimation {
        running: root.visible
        onTriggered: root.step(frameTime)
    }

    Canvas {
        id: canvas

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: root.fromTop ? undefined : parent.bottom
        anchors.top: root.fromTop ? parent.top : undefined
        anchors.bottomMargin: root.fromTop ? 0 : -root.offset
        anchors.topMargin: root.fromTop ? -root.offset : 0
        height: Math.round(root.height * root.heightRatio)

        renderTarget: Canvas.FramebufferObject
        renderStrategy: Canvas.Cooperative
        transform: Scale {
            yScale: root.fromTop ? -1 : 1
            origin.y: canvas.height / 2
        }

        onPaint: {
            const ctx = getContext("2d");
            const w = width, h = height;
            ctx.globalCompositeOperation = "source-over";
            ctx.clearRect(0, 0, w, h);
            ctx.globalCompositeOperation = "lighter";

            const t = root.time;
            const bright = root.idleOpacity + (1 - root.idleOpacity) * Math.min(1, root.level * 1.6);
            const layers = root.colours;
            const steps = 96;

            for (let L = 0; L < layers.length; L++) {
                const col = layers[L];
                const depth = 1 - L / Math.max(1, layers.length);
                const ph = t * (0.25 + L * 0.13) + L * 2.1;
                const pts = [];

                for (let s = 0; s <= steps; s++) {
                    const fx = s / steps;
                    const v = root.sample(fx + Math.sin(t * 0.2 + L) * 0.05);
                    const wave = 0.5 + 0.5 * Math.sin(fx * 5.5 + ph) * Math.cos(fx * 2.1 - ph * 0.6);
                    const amp = 0.14 + 0.22 * wave + 0.7 * v;
                    pts.push([fx * w, Math.max(0, h - h * amp * (0.7 + 0.3 * depth))]);
                }

                const g = ctx.createLinearGradient(0, h, 0, 0);
                const a = bright * (0.55 + 0.25 * (1 - depth));
                g.addColorStop(0.0, root.rgba(col, 0));
                g.addColorStop(0.08, root.rgba(col, a));
                g.addColorStop(0.35, root.rgba(col, a * 0.45));
                g.addColorStop(1.0, root.rgba(col, 0));

                ctx.beginPath();
                ctx.moveTo(0, h);
                ctx.lineTo(pts[0][0], pts[0][1]);
                for (let k = 1; k < pts.length - 1; k++) {
                    const mx = (pts[k][0] + pts[k + 1][0]) / 2;
                    const my = (pts[k][1] + pts[k + 1][1]) / 2;
                    ctx.quadraticCurveTo(pts[k][0], pts[k][1], mx, my);
                }
                ctx.lineTo(w, pts[pts.length - 1][1]);
                ctx.lineTo(w, h);
                ctx.closePath();
                ctx.fillStyle = g;
                ctx.fill();

                if (root.rays) {
                    const n = 64;
                    const rw = Math.max(1, w / n * 0.35);
                    for (let r = 0; r < n; r++) {
                        const fx = (r + 0.5) / n;
                        const flicker = 0.5 + 0.5 * Math.sin(t * (2.0 + (r % 7) * 0.6) + r * 1.7 + L);
                        ctx.globalAlpha = Math.min(1, (0.15 + root.sample(fx) * 1.2) * flicker * 0.6);
                        const top = pts[Math.round(fx * steps)][1];
                        ctx.fillRect(fx * w - rw / 2, top, rw, h - top);
                    }
                    ctx.globalAlpha = 1;
                }
            }
        }
    }
}
