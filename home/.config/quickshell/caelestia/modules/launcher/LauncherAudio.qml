import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Services
import qs.services

// Beat and level data for the second launcher. Only runs while the launcher is open and an effect needs it.
Item {
    id: root

    property bool active: false
    property var levels: []
    property real bass: 0
    property real mid: 0
    property real beat: 0
    property real avg: 0
    property real cool: 0
    property real phase: 0
    property var mic: []
    readonly property string source: ExtrasState.vzSource

    // the microphone, so things also react to your voice and to anything the speakers do not play
    Process {
        running: root.active && root.source !== "output"
        command: ["python3", "-u", Quickshell.shellPath("modules/launcher/viz-mic.py"), ExtrasState.vzNs ? String(ExtrasState.vzNsAmt) : "0", String(ExtrasState.vzNsGate)]
        stdout: SplitParser {
            onRead: line => {
                if (line.startsWith("B "))
                    root.mic = line.slice(2).split(" ").map(Number);
            }
        }
    }

    Loader {
        active: root.active && root.source !== "mic"
        sourceComponent: ServiceRef {
            service: Audio.cava
        }
    }

    FrameAnimation {
        running: root.active
        onTriggered: {
            const dt = Math.min(frameTime, 0.05);
            const raw = root.source === "mic" ? [] : (Audio.cava.values ?? []);
            const mic = root.source === "output" ? [] : root.mic;
            const n = 64;
            const up = 1 - Math.exp(-26 * dt), down = 1 - Math.exp(-6 * dt);
            const next = new Array(n);
            for (let i = 0; i < n; i++) {
                let v = 0;
                if (raw.length > 0) {
                    const p = i / (n - 1) * (raw.length - 1);
                    const a = Math.floor(p), c = Math.min(raw.length - 1, a + 1);
                    v = Math.min(1, (raw[a] + (raw[c] - raw[a]) * (p - a)) * 1.3);
                }
                if (mic.length > 0) {
                    const q = i / (n - 1) * (mic.length - 1);
                    const a2 = Math.floor(q), c2 = Math.min(mic.length - 1, a2 + 1);
                    v = Math.max(v, Math.min(1, (mic[a2] + (mic[c2] - mic[a2]) * (q - a2)) * ExtrasState.vzMicSens));
                }
                const old = root.levels[i] ?? 0;
                next[i] = old + (v - old) * (v > old ? up : down);
            }
            let b = 0;
            for (let i = 0; i < 6; i++)
                b += next[i] / 6;
            root.bass = root.bass + (b - root.bass) * (b > root.bass ? 0.5 : 0.12);
            // a beat: the bass jumps well above its own recent average
            root.avg += (b - root.avg) * dt * 0.8;
            root.cool -= dt;
            if (root.cool <= 0 && b > 0.05 && b > root.avg * (1 + 0.9 / ExtrasState.launcherZoomSens) + 0.02) {
                root.beat = Math.min(1, 0.55 + b);
                root.cool = 0.14;
            }
            root.beat *= Math.exp(-dt * 7);
            let m = 0;
            for (let i = 6; i < 20; i++)
                m += next[i] / 14;
            root.mid = root.mid + (m - root.mid) * 0.2;
            root.levels = next;
            root.phase += dt * (0.6 + root.bass * 3);
        }
    }
}
