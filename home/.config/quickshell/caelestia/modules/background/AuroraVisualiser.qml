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
// Needs aurora.frag.qsb next to this file.

Item {
    id: root

    required property ShellScreen screen
    required property Item wallpaper

    // ---------- Config ----------
    property real heightRatio: 0.8         // fraction of screen height the aurora may use
    property bool fromTop: false           // true = curtains hang from the top edge
    property real idleOpacity: 0.3         // brightness when silent (0 = vanish)
    property real sensitivity: 1.3
    property real attack: 0.5              // rise speed (0..1)
    property real decay: 0.09              // fall speed (0..1)
    property real driftSpeed: 1.0
    property real waviness: 1.0            // 0 = calm, 2 = wild
    property real glow: 2.2                // halo strength
    property real beatPunch: 1.0           // flash on bass hits (0 = off)
    property real renderScale: 0.75        // lower = lighter on the GPU
    property bool schemeColours: true      // false = classic northern lights

    // Bottom edge of the curtain to its tips
    property color colour1: schemeColours ? vivid(Colours.palette.m3primary) : "#19ff8c"
    property color colour2: schemeColours ? vivid(Colours.palette.m3tertiary) : "#00e5ff"
    property color colour3: schemeColours ? vivid(Colours.palette.m3secondary) : "#7a5cff"
    property color colour4: schemeColours ? vivid(Colours.palette.m3primaryContainer) : "#ff3dbb"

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
    readonly property int bandCount: 32
    property var smooth: new Array(32).fill(0)
    property var shape: new Array(32).fill(0)
    property real level: 0
    property real bass: 0
    property real treble: 0
    property real beat: 0
    property real bassAverage: 0
    property real time: 0

    // Scheme colours are often pastel; saturate them so they glow
    function vivid(col) {
        if (col.hslHue < 0)
            return col;
        return Qt.hsla(col.hslHue, Math.min(1, col.hslSaturation * 1.5 + 0.2), Math.max(0.45, Math.min(0.62, col.hslLightness)), 1);
    }

    function step(dt) {
        const frames = Math.min(4, dt * 60);
        const ease = k => 1 - Math.pow(1 - k, frames);
        const raw = Audio.cava.values ?? [];
        const n = raw.length;
        const next = smooth.slice();
        let sum = 0, low = 0, high = 0;

        for (let i = 0; i < bandCount; i++) {
            let v = 0;
            if (n > 0) {
                const p = i / (bandCount - 1) * (n - 1);
                const a = Math.floor(p);
                const b = Math.min(n - 1, a + 1);
                v = Math.min(1, (raw[a] + (raw[b] - raw[a]) * (p - a)) * sensitivity);
            }
            next[i] += (v - next[i]) * ease(v > next[i] ? attack : decay);
            sum += next[i];
            if (i < 6)
                low += v / 6;
            if (i >= 22)
                high += next[i] / 10;
        }
        smooth = next;
        // Blend neighbours so the crests roll instead of spiking
        shape = next.map((v, i) => (next[Math.max(0, i - 2)] + 2 * next[Math.max(0, i - 1)] + 3 * v + 2 * next[Math.min(31, i + 1)] + next[Math.min(31, i + 2)]) / 9);

        level += (Math.min(1, sum / bandCount * 2.5) - level) * ease(0.1);
        bass += (low - bass) * ease(low > bass ? 0.4 : 0.1);
        treble += (Math.min(1, high * 2) - treble) * ease(0.25);

        // A beat is bass jumping above its recent average
        const hit = Math.min(1, Math.max(0, low - bassAverage - 0.06) * 4) * beatPunch;
        beat = Math.max(hit, beat * Math.pow(0.9, frames));
        bassAverage += (low - bassAverage) * ease(0.05);

        // Flows faster when the music is louder
        time = (time + dt * driftSpeed * (0.6 + 1.4 * level + 0.8 * beat)) % 3600;
    }

    function band4(i) {
        return Qt.vector4d(shape[i], shape[i + 1], shape[i + 2], shape[i + 3]);
    }

    FrameAnimation {
        running: root.visible
        onTriggered: root.step(frameTime)
    }

    ShaderEffect {
        id: sky

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: root.fromTop ? undefined : parent.bottom
        anchors.top: root.fromTop ? parent.top : undefined
        anchors.bottomMargin: root.fromTop ? 0 : -root.offset
        anchors.topMargin: root.fromTop ? -root.offset : 0
        height: Math.round(root.height * root.heightRatio)

        layer.enabled: root.renderScale < 1
        layer.smooth: true
        layer.textureSize: Qt.size(Math.max(1, Math.round(width * root.renderScale)), Math.max(1, Math.round(height * root.renderScale)))

        property real time: root.time
        property real level: root.level
        property real bass: root.bass
        property real treble: root.treble
        property real beat: root.beat
        property real aspect: width / Math.max(1, height)
        property real flip: root.fromTop ? 1 : 0
        property real idle: root.idleOpacity
        property real glow: root.glow
// >>> desktop-extras
        property real noStars: ExtrasState.auroraNoStars ? 1 : 0
// <<< desktop-extras
        property real waviness: root.waviness
        property color col1: root.colour1
        property color col2: root.colour2
        property color col3: root.colour3
        property color col4: root.colour4
        property vector4d b0: root.band4(0)
        property vector4d b1: root.band4(4)
        property vector4d b2: root.band4(8)
        property vector4d b3: root.band4(12)
        property vector4d b4: root.band4(16)
        property vector4d b5: root.band4(20)
        property vector4d b6: root.band4(24)
        property vector4d b7: root.band4(28)

        fragmentShader: Qt.resolvedUrl(`${Quickshell.shellDir}/modules/background/aurora2.frag.qsb`) // desktop-extras-was:        fragmentShader: Qt.resolvedUrl(`${Quickshell.shellDir}/modules/background/aurora.frag.qsb`)
    }
}
