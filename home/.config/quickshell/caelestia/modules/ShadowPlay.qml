pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import Caelestia.Config
import qs.components
import qs.services
import qs.modules.launcher

// Material You shadowplay: a spinning, wavy circle on any edge or corner that opens into a
// capture, media and clock panel. Record with gpu-screen-recorder, screenshots, instant replay,
// media player with lyrics and a visualiser, stopwatch, timer and alarm clock.
Scope {
    id: root

    readonly property bool on: ExtrasState.shadowplay
    property bool expanded: false
    property bool recording: false
    property bool replaying: false
    property int recSecs: 0
    property string status: ""
    property bool shotHide: false
    property int tab: 0
    property real seed: 0
    property bool autoShown: false
    readonly property bool hidden: ExtrasState.spHide
    onExpandedChanged: if (expanded)
        seed = Math.random() * 100

    // clocks
    property real swMs: 0
    property bool swRun: false
    property real swStamp: 0
    property int tmSet: 300
    property real tmEnd: 0
    property bool tmRun: false
    property int tmLeft: 300
    property bool ringing: false
    property string ringWhat: ""
    property string lastAlarm: ""

    // shape motion, shared by every wavy shape
    property real spin: 0
    property real wob: 0

    readonly property string home: Quickshell.env("HOME")
    readonly property string dir: ExtrasState.spDir || (home + "/Videos/ShadowPlay")
    readonly property var player: Players.active

    function pad(n: int): string {
        return (n < 10 ? "0" : "") + n;
    }

    function mmss(s: int): string {
        return pad(Math.floor(s / 60)) + ":" + pad(s % 60);
    }

    LauncherAudio {
        id: audio

        active: root.on
    }

    FrameAnimation {
        running: root.on
        onTriggered: {
            const dt = Math.min(frameTime, 0.05);
            root.spin += dt * (0.5 + audio.bass * 2.6 + (root.recording ? 0.8 : 0) + (root.ringing ? 4 : 0));
            root.wob += dt * 2.2;
        }
    }

    // ---------------------------------------------------------- recording
    Process {
        id: rec

        command: ["sh", "-c", 'command -v gpu-screen-recorder >/dev/null || { echo MISSING; exit 3; }; mkdir -p "$D"; f="$D/shadowplay-$(date +%Y%m%d-%H%M%S).mp4"; echo "$f" > "$RUN/sp-last"; exec gpu-screen-recorder -w "$SRC" -f "$FPS" -a "$AUDIO" -q "$Q" -c mp4 -o "$f"']
        onRunningChanged: {
            if (running) {
                root.recording = true;
                root.recSecs = 0;
                root.status = "Recording";
            } else {
                root.recording = false;
                if (root.status === "Recording") {
                    root.status = "Saved";
                    Quickshell.execDetached(["sh", "-c", 'f=$(cat "$XDG_RUNTIME_DIR/sp-last" 2>/dev/null); notify-send -a Shadowplay -i video-x-generic "Recording saved" "$f"']);
                }
            }
        }
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.indexOf("MISSING") >= 0)
                    root.status = "Install gpu-screen-recorder first";
            }
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.recording
        onTriggered: root.recSecs++
    }

    function env(): var {
        return ({D: dir, RUN: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp", SRC: ExtrasState.spSource, FPS: String(Math.round(ExtrasState.spFps)), AUDIO: ExtrasState.spAudio, Q: ExtrasState.spQuality, SECS: String(Math.round(ExtrasState.spReplaySecs))});
    }

    function toggleRecord(): void {
        if (recording) {
            rec.signal(2);
            return;
        }
        rec.environment = env();
        rec.running = true;
    }

    Process {
        id: rep

        command: ["sh", "-c", 'command -v gpu-screen-recorder >/dev/null || { echo MISSING; exit 3; }; mkdir -p "$D/Replays"; exec gpu-screen-recorder -w "$SRC" -f "$FPS" -a "$AUDIO" -q "$Q" -c mp4 -r "$SECS" -o "$D/Replays"']
        onRunningChanged: {
            root.replaying = running;
            if (!running && root.status === "Replay is on")
                root.status = "";
        }
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.indexOf("MISSING") >= 0)
                    root.status = "Install gpu-screen-recorder first";
            }
        }
    }

    function toggleReplay(): void {
        if (replaying) {
            rep.signal(2);
            return;
        }
        rep.environment = env();
        rep.running = true;
        status = "Replay is on";
    }

    function saveReplay(): void {
        if (!replaying) {
            status = "Turn the replay buffer on first";
            return;
        }
        rep.signal(10);
        status = "Replay saved";
        Quickshell.execDetached(["notify-send", "-a", "Shadowplay", "-i", "video-x-generic", "Replay saved", "The last " + Math.round(ExtrasState.spReplaySecs) + " seconds are in " + dir + "/Replays"]);
    }

    Process {
        id: shot

        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim())
                    root.status = "Screenshot failed: " + text.trim().slice(0, 50);
            }
        }
        onRunningChanged: {
            if (!running) {
                root.shotHide = false;
                if (root.status === "Taking screenshot")
                    root.status = "Screenshot saved and copied";
            }
        }
    }

    Timer {
        id: shotDelay

        property bool region: false

        interval: 450
        onTriggered: {
            shot.environment = ({G: region ? "1" : ""});
            shot.command = ["sh", "-c", 'd="$HOME/Pictures/Screenshots"; mkdir -p "$d"; f="$d/shadowplay-$(date +%Y%m%d-%H%M%S).png"; if [ -n "$G" ]; then g=$(slurp) || exit 0; grim -g "$g" "$f"; else grim "$f"; fi && { wl-copy < "$f"; notify-send -a Shadowplay -i "$f" "Screenshot saved" "$f"; }'];
            shot.running = true;
        }
    }

    function screenshot(region: bool): void {
        status = "Taking screenshot";
        shotHide = true;
        shotDelay.region = region;
        shotDelay.restart();
    }

    // ---------------------------------------------------------- clocks
    function ring(what: string): void {
        ringWhat = what;
        ringing = true;
        expanded = false;
        Quickshell.execDetached(["notify-send", "-u", "critical", "-a", "Shadowplay", "-i", "alarm-clock", what, "Tap the circle to stop"]);
        sound.running = false;
        sound.running = true;
    }

    Process {
        id: sound

        command: ["sh", "-c", 'for i in 1 2 3; do for f in /usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga /usr/share/sounds/freedesktop/stereo/complete.oga; do [ -f "$f" ] && { pw-play "$f" 2>/dev/null || paplay "$f" 2>/dev/null; break; }; done; sleep 0.5; done']
    }

    function dismiss(): void {
        ringing = false;
        sound.running = false;
    }

    Timer {
        interval: 100
        repeat: true
        running: root.on && (root.swRun || root.tmRun || ExtrasState.spAlarmOn)
        onTriggered: {
            const now = Date.now();
            if (root.swRun) {
                root.swMs += now - root.swStamp;
                root.swStamp = now;
            }
            if (root.tmRun) {
                const left = Math.max(0, Math.ceil((root.tmEnd - now) / 1000));
                root.tmLeft = left;
                if (left <= 0) {
                    root.tmRun = false;
                    root.tmLeft = root.tmSet;
                    root.ring("Timer finished");
                }
            }
            if (ExtrasState.spAlarmOn) {
                const d = new Date();
                const k = root.pad(d.getHours()) + ":" + root.pad(d.getMinutes());
                if (k === ExtrasState.spAlarm && root.lastAlarm !== k + d.getDate()) {
                    root.lastAlarm = k + d.getDate();
                    root.ring("Alarm " + k);
                }
            }
        }
    }

    function swToggle(): void {
        swStamp = Date.now();
        swRun = !swRun;
    }

    function tmToggle(): void {
        if (tmRun) {
            tmRun = false;
            tmSet = tmLeft;
        } else {
            tmEnd = Date.now() + tmLeft * 1000;
            tmRun = true;
        }
    }

    function tmAdd(m: int): void {
        if (tmRun)
            return;
        tmSet = Math.max(10, tmSet + m * 60);
        tmLeft = tmSet;
    }

    function alarmShift(h: int, m: int): void {
        const p = ExtrasState.spAlarm.split(":").map(Number);
        let t = ((p[0] || 0) * 60 + (p[1] || 0) + h * 60 + m) % 1440;
        if (t < 0)
            t += 1440;
        ExtrasState.spAlarm = pad(Math.floor(t / 60)) + ":" + pad(t % 60);
    }

    IpcHandler {
        function toggle(): void {
            root.expanded = !root.expanded;
        }
        function record(): void {
            root.toggleRecord();
        }
        function screenshot(): void {
            root.screenshot(false);
        }
        function replay(): void {
            root.saveReplay();
        }
        // qs ipc call shadowplay hide / show / toggleHide
        function hide(): void {
            ExtrasState.spHide = true;
        }
        function show(): void {
            ExtrasState.spHide = false;
        }
        function toggleHide(): void {
            ExtrasState.spHide = !ExtrasState.spHide;
        }

        target: "shadowplay"
    }

    // ---------------------------------------------------------- shapes
    component Wavy: Canvas {
        id: w

        property int lobes: 8
        property real amp: 0.08
        property real rot: 0
        property color fill: "white"
        property real fillAlpha: 1

        onLobesChanged: requestPaint()
        onAmpChanged: requestPaint()
        onRotChanged: requestPaint()
        onFillChanged: requestPaint()
        onWidthChanged: requestPaint()

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const cx = width / 2, cy = height / 2, R = Math.min(width, height) / 2 * (1 - amp) - 1;
            ctx.beginPath();
            for (let i = 0; i <= 120; i++) {
                const a = i / 120 * Math.PI * 2;
                const r = R * (1 + amp * Math.cos(lobes * a));
                const x = cx + Math.cos(a + rot) * r, y = cy + Math.sin(a + rot) * r;
                i === 0 ? ctx.moveTo(x, y) : ctx.lineTo(x, y);
            }
            ctx.closePath();
            ctx.fillStyle = Qt.alpha(fill, fillAlpha).toString();
            ctx.fill();
        }
    }

    // a round Material You button that squeezes into a different shape when pressed or switched on
    component ExpBtn: Item {
        id: b

        property string icon
        property string label
        property bool active: false
        property color fill: Colours.palette.m3secondaryContainer
        property color ink: Colours.palette.m3onSecondaryContainer
        property color fillOn: Colours.palette.m3primary
        property color inkOn: Colours.palette.m3onPrimary
        property int iconSize: 26
        signal clicked

        readonly property real k: ExtrasState.spBtnScale
        implicitWidth: 72 * k
        implicitHeight: 72 * k

        Rectangle {
            id: face

            anchors.fill: parent
            radius: ma.pressed ? 10 : b.active ? 18 : Math.min(width, height) / 2
            color: b.active ? b.fillOn : b.fill
            scale: ma.pressed ? 0.9 : ma.containsMouse ? 1.05 : 1

            Behavior on radius {
                NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 2 }
            }
            Behavior on scale {
                NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 2.5 }
            }
            Behavior on color {
                ColorAnimation { duration: 220 }
            }

            Column {
                anchors.centerIn: parent
                spacing: 2

                MaterialIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: b.icon !== ""
                    text: b.icon
                    color: b.active ? b.inkOn : b.ink
                    fontStyle: Tokens.font.icon.size(Math.round(b.iconSize * b.k)).build()
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: b.label !== ""
                    text: b.label
                    color: b.active ? b.inkOn : b.ink
                    font.family: "Rubik"
                    font.pixelSize: 11
                }
            }
        }

        MouseArea {
            id: ma

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: b.clicked()
        }
    }

    // ---------------------------------------------------------- the window
    Variants {
        model: root.on ? Quickshell.screens.filter(s => s.name === (Hyprland.focusedMonitor?.name ?? s.name)) : []

        PanelWindow {
            id: win

            required property var modelData

            screen: modelData
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "caelestia-shadowplay"
            mask: Region {
                item: ExtrasState.spBackdrop > 0.01 && root.expanded ? dimmer : box
            }

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            Rectangle {
                id: dimmer

                anchors.fill: parent
                color: "black"
                opacity: ExtrasState.spBackdrop * box.open
                visible: opacity > 0.005

                MouseArea {
                    anchors.fill: parent
                    enabled: root.expanded
                    onClicked: root.expanded = false
                }
            }

            Item {
                id: box

                readonly property string pos: ExtrasState.spPos
                readonly property real fab: ExtrasState.spFab
                readonly property real ew: Math.min(ExtrasState.spW, win.width - 48)
                readonly property real eh: Math.min(ExtrasState.spH, win.height - 48)
                // 0 = just the circle, 1 = fully open
                property real plain: root.expanded ? 1 : 0
                property real fl: root.expanded ? 1 : 0
                readonly property bool fluid: ExtrasState.spAnim === "fluid"
                readonly property real open: fluid ? fl : plain
                readonly property real rv: open

                // the same shapes for the same seed, a new set every time it opens
                function rnd(i: int, k: int): real {
                    const s = Math.sin((i + 1) * 127.1 + k * 311.7 + root.seed * 74.7) * 43758.5453;
                    return s - Math.floor(s);
                }

                function reveal(i: int): real {
                    return Math.max(0, Math.min(1, (rv - 0.35 - i * 0.07) / 0.35));
                }

                width: Math.max(fab * 0.5, fab + (ew - fab) * open)
                height: Math.max(fab * 0.5, fab + (eh - fab) * open)
                readonly property bool tucked: ExtrasState.spAutoHide && !root.expanded && !hov.hovered && !root.recording && !root.ringing && !peek.running
                property real tuck: tucked ? 1 : 0
                readonly property real slide: tuck * (fab - ExtrasState.spPeek)
                readonly property bool toLeft: pos.indexOf("left") >= 0
                readonly property bool toRight: pos.indexOf("right") >= 0
                readonly property bool toTop: pos.indexOf("top") === 0 && !toLeft && !toRight
                x: (toLeft ? ExtrasState.spMargin - slide : toRight ? win.width - width - ExtrasState.spMargin + slide : (win.width - width) / 2)
                y: (toLeft || toRight) ? (pos.indexOf("top") === 0 ? ExtrasState.spMargin : pos.indexOf("bottom") === 0 ? win.height - height - ExtrasState.spMargin : (win.height - height) / 2) : (toTop ? ExtrasState.spMargin - slide : win.height - height - ExtrasState.spMargin + slide)
                opacity: root.shotHide || (root.hidden && !root.expanded) ? 0 : 1
                visible: opacity > 0.01 || root.expanded

                Behavior on tuck {
                    NumberAnimation { duration: 420; easing.type: Easing.OutCubic }
                }

                HoverHandler {
                    id: hov
                }

                // stays out for a moment after the mouse leaves
                Timer {
                    id: peek

                    interval: ExtrasState.spAutoHideMs
                }
                Connections {
                    function onHoveredChanged(): void {
                        if (!hov.hovered)
                            peek.restart();
                    }

                    target: hov
                }

                Behavior on plain {
                    enabled: !box.fluid
                    NumberAnimation {
                        duration: ExtrasState.spAnim === "none" ? 0 : ExtrasState.spAnimMs
                        easing.type: ExtrasState.spAnim === "smooth" ? Easing.InOutCubic : ExtrasState.spAnim === "snappy" ? Easing.OutQuart : Easing.OutBack
                        easing.overshoot: 1.25
                    }
                }
                Behavior on fl {
                    enabled: box.fluid
                    SpringAnimation {
                        spring: 3.2 * 620 / Math.max(200, ExtrasState.spAnimMs)
                        damping: 0.2
                        epsilon: 0.0005
                    }
                }
                Behavior on opacity {
                    NumberAnimation { duration: 80 }
                }

                // the shadow sits behind the card on its own, so it never bleeds through the text
                RectangularShadow {
                    visible: ExtrasState.spShadow > 0.01
                    anchors.fill: card
                    radius: card.radius
                    blur: 36
                    offset.y: 8
                    spread: 0
                    color: Qt.alpha("black", ExtrasState.spShadow * Math.min(1, box.open * 1.6))
                }

                // card
                Rectangle {
                    id: card

                    anchors.fill: parent
                    radius: Math.min(width, height) / 2 + (ExtrasState.spRadius - Math.min(width, height) / 2) * box.open
                    color: Qt.alpha(Colours.palette.m3surfaceContainerHigh, ExtrasState.spBgOp * Math.min(1, box.open * 1.6))
                    border.width: 1
                    border.color: Qt.alpha(Colours.palette.m3primary, 0.25 * box.open)
                    visible: box.open > 0.02
                }

                // soft shapes drifting behind everything
                Repeater {
                    model: box.open > 0.4 ? ExtrasState.spShapes : 0

                    Wavy {
                        id: sh

                        required property int index
                        readonly property real r1: box.rnd(index, 1)
                        readonly property real r2: box.rnd(index, 2)
                        readonly property real r3: box.rnd(index, 3)
                        readonly property real r4: box.rnd(index, 4)
                        readonly property real r5: box.rnd(index, 5)

                        width: 36 + r1 * 150
                        height: width
                        lobes: 4 + Math.floor(r2 * 9)
                        amp: 0.06 + r3 * 0.14
                        fill: [Colours.palette.m3primary, Colours.palette.m3tertiary, Colours.palette.m3secondary, Colours.palette.m3primaryContainer, Colours.palette.m3tertiaryContainer][Math.floor(r4 * 5)]
                        fillAlpha: ExtrasState.spShapesAlpha * (0.5 + r5 * 0.5)
                        x: r2 * (box.width - width) + Math.sin(root.wob * (0.25 + r3 * 0.4) + index) * 18
                        y: r5 * (box.height - height) + Math.cos(root.wob * (0.2 + r1 * 0.35) + index) * 16
                        rotation: root.spin * (r4 - 0.5) * 40
                        opacity: box.reveal(0)
                    }
                }

                // ---- the circle (always there, it is the header when open)
                Item {
                    id: fab

                    readonly property real sz: ExtrasState.spFab - 24 * box.open
                    readonly property color tone: root.ringing ? Colours.palette.m3tertiary : root.recording ? Colours.palette.m3error : Colours.palette.m3primary

                    width: sz
                    height: sz
                    x: (1 - box.open) * ((box.width - sz) / 2) + box.open * 22
                    y: (1 - box.open) * ((box.height - sz) / 2) + box.open * 18

                    transform: Translate {
                        x: root.ringing ? Math.sin(root.wob * 30) * 5 : 0
                    }

                    Wavy {
                        anchors.fill: parent
                        lobes: root.recording ? 12 : 8
                        amp: 0.06 + audio.beat * 0.07 + audio.bass * 0.05
                        rot: root.spin
                        fill: fab.tone
                        fillAlpha: 0.95
                    }

                    Wavy {
                        anchors.centerIn: parent
                        width: parent.width * 0.78
                        height: width
                        lobes: 6
                        amp: 0.05 + audio.mid * 0.06
                        rot: -root.spin * 1.4
                        fill: root.recording ? Colours.palette.m3errorContainer : root.ringing ? Colours.palette.m3tertiaryContainer : Colours.palette.m3primaryContainer
                    }

                    // album art as a spinning disc
                    Item {
                        id: disc

                        anchors.centerIn: parent
                        width: parent.width * 0.5
                        height: width
                        rotation: root.spin * 57.3 * 0.4
                        visible: art.status === Image.Ready && !root.recording && !root.ringing

                        Image {
                            id: art

                            anchors.fill: parent
                            source: root.player?.trackArtUrl ?? ""
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            visible: false
                            layer.enabled: true
                        }

                        Rectangle {
                            id: artMask

                            anchors.fill: parent
                            radius: width / 2
                            visible: false
                            layer.enabled: true
                        }

                        MultiEffect {
                            anchors.fill: parent
                            source: art
                            maskEnabled: true
                            maskSource: artMask
                        }
                    }

                    MaterialIcon {
                        anchors.centerIn: parent
                        visible: !disc.visible && !root.recording
                        text: root.ringing ? "alarm_on" : root.player ? "music_note" : "videocam"
                        color: root.ringing ? Colours.palette.m3onTertiaryContainer : Colours.palette.m3onPrimaryContainer
                        fontStyle: Tokens.font.icon.size(Math.round(fab.sz * 0.3)).build()
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: root.recording
                        text: root.mmss(root.recSecs)
                        color: Colours.palette.m3onErrorContainer
                        font.family: "Rubik"
                        font.weight: Font.Bold
                        font.pixelSize: Math.round(fab.sz * 0.2)
                        scale: 1 + audio.beat * 0.12
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: {
                            if (ExtrasState.spOpen === "hover" && !root.ringing)
                                root.expanded = true;
                        }
                        onClicked: {
                            if (root.ringing)
                                root.dismiss();
                            else
                                root.expanded = !root.expanded;
                        }
                    }
                }

                // ---- the open panel
                Item {
                    id: panel

                    anchors.fill: parent
                    anchors.margins: 22
                    visible: box.open > 0.4

                    // title next to the circle
                    Column {
                        x: 84 + 8
                        y: 22
                        width: parent.width - x - 44
                        spacing: 2
                        opacity: box.reveal(0)
                        transform: Translate { y: (1 - box.reveal(0)) * 18 }

                        Text {
                            width: parent.width
                            text: root.player?.trackTitle || "Shadowplay"
                            color: Colours.palette.m3onSurface
                            elide: Text.ElideRight
                            font.family: "Rubik"
                            font.pixelSize: 19
                            font.weight: Font.DemiBold
                        }
                        Text {
                            width: parent.width
                            text: root.player ? (root.player.trackArtist || root.player.trackAlbum || "") : "Record, capture and keep time"
                            color: Colours.palette.m3onSurfaceVariant
                            elide: Text.ElideRight
                            font.family: "Rubik"
                            font.pixelSize: 13
                        }
                    }

                    ExpBtn {
                        anchors.right: parent.right
                        anchors.top: parent.top
                        width: 38
                        height: 38
                        icon: "close"
                        iconSize: 20
                        opacity: box.reveal(0)
                        onClicked: root.expanded = false
                    }

                    Column {
                        id: stack

                        x: 0
                        y: 100
                        width: parent.width
                        spacing: 12

                        // lyric line
                        Item {
                            width: parent.width
                            height: 44
                            visible: ExtrasState.spMedia && ExtrasState.spLyrics
                            opacity: box.reveal(1)
                            transform: Translate { y: (1 - box.reveal(1)) * 20 }

                            Text {
                                id: lyr

                                anchors.fill: parent
                                text: ExtrasState.lyricLine || (root.player ? "" : "Nothing is playing")
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                wrapMode: Text.WordWrap
                                elide: Text.ElideRight
                                maximumLineCount: 2
                                color: ExtrasState.glowColor === "tertiary" ? Colours.palette.m3tertiary : ExtrasState.glowColor === "secondary" ? Colours.palette.m3secondary : Colours.palette.m3primary
                                font.family: ExtrasState.lyricsFont || "Rubik"
                                font.pixelSize: 17
                                font.weight: Font.Bold
                                scale: 1 + audio.beat * 0.04
                                layer.enabled: ExtrasState.lyricsGlow
                                layer.effect: MultiEffect {
                                    shadowEnabled: true
                                    shadowColor: lyr.color
                                    shadowBlur: 1
                                    shadowOpacity: Math.min(1, ExtrasState.glowStrength * (1 + audio.bass))
                                    shadowHorizontalOffset: 0
                                    shadowVerticalOffset: 0
                                }
                            }
                        }

                        // visualiser
                        Canvas {
                            id: bars

                            width: parent.width
                            height: 54
                            visible: ExtrasState.spMedia && ExtrasState.spViz
                            opacity: box.reveal(2)

                            Connections {
                                function onPhaseChanged(): void {
                                    if (box.open > 0.5 && ExtrasState.spViz)
                                        bars.requestPaint();
                                }

                                target: audio
                            }

                            onPaint: {
                                const ctx = getContext("2d");
                                ctx.reset();
                                const n = 32, gap = 5, bw = (width - gap * (n - 1)) / n;
                                const lv = audio.levels;
                                for (let i = 0; i < n; i++) {
                                    const v = lv[Math.floor(i / n * lv.length)] ?? 0;
                                    const h = Math.max(6, v * (height - 4));
                                    const x = i * (bw + gap);
                                    ctx.fillStyle = Qt.alpha(i % 3 === 0 ? Colours.palette.m3tertiary : i % 3 === 1 ? Colours.palette.m3primary : Colours.palette.m3secondary, 0.9).toString();
                                    ctx.beginPath();
                                    ctx.roundedRect ? ctx.roundedRect(x, height - h, bw, h, bw / 2, bw / 2) : ctx.rect(x, height - h, bw, h);
                                    ctx.fill();
                                }
                            }
                        }

                        // media controls
                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 14
                            visible: ExtrasState.spMedia
                            opacity: box.reveal(2)
                            transform: Translate { y: (1 - box.reveal(2)) * 22 }

                            ExpBtn {
                                width: 52
                                height: 52
                                icon: "skip_previous"
                                iconSize: 24
                                onClicked: root.player?.previous()
                            }
                            ExpBtn {
                                width: 68 * ExtrasState.spBtnScale
                                height: 68 * ExtrasState.spBtnScale
                                icon: root.player?.isPlaying ? "pause" : "play_arrow"
                                iconSize: 32
                                active: root.player?.isPlaying ?? false
                                onClicked: root.player?.togglePlaying()
                            }
                            ExpBtn {
                                width: 52
                                height: 52
                                icon: "skip_next"
                                iconSize: 24
                                onClicked: root.player?.next()
                            }
                        }

                        // tabs: a pill that slides under the chosen one
                        Rectangle {
                            id: tabs

                            width: parent.width
                            height: 44
                            radius: 22
                            color: Colours.palette.m3surfaceContainerHighest
                            opacity: box.reveal(3)
                            transform: Translate { y: (1 - box.reveal(3)) * 22 }

                            Rectangle {
                                width: (tabs.width - 8) / 3
                                height: tabs.height - 8
                                y: 4
                                x: 4 + root.tab * width
                                radius: height / 2
                                color: Colours.palette.m3primary

                                Behavior on x {
                                    NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.6 }
                                }
                            }

                            Row {
                                anchors.fill: parent
                                anchors.margins: 4

                                Repeater {
                                    model: [["videocam", "Capture"], ["hourglass_bottom", "Timer"], ["alarm", "Alarm"]]

                                    Item {
                                        id: tb

                                        required property var modelData
                                        required property int index

                                        width: (tabs.width - 8) / 3
                                        height: tabs.height - 8

                                        Row {
                                            anchors.centerIn: parent
                                            spacing: 5

                                            MaterialIcon {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: tb.modelData[0]
                                                color: root.tab === tb.index ? Colours.palette.m3onPrimary : Colours.palette.m3onSurfaceVariant
                                                fontStyle: Tokens.font.icon.size(18).build()
                                            }
                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: tb.modelData[1]
                                                color: root.tab === tb.index ? Colours.palette.m3onPrimary : Colours.palette.m3onSurfaceVariant
                                                font.family: "Rubik"
                                                font.pixelSize: 12
                                                font.weight: Font.Medium
                                            }
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.tab = tb.index
                                        }
                                    }
                                }
                            }
                        }

                        // the tab pages
                        Item {
                            id: pages

                            width: parent.width
                            height: 190
                            opacity: box.reveal(4)
                            transform: Translate { y: (1 - box.reveal(4)) * 24 }

                            // 0: capture
                            Item {
                                anchors.fill: parent
                                visible: opacity > 0.01
                                opacity: root.tab === 0 ? 1 : 0
                                scale: root.tab === 0 ? 1 : 0.92

                                Behavior on opacity {
                                    NumberAnimation { duration: 200 }
                                }
                                Behavior on scale {
                                    NumberAnimation { duration: 320; easing.type: Easing.OutBack }
                                }

                                Grid {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: 4
                                    columns: 4
                                    spacing: 12

                                    ExpBtn {
                                        icon: root.recording ? "stop" : "fiber_manual_record"
                                        label: root.recording ? "Stop" : "Record"
                                        active: root.recording
                                        fillOn: Colours.palette.m3error
                                        inkOn: Colours.palette.m3onError
                                        onClicked: root.toggleRecord()
                                    }
                                    ExpBtn {
                                        icon: "screenshot_monitor"
                                        label: "Screen"
                                        onClicked: root.screenshot(false)
                                    }
                                    ExpBtn {
                                        icon: "crop"
                                        label: "Region"
                                        onClicked: root.screenshot(true)
                                    }
                                    ExpBtn {
                                        icon: "history"
                                        label: "Replay"
                                        active: root.replaying
                                        fillOn: Colours.palette.m3tertiary
                                        inkOn: Colours.palette.m3onTertiary
                                        visible: ExtrasState.spReplay
                                        onClicked: root.toggleReplay()
                                    }
                                }

                                Row {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: 92
                                    spacing: 10
                                    visible: ExtrasState.spReplay

                                    ExpBtn {
                                        width: 188
                                        height: 44
                                        icon: "save"
                                        label: "Save last " + Math.round(ExtrasState.spReplaySecs) + "s"
                                        iconSize: 20
                                        fill: Colours.palette.m3tertiaryContainer
                                        ink: Colours.palette.m3onTertiaryContainer
                                        onClicked: root.saveReplay()
                                    }
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: ExtrasState.spReplay ? 150 : 100
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                    text: root.status || "Saved to " + root.dir
                                    color: root.status.indexOf("Install") === 0 || root.status.indexOf("failed") > 0 ? Colours.palette.m3error : Colours.palette.m3onSurfaceVariant
                                    font.family: "Rubik"
                                    font.pixelSize: 12
                                }
                            }

                            // 2: timer
                            Item {
                                anchors.fill: parent
                                visible: opacity > 0.01
                                opacity: root.tab === 1 ? 1 : 0
                                scale: root.tab === 1 ? 1 : 0.92

                                Behavior on opacity {
                                    NumberAnimation { duration: 200 }
                                }
                                Behavior on scale {
                                    NumberAnimation { duration: 320; easing.type: Easing.OutBack }
                                }

                                Row {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: 6
                                    spacing: 10

                                    ExpBtn {
                                        width: 44
                                        height: 44
                                        icon: "remove"
                                        iconSize: 20
                                        anchors.verticalCenter: parent.verticalCenter
                                        onClicked: root.tmAdd(-1)
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: root.mmss(root.tmLeft)
                                        color: root.tmRun && root.tmLeft < 10 ? Colours.palette.m3error : Colours.palette.m3onSurface
                                        font.family: "Rubik"
                                        font.pixelSize: 50
                                        font.weight: Font.Bold
                                        width: 170
                                        horizontalAlignment: Text.AlignHCenter
                                    }
                                    ExpBtn {
                                        width: 44
                                        height: 44
                                        icon: "add"
                                        iconSize: 20
                                        anchors.verticalCenter: parent.verticalCenter
                                        onClicked: root.tmAdd(1)
                                    }
                                }

                                Row {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: 78
                                    spacing: 8

                                    Repeater {
                                        model: [1, 5, 10, 25]

                                        ExpBtn {
                                            required property int modelData

                                            width: 58
                                            height: 34
                                            icon: ""
                                            label: modelData + " min"
                                            onClicked: {
                                                if (!root.tmRun) {
                                                    root.tmSet = modelData * 60;
                                                    root.tmLeft = root.tmSet;
                                                }
                                            }
                                        }
                                    }
                                }

                                Row {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: 124
                                    spacing: 14

                                    ExpBtn {
                                        width: 96
                                        height: 58
                                        icon: root.tmRun ? "pause" : "play_arrow"
                                        active: root.tmRun
                                        onClicked: root.tmToggle()
                                    }
                                    ExpBtn {
                                        width: 96
                                        height: 58
                                        icon: "restart_alt"
                                        onClicked: {
                                            root.tmRun = false;
                                            root.tmLeft = root.tmSet;
                                        }
                                    }
                                }
                            }

                            // 3: alarm clock
                            Item {
                                anchors.fill: parent
                                visible: opacity > 0.01
                                opacity: root.tab === 2 ? 1 : 0
                                scale: root.tab === 2 ? 1 : 0.92

                                Behavior on opacity {
                                    NumberAnimation { duration: 200 }
                                }
                                Behavior on scale {
                                    NumberAnimation { duration: 320; easing.type: Easing.OutBack }
                                }

                                Row {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: 4
                                    spacing: 6

                                    Column {
                                        spacing: 4
                                        ExpBtn { width: 70; height: 30; icon: "keyboard_arrow_up"; iconSize: 20; onClicked: root.alarmShift(1, 0) }
                                        Text {
                                            width: 70
                                            horizontalAlignment: Text.AlignHCenter
                                            text: ExtrasState.spAlarm.split(":")[0]
                                            color: ExtrasState.spAlarmOn ? Colours.palette.m3primary : Colours.palette.m3onSurface
                                            font.family: "Rubik"
                                            font.pixelSize: 48
                                            font.weight: Font.Bold
                                        }
                                        ExpBtn { width: 70; height: 30; icon: "keyboard_arrow_down"; iconSize: 20; onClicked: root.alarmShift(-1, 0) }
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: ":"
                                        color: Colours.palette.m3onSurface
                                        font.family: "Rubik"
                                        font.pixelSize: 46
                                        font.weight: Font.Bold
                                        opacity: Math.sin(root.wob * 3) > 0 ? 1 : 0.3
                                    }
                                    Column {
                                        spacing: 4
                                        ExpBtn { width: 70; height: 30; icon: "keyboard_arrow_up"; iconSize: 20; onClicked: root.alarmShift(0, 5) }
                                        Text {
                                            width: 70
                                            horizontalAlignment: Text.AlignHCenter
                                            text: ExtrasState.spAlarm.split(":")[1]
                                            color: ExtrasState.spAlarmOn ? Colours.palette.m3primary : Colours.palette.m3onSurface
                                            font.family: "Rubik"
                                            font.pixelSize: 48
                                            font.weight: Font.Bold
                                        }
                                        ExpBtn { width: 70; height: 30; icon: "keyboard_arrow_down"; iconSize: 20; onClicked: root.alarmShift(0, -5) }
                                    }
                                }

                                ExpBtn {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: 128
                                    width: 200
                                    height: 48
                                    icon: ExtrasState.spAlarmOn ? "alarm_on" : "alarm_off"
                                    label: ExtrasState.spAlarmOn ? "Alarm is on" : "Alarm is off"
                                    iconSize: 20
                                    active: ExtrasState.spAlarmOn
                                    onClicked: ExtrasState.spAlarmOn = !ExtrasState.spAlarmOn
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
