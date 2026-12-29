import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Caelestia.Services
import qs.services

// Earbang protection + Scroll Lock beat pulse
Scope {
    id: root

    // ---------- earbang ----------
    readonly property var sink: Audio.sink
    property string lastSink: ""

    function clamp(): void {
        const a = Audio.sink?.audio;
        if (ExtrasState.earbang && a && a.volume > ExtrasState.maxVolume + 0.005)
            a.volume = ExtrasState.maxVolume;
    }

    onSinkChanged: {
        const name = sink?.name ?? "";
        if (!name)
            return;
        if (lastSink && name !== lastSink && ExtrasState.earbang && ExtrasState.dropOnSwitch)
            settle.restart();
        lastSink = name;
        Qt.callLater(clamp);
    }

    Component.onCompleted: lastSink = sink?.name ?? ""

    property Timer settle: Timer {
        interval: 400
        onTriggered: {
            const a = Audio.sink?.audio;
            if (a && ExtrasState.earbang)
                a.volume = Math.min(a.volume, ExtrasState.safeVolume, ExtrasState.maxVolume);
        }
    }

    property Connections volumeWatch: Connections {
        target: Audio
        function onVolumeChanged(): void {
            Qt.callLater(root.clamp);
        }
    }

    property Connections settingWatch: Connections {
        target: ExtrasState
        function onEarbangChanged(): void {
            root.clamp();
        }
        function onMaxVolumeChanged(): void {
            root.clamp();
        }
    }

    // ---------- scroll lock ----------
    readonly property bool pulsing: ExtrasState.numlock
    readonly property bool audioMode: ExtrasState.numAudio
    readonly property bool realToggle: ExtrasState.numlock && ExtrasState.numlockReal && !ExtrasState.numAudio
    readonly property string device: ExtrasState.ledDevice
    property var prev: []
    property var history: []
    property double lastBeat: 0
    property double litSince: 0
    property bool lit: false
    property int flips: 0

    // $0 final state, $1 device, $2 keyboard name, then on/off second pairs for the fade.
    // No device picked: every Scroll Lock light. Picked: that one, found by keyboard
    // name if its inputN number changed. A newer call takes the token and stops older fades.
    readonly property string ledScript: 'v="$0"; d="$1"; n="$2"; shift 2; f="${XDG_RUNTIME_DIR:-/tmp}/caelestia-scrolllock"; echo $$ > "$f"; if [ -n "$d" ] && [ "$(cat "/sys/class/leds/$d/device/name" 2>/dev/null)" != "$n" ]; then d=""; fi; L=""; for l in /sys/class/leds/*::scrolllock; do [ -e "$l" ] || continue; if [ -n "$d" ]; then [ "${l##*/}" = "$d" ] || continue; elif [ -n "$n" ]; then [ "$(cat "$l/device/name" 2>/dev/null)" = "$n" ] || continue; fi; L="$L ${l##*/}"; done; mine() { c=""; read -r c < "$f"; [ "$c" = "$$" ]; }; put() { mine || exit 0; for x in $L; do brightnessctl -q -d "$x" set "$1"; done; }; while [ $# -ge 2 ]; do [ "$1" = 0 ] || { put 1; sleep "$1"; }; [ "$2" = 0 ] || { put 0; sleep "$2"; }; shift 2; done; put "$v"; sleep 0.06; put "$v"'

    function ramp(from: real, to: real): var {
        const step = ExtrasState.fadeStep;
        const count = Math.max(4, Math.round(ExtrasState.fadeMs / step));
        const out = [];
        for (let i = 1; i <= count; i++) {
            // squared, because eyes are much more sensitive at the dim end
            const duty = Math.pow(from + (to - from) * i / count, 2);
            let on = step * duty;
            if (on < 1.5)
                on = 0;
            else if (step - on < 1.5)
                on = step;
            out.push(on ? (on / 1000).toFixed(4) : "0", step - on ? ((step - on) / 1000).toFixed(4) : "0");
        }
        return out;
    }

    function led(value: string, pairs: var): void {
        Quickshell.execDetached(["sh", "-c", ledScript, value, ExtrasState.ledDevice, ExtrasState.ledLabel].concat(pairs ?? []));
    }

    function restoreLed(): void {
        lit = false;
        led("0");
    }

    function flipKey(): void {
        Quickshell.execDetached(["ydotool", "key", "70:1", "70:0"]);
        flips++;
    }

    function feedLevel(values: var, now: double): void {
        const top = Array.from(values).sort((x, y) => y - x).slice(0, Math.max(1, Math.round(values.length / 4)));
        const level = top.reduce((t, v) => t + v, 0) / top.length;
        const limit = ExtrasState.numThreshold * (lit ? 0.8 : 1);
        const want = level > limit;
        const hold = ExtrasState.numFade ? ExtrasState.fadeMs : 70;
        if (want === lit || now - litSince < hold)
            return;
        lit = want;
        litSince = now;
        if (ExtrasState.numFade)
            led(want ? "1" : "0", want ? ramp(0, 1) : ramp(1, 0));
        else
            led(want ? "1" : "0");
    }

    // onset detection: how much the low end *rose* since the last sample,
    // compared to how much it has been rising lately
    function feedBeat(values: var, now: double): void {
        const n = Math.min(values.length, Math.max(4, Math.round(values.length * 0.2)));
        const cur = Array.from(values).slice(0, n);
        let flux = 0;
        if (prev.length === n)
            for (let i = 0; i < n; i++)
                flux += Math.max(0, cur[i] - prev[i]) / n;
        prev = cur;

        let mean = 0, dev = 0;
        const h = history;
        for (const x of h)
            mean += x / h.length;
        for (const x of h)
            dev += (x - mean) * (x - mean) / h.length;
        const s = ExtrasState.numSensitivity;
        const limit = Math.max(0.02 + 0.06 * (1 - s), mean + (2.4 - 2 * s) * Math.sqrt(dev));
        const gap = realToggle ? 300 : 160;
        if (flux > limit && now - lastBeat > gap) {
            lastBeat = now;
            if (realToggle)
                flipKey();
            else if (ExtrasState.numFade) {
                off.stop();
                led("0", [(ExtrasState.pulseMs / 1000).toFixed(3), "0"].concat(ramp(1, 0)));
            } else {
                led("1");
                off.restart();
            }
            idle.restart();
        }
        h.push(flux);
        if (h.length > 45)
            h.shift();
    }

    function feed(values: var, now: double): void {
        if (!values || values.length === 0)
            return;
        if (audioMode)
            feedLevel(values, now);
        else
            feedBeat(values, now);
    }

    onRealToggleChanged: {
        // leave Scroll Lock the way we found it
        if (!realToggle && flips % 2 === 1)
            flipKey();
        if (!realToggle)
            flips = 0;
    }

    onAudioModeChanged: {
        off.stop();
        idle.stop();
        if (pulsing)
            restoreLed();
    }

    onDeviceChanged: {
        // don't leave the previous keyboard lit
        lit = false;
        if (pulsing)
            Quickshell.execDetached(["sh", "-c", 'for l in /sys/class/leds/*::scrolllock; do [ -e "$l" ] && brightnessctl -q -d "${l##*/}" set 0; done']);
    }

    onPulsingChanged: {
        if (!pulsing) {
            off.stop();
            idle.stop();
            restoreLed();
        }
    }

    property Timer off: Timer {
        interval: ExtrasState.pulseMs
        onTriggered: root.led("0")
    }

    property Timer idle: Timer {
        interval: 1500
        onTriggered: root.restoreLed()
    }

    property Timer sampler: Timer {
        interval: 30
        repeat: true
        running: root.pulsing
        onTriggered: root.feed(Audio.cava.values, Date.now())
    }

    // ---------- screenshake ----------
    property var shakePrev: []
    property var shakeHistory: []
    property double shakeBeat: 0
    property real impulse: 0

    function feedShake(values: var, now: double): void {
        if (!values || values.length === 0)
            return;
        const n = Math.min(values.length, Math.max(4, Math.round(values.length * 0.2)));
        const cur = Array.from(values).slice(0, n);
        let flux = 0;
        if (shakePrev.length === n)
            for (let i = 0; i < n; i++)
                flux += Math.max(0, cur[i] - shakePrev[i]) / n;
        shakePrev = cur;
        const h = shakeHistory;
        let mean = 0, dev = 0;
        for (const x of h)
            mean += x / h.length;
        for (const x of h)
            dev += (x - mean) * (x - mean) / h.length;
        const s = ExtrasState.shakeSensitivity;
        const limit = Math.max(0.02 + 0.06 * (1 - s), mean + (2.4 - 2 * s) * Math.sqrt(dev));
        if (flux > limit && now - shakeBeat > 160) {
            shakeBeat = now;
            impulse = Math.min(1, 0.55 + flux * 3);
        }
        h.push(flux);
        if (h.length > 45)
            h.shift();
    }

    function stepShake(): void {
        const a = impulse * ExtrasState.shakeStrength;
        ExtrasState.shakeX = (Math.random() * 2 - 1) * a;
        ExtrasState.shakeY = (Math.random() * 2 - 1) * a;
        impulse *= 0.84;
        if (impulse < 0.02) {
            impulse = 0;
            ExtrasState.shakeX = 0;
            ExtrasState.shakeY = 0;
        }
    }

    property Timer shakeSampler: Timer {
        interval: 30
        repeat: true
        running: ExtrasState.shake
        onTriggered: root.feedShake(Audio.cava.values, Date.now())
        onRunningChanged: if (!running) {
            root.impulse = 0;
            ExtrasState.shakeX = 0;
            ExtrasState.shakeY = 0;
        }
    }

    // ---------- zoom visualiser ----------
    property Timer zoomSampler: Timer {
        interval: 33
        repeat: true
        running: (ExtrasState.zoomViz || ExtrasState.vidGlow) && !ExtrasState.ultraPerf
        onRunningChanged: if (!running) {
            ExtrasState.zoomPulse = 0;
            ExtrasState.bassNow = 0;
        }
        onTriggered: {
            const v = Audio.cava.values;
            let b = 0;
            if (v && v.length > 0) {
                const n = Math.max(3, Math.round(v.length * 0.15));
                for (let i = 0; i < n; i++)
                    b += v[i] / n;
            }
            const zt = ExtrasState.zoomViz ? Math.min(1, b * ExtrasState.zoomVizSens) * ExtrasState.zoomVizAmt : 0;
            const zc = ExtrasState.zoomPulse;
            ExtrasState.zoomPulse = zc + (zt - zc) * (zt > zc ? 0.55 : ExtrasState.zoomVizDecay);
            const gt = ExtrasState.vidGlow ? Math.min(1, b * ExtrasState.vidGlowSens) : 0;
            const gc = ExtrasState.bassNow;
            ExtrasState.bassNow = gc + (gt - gc) * (gt > gc ? 0.5 : 0.12);
        }
    }

    property Timer shakeMotion: Timer {
        interval: 16
        repeat: true
        running: ExtrasState.shake && root.impulse > 0
        onTriggered: root.stepShake()
    }

    // ---------- privacy ----------
    readonly property bool privacy: ExtrasState.privacy
    readonly property string privacyScript: Quickshell.shellPath("modules/background/privacy.py")
    property bool privacyWasOn: false

    onPrivacyChanged: {
        if (privacy) {
            privacyWasOn = true;
            privacyOff.running = false;
            ExtrasState.privacyStatus = "Turning on...";
            privacyOn.running = true;
        } else if (privacyWasOn) {
            privacyWasOn = false;
            privacyOn.running = false;
            privacyOff.running = true;
        }
    }

    property Process privacyOn: Process {
        command: ["python3", root.privacyScript, "on"]
        stdout: StdioCollector {
            onStreamFinished: if (ExtrasState.privacy)
                ExtrasState.privacyStatus = text.trim()
        }
    }

    property Process privacyWatch: Process {
        running: ExtrasState.privacy
        command: ["python3", root.privacyScript, "watch"]
    }

    property Process privacyOff: Process {
        command: ["python3", root.privacyScript, "off"]
        stdout: StdioCollector {
            onStreamFinished: if (!ExtrasState.privacy)
                ExtrasState.privacyStatus = text.trim() === "Off" ? "" : text.trim()
        }
    }

    // a config reload drops rules added at runtime
    property Connections hyprWatch: Connections {
        target: Hyprland
        function onRawEvent(event: var): void {
            if (event.name === "configreloaded" && ExtrasState.privacy)
                root.privacyOn.running = true;
        }
    }

    property IpcHandler privacyIpc: IpcHandler {
        target: "privacy"

        function toggle(): void {
            ExtrasState.privacy = !ExtrasState.privacy;
        }
    }

    property LazyLoader cavaRef: LazyLoader {
        active: (root.pulsing || ExtrasState.shake || ExtrasState.zoomViz || ExtrasState.vidGlow) && !ExtrasState.ultraPerf

        ServiceRef {
            service: Audio.cava
        }
    }
}
