pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Caelestia.Config
import Caelestia.Services
import qs.components
import qs.services

// Spinning, audio-reactive sigil drawn inside Caelestia's wallpaper.
// Drop-in replacement for Visualiser.qml in modules/background/.
//
// Lightweight version: every shape (and its glow) is painted ONCE into a
// texture. Per frame only rotation / scale / opacity change, which the GPU
// handles almost for free. Repaints happen only when colours or size change.

Item {
    id: root

    required property ShellScreen screen
    required property Item wallpaper

    // ---------- Config ----------
    property real size: 0.15               // diameter as a fraction of screen height
    property real xPos: 0.5                // centre, 0..1 of screen width
    property real yPos: 0.90                // centre, 0..1 of screen height
    property real baseSpeed: 0.15          // idle rotation, turns per second
    property real audioSpeed: 2.0          // extra spin at full volume
    property real pulse: 0.12              // how much it swells on bass
    property real sensitivity: 1.0
    property real idleOpacity: 0.35
    property real glow: 24                 // glow radius (baked in once, no per-frame cost)
    property bool showSpikes: true         // audio spikes around the ring
    property int spikes: 36
    property color mainColour: Colours.palette.m3primary
    property color accentColour: Colours.palette.m3secondaryContainer

    // ---------- Same show/hide rules as the stock visualiser ----------
    readonly property bool shouldBeActive: Config.background.visualiser.enabled && (!Config.background.visualiser.autoHide || (Hypr.monitorFor(screen)?.activeWorkspace?.toplevels?.values.every(t => t.lastIpcObject?.floating) ?? true))

    opacity: shouldBeActive ? 1 : 0
    visible: opacity > 0

    Behavior on opacity { Anim { type: Anim.DefaultEffects } }

    Loader {
        active: root.visible
        sourceComponent: ServiceRef { service: Audio.cava }
    }

    // ---------- Audio state (cheap math only) ----------
    property var smooth: []
    property real level: 0
    property real bass: 0
    property real angle: 0                 // degrees
    property int tick: 0

    readonly property real radius: height * size / 2

    function step(dt) {
        const raw = Audio.cava.values ?? [];
        const n = raw.length;
        if (smooth.length !== n)
            smooth = new Array(n).fill(0);

        let sum = 0, low = 0;
        const lowN = Math.max(1, Math.floor(n * 0.15));
        const s = smooth;
        for (let i = 0; i < n; i++) {
            const v = Math.min(1, raw[i] * sensitivity);
            s[i] += (v - s[i]) * (v > s[i] ? 0.4 : 0.08);
            sum += s[i];
            if (i < lowN)
                low += v;
        }
        const lv = n > 0 ? Math.min(1, (sum / n) * 2.5) : 0;
        const bs = n > 0 ? Math.min(1, (low / lowN) * 1.3) : 0;
        level += (lv - level) * 0.1;
        bass += (bs - bass) * (bs > bass ? 0.5 : 0.12);

        angle = (angle + dt * 360 * (baseSpeed + audioSpeed * level * level)) % 3600;
        if (showSpikes)
            tick++;
    }

    function sample(fx) {
        const n = smooth.length;
        if (n === 0)
            return 0;
        fx = fx < 0.5 ? fx * 2 : (1 - fx) * 2;   // mirrored, seamless ring
        const p = fx * (n - 1);
        const i = Math.floor(p);
        const j = Math.min(n - 1, i + 1);
        return smooth[i] + (smooth[j] - smooth[i]) * (p - i);
    }

    FrameAnimation {
        running: root.visible
        onTriggered: root.step(frameTime)
    }

    // ---------- A shape painted once, then only transformed ----------
    component Layer: Canvas {
        id: layer

        property var draw: (ctx, R) => {}
        property real spin: 0              // multiplier on root.angle

        anchors.centerIn: parent
        width: Math.ceil(root.radius * 2.4 + root.glow * 4)
        height: width
        rotation: root.angle * spin
        smooth: true
        antialiasing: true
        renderStrategy: Canvas.Immediate

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            ctx.clearRect(0, 0, width, height);
            ctx.translate(width / 2, height / 2);
            ctx.lineCap = "round";
            ctx.lineJoin = "round";
            ctx.shadowColor = root.mainColour;
            ctx.shadowBlur = root.glow;
            draw(ctx, root.radius);
        }

        onWidthChanged: requestPaint()
        Connections {
            target: root
            function onMainColourChanged() { layer.requestPaint(); }
            function onAccentColourChanged() { layer.requestPaint(); }
            function onGlowChanged() { layer.requestPaint(); }
        }
    }

    function poly(ctx, sides, r) {
        ctx.beginPath();
        for (let i = 0; i <= sides; i++) {
            const a = -Math.PI / 2 + i * Math.PI * 2 / sides;
            if (i === 0) ctx.moveTo(Math.cos(a) * r, Math.sin(a) * r);
            else ctx.lineTo(Math.cos(a) * r, Math.sin(a) * r);
        }
        ctx.stroke();
    }

    Item {
        id: sigil

        width: 1
        height: 1
        x: root.width * root.xPos
        y: root.height * root.yPos
        scale: 1 + root.pulse * root.bass
        opacity: root.idleOpacity + (1 - root.idleOpacity) * Math.min(1, root.level * 1.5 + root.bass * 0.4)

        // Static rings (no rotation needed)
        Layer {
            draw: (ctx, R) => {
                ctx.strokeStyle = root.mainColour;
                ctx.lineWidth = Math.max(3, R * 0.05);
                ctx.beginPath(); ctx.arc(0, 0, R, 0, Math.PI * 2); ctx.stroke();
                ctx.lineWidth = Math.max(2, R * 0.03);
                ctx.beginPath(); ctx.arc(0, 0, R * 0.7, 0, Math.PI * 2); ctx.stroke();
            }
        }

        // Dashed accent ring, counter-rotating
        Layer {
            spin: -0.8
            draw: (ctx, R) => {
                ctx.strokeStyle = root.accentColour;
                ctx.lineWidth = Math.max(2, R * 0.025);
                const segs = 12;
                for (let i = 0; i < segs; i++) {
                    const s = i * Math.PI * 2 / segs;
                    ctx.beginPath();
                    ctx.arc(0, 0, R * 0.84, s, s + Math.PI * 2 / segs * 0.6);
                    ctx.stroke();
                }
            }
        }

        // Outer hexagon
        Layer {
            spin: 1
            draw: (ctx, R) => {
                ctx.strokeStyle = root.mainColour;
                ctx.lineWidth = Math.max(2, R * 0.04);
                root.poly(ctx, 6, R * 0.62);
            }
        }

        // Inner hexagon, backwards, breathes with volume
        Layer {
            spin: -1.4
            scale: 1 + 0.15 * root.level
            draw: (ctx, R) => {
                ctx.strokeStyle = root.accentColour;
                ctx.lineWidth = Math.max(2, R * 0.035);
                root.poly(ctx, 6, R * 0.38);
            }
        }

        // Triangle core + centre dot
        Layer {
            spin: 2
            scale: 1 + 0.4 * root.bass
            draw: (ctx, R) => {
                ctx.strokeStyle = root.mainColour;
                ctx.lineWidth = Math.max(2, R * 0.03);
                root.poly(ctx, 3, R * 0.2);
                ctx.fillStyle = root.mainColour;
                ctx.beginPath(); ctx.arc(0, 0, R * 0.05, 0, Math.PI * 2); ctx.fill();
            }
        }

        // Audio spikes: plain rectangles, GPU-scaled, no repaint
        Item {
            visible: root.showSpikes
            rotation: root.angle * 0.5

            Repeater {
                model: root.showSpikes ? root.spikes : 0

                Rectangle {
                    required property int index
                    readonly property real len: { root.tick; return root.radius * (0.05 + 0.28 * root.sample(index / root.spikes)); }

                    width: Math.max(2, root.radius * 0.02)
                    height: len
                    radius: width / 2
                    color: root.mainColour
                    antialiasing: true
                    x: -width / 2
                    y: -root.radius * 1.03 - len
                    transform: Rotation {
                        origin.x: width / 2
                        origin.y: root.radius * 1.03 + len
                        angle: index * 360 / root.spikes
                    }
                }
            }
        }
    }
}
