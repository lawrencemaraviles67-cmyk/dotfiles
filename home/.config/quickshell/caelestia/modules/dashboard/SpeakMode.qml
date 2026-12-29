pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia.Config
import qs.components
import qs.services

// Speak mode for the Chat tab: the chat hides, a Material You shape follows the voices, you talk, the AI answers out loud.
Rectangle {
    id: root

    required property Item chat

    property bool active: false
    property string phase: "idle" // listening, hearing, thinking, speaking, paused
    property real level: 0
    property real micLevel: 0
    property var env: []
    property double playStart: 0
    property string caption: ""
    property string error: ""
    property bool muted: false
    property real spin: 0
    property real pulse: 1
    property var cur: ({n: 1, depth: 0, sharp: 0, squash: 1})
    property string curName: "circle"

    readonly property var presets: ({
            circle: {n: 1, depth: 0, sharp: 0, squash: 1},
            cookie: {n: 9, depth: 0.075, sharp: 0, squash: 1},
            flower: {n: 6, depth: 0.2, sharp: 0, squash: 1},
            clover: {n: 4, depth: 0.26, sharp: 0, squash: 1},
            burst: {n: 12, depth: 0.15, sharp: 1, squash: 1},
            gem: {n: 6, depth: 0.17, sharp: 0.6, squash: 1},
            pill: {n: 2, depth: 0.05, sharp: 0, squash: 0.62},
            blob: {n: 3, depth: 0.13, sharp: 0, squash: 1},
            sunny: {n: 8, depth: 0.1, sharp: 1, squash: 1}
        })
    readonly property var enabled: {
        const l = Object.keys(presets).filter(k => ExtrasState["speakShape_" + k] !== false);
        return l.length ? l : ["circle"];
    }
    readonly property string runDir: root.chat.runDir

    anchors.fill: parent
    z: 60
    radius: 20
    color: Colours.palette.m3surfaceContainerHigh
    opacity: active ? 1 : 0
    visible: opacity > 0.01

    Behavior on opacity {
        NumberAnimation { duration: 240 }
    }

    // ---- control
    function start(): void {
        error = "";
        muted = false;
        active = true;
        chat.speakActive = true;
        pickShape(true);
        listen();
    }

    function stop(): void {
        active = false;
        chat.speakActive = false;
        lis.running = false;
        say.running = false;
        phase = "idle";
        level = 0;
    }

    function listen(): void {
        if (!active)
            return;
        if (muted) {
            phase = "paused";
            return;
        }
        chat.note = "";
        phase = "listening";
        lis.running = true;
    }

    function speak(text: string): void {
        if (!ExtrasState.speakVoiceOn) {
            listen();
            return;
        }
        caption = text;
        phase = "speaking";
        env = [];
        say.environment = ({
                TEXT: text,
                ENGINE: ExtrasState.speakEngine,
                ESV: ExtrasState.espeakVoice,
                ESS: String(ExtrasState.espeakSpeed),
                ESP: String(ExtrasState.espeakPitch),
                FKEY: ExtrasState.fishKey,
                FVOICE: ExtrasState.fishVoice,
                FMODEL: ExtrasState.fishModel
            });
        say.running = true;
    }

    Connections {
        target: root.chat

        function onHeard(text: string, err: string): void {
            if (!root.active)
                return;
            if (err) {
                root.error = err;
                root.phase = "paused";
                return;
            }
            if (!text.trim() || root.chat.busy) {
                root.listen();
                return;
            }
            root.caption = text;
            root.phase = "thinking";
            root.pickShape(false);
            root.chat.sendSpoken(text);
        }

        function onReplied(text: string, failed: bool): void {
            if (!root.active)
                return;
            if (failed) {
                root.error = text;
                root.phase = "paused";
            } else {
                root.speak(text);
            }
        }
    }

    Process {
        id: lis

        command: ["python3", "-u", Quickshell.shellPath("modules/dashboard/speak-listen.py"), root.runDir + "/caelestia-chat-voice.wav", String(ExtrasState.speakSilence), String(ExtrasState.speakMicSens)]
        stdout: SplitParser {
            onRead: line => {
                if (line.startsWith("L "))
                    root.micLevel = Number(line.slice(2)) || 0;
                else if (line === "S")
                    root.phase = "hearing";
                else if (line === "DONE") {
                    root.micLevel = 0;
                    root.phase = "thinking";
                    root.chat.transcribe();
                } else if (line.startsWith("ERR"))
                    root.error = line.slice(4);
            }
        }
        onExited: {
            if (root.active && (root.phase === "listening" || root.phase === "hearing")) {
                if (!root.error)
                    root.error = "The microphone stopped. Check it and press the mic button.";
                root.phase = "paused";
            }
        }
    }

    Process {
        id: say

        command: ["python3", "-u", Quickshell.shellPath("modules/dashboard/speak-say.py")]
        stdout: SplitParser {
            onRead: line => {
                if (line.startsWith("ENV ")) {
                    try {
                        root.env = JSON.parse(line.slice(4));
                    } catch (e) {
                        root.env = [];
                    }
                } else if (line === "PLAY")
                    root.playStart = Date.now();
                else if (line.startsWith("ERR"))
                    root.error = line.slice(4);
            }
        }
        onExited: {
            if (!root.active || root.phase !== "speaking")
                return;
            root.env = [];
            if (root.error)
                root.phase = "paused";
            else if (ExtrasState.speakAutoListen)
                root.listen();
            else
                root.phase = "paused";
        }
    }

    // ---- the shape
    function pickShape(first: bool): void {
        if (!ExtrasState.speakRandom && !first)
            return;
        const list = enabled;
        let name = ExtrasState.speakRandom ? list[Math.floor(Math.random() * list.length)] : (ExtrasState.speakFixed in presets ? ExtrasState.speakFixed : list[0]);
        if (list.length > 1 && name === curName && ExtrasState.speakRandom)
            name = list[(list.indexOf(name) + 1 + Math.floor(Math.random() * (list.length - 1))) % list.length];
        morph.target = name;
        morph.restart();
    }

    SequentialAnimation {
        id: morph

        property string target: "circle"

        NumberAnimation { target: root; property: "pulse"; to: 0; duration: 240; easing.type: Easing.InCubic }
        ScriptAction {
            script: {
                root.cur = root.presets[morph.target] ?? root.presets.circle;
                root.curName = morph.target;
            }
        }
        NumberAnimation { target: root; property: "pulse"; to: 1; duration: 520; easing.type: Easing.OutBack; easing.overshoot: 2.2 }
    }

    Timer {
        interval: Math.max(1500, ExtrasState.speakEvery * 1000)
        repeat: true
        running: root.active && ExtrasState.speakRandom
        onTriggered: root.pickShape(false)
    }

    FrameAnimation {
        running: root.active
        onTriggered: {
            let target = 0;
            if (root.phase === "speaking" && root.env.length) {
                const i = Math.floor((Date.now() - root.playStart) / 50);
                target = i >= 0 && i < root.env.length ? root.env[i] : 0;
            } else if (root.phase === "hearing")
                target = root.micLevel;
            else if (root.phase === "listening")
                target = root.micLevel * 0.25 + 0.04 + 0.03 * Math.sin(Date.now() / 600);
            else if (root.phase === "thinking")
                target = 0.2 + 0.14 * Math.sin(Date.now() / 220);
            else
                target = 0.02;
            target = Math.min(1.2, target * ExtrasState.speakReact);
            root.level += (target - root.level) * Math.min(1, frameTime * (target > root.level ? 18 : 7));
            root.spin += frameTime * ExtrasState.speakSpin * (0.35 + root.level * 2.2);
            shape.requestPaint();
        }
    }

    Canvas {
        id: shape

        readonly property real box: Math.min(root.width - 40, root.height - 150) * ExtrasState.speakSize

        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.max(10, (root.height - 110 - box) / 2)
        width: Math.max(10, box)
        height: Math.max(10, box)
        renderTarget: Canvas.FramebufferObject

        function col(i: int): color {
            const m = ExtrasState.speakColor;
            const p = Colours.palette;
            if (m === "secondary")
                return i === 0 ? p.m3secondary : p.m3primary;
            if (m === "tertiary")
                return i === 0 ? p.m3tertiary : p.m3secondary;
            if (m === "mix")
                return [p.m3primary, p.m3tertiary, p.m3secondary, p.m3primaryContainer][i % 4];
            return i === 0 ? p.m3primary : [p.m3tertiary, p.m3secondary, p.m3primaryContainer][(i - 1) % 3];
        }

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const w = width, h = height;
            const lv = root.level;
            const layers = ExtrasState.speakLayers;
            const c = root.cur;
            for (let l = layers - 1; l >= 0; l--) {
                const R = w * 0.3 * (1 - l * 0.16) * (1 + lv * 0.28) * root.pulse;
                const d = c.depth * ExtrasState.speakDepth * root.pulse * (0.55 + lv * 1.5);
                const sq = c.squash;
                ctx.save();
                ctx.translate(w / 2, h / 2);
                ctx.rotate(root.spin * (l % 2 ? -0.8 : 1) + l * 0.35);
                ctx.beginPath();
                const N = 200;
                for (let k = 0; k <= N; k++) {
                    const th = k / N * Math.PI * 2;
                    const ph = c.n * th;
                    const f = Math.cos(ph) * (1 - c.sharp) + (2 / Math.PI) * Math.asin(Math.cos(ph)) * c.sharp;
                    const r = R * (1 + d * f);
                    const x = r * Math.cos(th), y = r * Math.sin(th) * sq;
                    if (k === 0)
                        ctx.moveTo(x, y);
                    else
                        ctx.lineTo(x, y);
                }
                ctx.closePath();
                const col = shape.col(l);
                if (ExtrasState.speakGlow) {
                    ctx.shadowColor = Qt.alpha(col, 0.85);
                    ctx.shadowBlur = 18 + lv * 40;
                }
                ctx.fillStyle = Qt.alpha(col, l === 0 ? 1 : 0.5);
                ctx.fill();
                ctx.restore();
            }
        }
    }

    StyledText {
        id: status

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: cap.top
        anchors.bottomMargin: 4
        text: root.error ? root.error : root.phase === "listening" ? "Listening... just talk" : root.phase === "hearing" ? "Hearing you..." : root.phase === "thinking" ? "Thinking..." : root.phase === "speaking" ? "Speaking" : root.phase === "paused" ? (root.muted ? "Microphone is off" : "Paused. Press the microphone to talk") : ""
        color: root.error ? Colours.palette.m3error : Colours.palette.m3primary
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        width: root.width - 60
        font: Tokens.font.body.medium
    }

    StyledText {
        id: cap

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: btns.top
        anchors.bottomMargin: 8
        width: root.width - 80
        height: ExtrasState.speakCaption ? 36 : 0
        visible: ExtrasState.speakCaption
        text: root.caption
        elide: Text.ElideRight
        maximumLineCount: 2
        wrapMode: Text.WordWrap
        horizontalAlignment: Text.AlignHCenter
        color: Colours.palette.m3onSurfaceVariant
        font: Tokens.font.body.small
    }

    component RoundBtn: Rectangle {
        id: rb

        property string icon
        property bool on: false
        property color fill: Colours.palette.m3secondaryContainer
        property color ink: Colours.palette.m3onSecondaryContainer
        signal clicked

        width: 52
        height: 52
        radius: rbMa.pressed ? 10 : on ? 16 : 26
        color: fill
        scale: rbMa.pressed ? 0.92 : 1

        Behavior on radius {
            NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 2 }
        }
        Behavior on scale {
            NumberAnimation { duration: 160; easing.type: Easing.OutBack }
        }

        MaterialIcon {
            anchors.centerIn: parent
            text: rb.icon
            color: rb.ink
            fontStyle: Tokens.font.icon.size(24).build()
        }

        MouseArea {
            id: rbMa

            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: rb.clicked()
        }
    }


    Row {
        id: btns

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 16
        spacing: 14

        RoundBtn {
            icon: root.muted ? "mic_off" : "mic"
            on: root.muted
            fill: root.muted ? Colours.palette.m3errorContainer : Colours.palette.m3primaryContainer
            ink: root.muted ? Colours.palette.m3onErrorContainer : Colours.palette.m3onPrimaryContainer
            onClicked: {
                root.error = "";
                if (root.phase === "paused" && !root.muted) {
                    root.listen();
                    return;
                }
                root.muted = !root.muted;
                if (root.muted) {
                    lis.running = false;
                    if (root.phase === "listening" || root.phase === "hearing")
                        root.phase = "paused";
                } else if (root.phase === "paused")
                    root.listen();
            }
        }

        RoundBtn {
            visible: root.phase === "speaking"
            icon: "skip_next"
            onClicked: say.running = false
        }

        RoundBtn {
            icon: "close"
            fill: Colours.palette.m3errorContainer
            ink: Colours.palette.m3onErrorContainer
            onClicked: root.stop()
        }
    }

    // keeps clicks from reaching the chat underneath
    MouseArea {
        anchors.fill: parent
        z: -1
    }
}
