pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.modules.nexus.common
import qs.services

// Write short tunes on a piano roll, play them, keep them, and export them as .wav or .mid.
PageBase {
    id: root

    title: "Composing"

    readonly property string py: Quickshell.env("HOME") + "/.config/quickshell/caelestia/modules/compose.py"
    readonly property int topNote: 84
    readonly property int rows: 37
    readonly property int rowH: 18
    readonly property int cellW: 26
    readonly property int keyW: 44
    readonly property var scales: ({chromatic: [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], major: [0, 2, 4, 5, 7, 9, 11], minor: [0, 2, 3, 5, 7, 8, 10], pentatonic: [0, 2, 4, 7, 9], blues: [0, 3, 5, 6, 7, 10]})
    readonly property var names: ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]

    property var songs: []
    property string songName: "My tune"
    property int bpm: 110
    property int steps: 32
    property string wave: "pluck"
    property real vol: 0.7
    property var notes: []
    property int noteLen: 2
    property string scale: "chromatic"
    property int rootNote: 0
    property bool snapOn: true
    property bool loopOn: false
    property bool playing: false
    property real head: -1
    property string status: ""
    property bool armed: false

    function inScale(m: int): bool {
        if (scale === "chromatic")
            return true;
        return scales[scale].indexOf(((m - rootNote) % 12 + 12) % 12) >= 0;
    }

    function song(): var {
        return {name: songName, bpm: bpm, steps: steps, wave: wave, vol: vol, notes: notes};
    }

    function say(t: string): void {
        status = t;
        clear.restart();
    }

    function reload(): void {
        listP.running = false;
        listP.running = true;
    }

    function loadSong(s: var): void {
        stop();
        songName = s.name;
        bpm = s.bpm ?? 110;
        steps = s.steps ?? 32;
        wave = s.wave ?? "pluck";
        vol = s.vol ?? 0.7;
        notes = (s.notes ?? []).slice();
        armed = false;
        nameF.text = songName;
        roll.requestPaint();
    }

    function newSong(): void {
        loadSong({name: "My tune", bpm: 110, steps: 32, wave: "pluck", vol: 0.7, notes: []});
    }

    function save(): void {
        songName = nameF.text.trim() || "My tune";
        saver.command = ["sh", "-c", 'printf "%s" "$1" | python3 "$2" save', "sh", JSON.stringify(song()), py];
        saver.running = true;
    }

    function del(): void {
        if (!armed) {
            armed = true;
            return;
        }
        armed = false;
        saver.command = ["python3", py, "delete", songName];
        saver.running = true;
    }

    function exportAs(kind: string): void {
        songName = nameF.text.trim() || "My tune";
        const out = Quickshell.env("HOME") + "/Music/Compositions/" + songName.replace(/[^A-Za-z0-9 _.-]/g, "") + "." + kind;
        exporter.command = ["sh", "-c", 'printf "%s" "$1" | python3 "$2" export "$3" "$4"', "sh", JSON.stringify(song()), py, kind, out];
        exporter.running = true;
    }

    function preview(m: int): void {
        pv.command = ["python3", py, "note", String(m), wave];
        pv.running = false;
        pv.running = true;
    }

    function play(): void {
        if (!notes.length) {
            say("Click on the grid to add notes first");
            return;
        }
        player.running = false;
        player.command = ["sh", "-c", 'printf "%s" "$1" | exec python3 "$2" play', "sh", JSON.stringify(song()), py];
        playing = true;
        head = -1;
        player.running = true;
    }

    function stop(): void {
        playing = false;
        player.running = false;
        tick.running = false;
        head = -1;
        roll.requestPaint();
    }

    function toggleAt(step: int, m: int): void {
        const a = notes.slice();
        for (let i = 0; i < a.length; i++) {
            if (a[i][1] === m && step >= a[i][0] && step < a[i][0] + a[i][2]) {
                a.splice(i, 1);
                notes = a;
                roll.requestPaint();
                return;
            }
        }
        if (snapOn && !inScale(m)) {
            say("That row is outside the scale. Turn scale snap off to use it.");
            return;
        }
        a.push([step, m, Math.min(noteLen, steps - step)]);
        notes = a;
        preview(m);
        roll.requestPaint();
    }

    function transpose(d: int): void {
        notes = notes.map(n => [n[0], Math.max(root.topNote - root.rows + 1, Math.min(root.topNote, n[1] + d)), n[2]]);
        roll.requestPaint();
    }

    function setSteps(n: int): void {
        steps = n;
        notes = notes.filter(x => x[0] < n);
        roll.requestPaint();
    }

    Component.onCompleted: reload()

    Item {
        visible: false
        width: 0
        height: 0

        Process {
            id: listP

            command: ["python3", root.py, "list"]
            stdout: StdioCollector {
                onStreamFinished: {
                    try {
                        root.songs = JSON.parse(text).songs;
                    } catch (e) {
                        root.songs = [];
                    }
                }
            }
        }

        Process {
            id: saver

            stdout: StdioCollector {
                onStreamFinished: {
                    root.say("Saved");
                    root.reload();
                }
            }
        }

        Process {
            id: exporter

            stdout: StdioCollector {
                onStreamFinished: {
                    try {
                        root.say("Saved to " + JSON.parse(text).path);
                    } catch (e) {
                        root.say("Could not export");
                    }
                }
            }
        }

        Process {
            id: pv
        }

        Process {
            id: player

            stdout: SplitParser {
                onRead: line => {
                    if (line === "STARTED") {
                        root.head = 0;
                        tick.start();
                    } else if (line.startsWith("ERR")) {
                        root.say(line.slice(4));
                        root.stop();
                    } else if (line === "DONE") {
                        root.stop();
                        if (root.loopOn)
                            root.play();
                    }
                }
            }
        }

        Timer {
            id: tick

            interval: 33
            repeat: true
            onTriggered: {
                root.head += 0.033 / (60 / root.bpm / 4);
                if (root.head >= root.steps + 1)
                    root.head = root.steps + 1;
                roll.requestPaint();
            }
        }

        Timer {
            id: clear

            interval: 8000
            onTriggered: root.status = ""
        }
    }

    component Chip: Rectangle {
        id: chip

        property string icon
        property string label
        property bool danger
        property bool filled
        signal clicked

        implicitWidth: row.implicitWidth + 24
        implicitHeight: 36
        radius: ma.pressed ? 8 : height / 2
        scale: ma.pressed ? 0.95 : 1
        color: danger ? Colours.palette.m3errorContainer : filled ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

        Behavior on radius {
            NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 2 }
        }
        Behavior on scale {
            NumberAnimation { duration: 160; easing.type: Easing.OutBack; easing.overshoot: 2 }
        }

        Row {
            id: row

            anchors.centerIn: parent
            spacing: 6

            MaterialIcon {
                visible: chip.icon !== ""
                anchors.verticalCenter: parent.verticalCenter
                text: chip.icon
                color: chip.danger ? Colours.palette.m3onErrorContainer : chip.filled ? Colours.palette.m3onPrimary : Colours.palette.m3onSecondaryContainer
                fontStyle: Tokens.font.icon.size(20).build()
            }
            Text {
                visible: chip.label !== ""
                anchors.verticalCenter: parent.verticalCenter
                text: chip.label
                color: chip.danger ? Colours.palette.m3onErrorContainer : chip.filled ? Colours.palette.m3onPrimary : Colours.palette.m3onSecondaryContainer
                font.pixelSize: 14
                font.weight: Font.Medium
            }
        }

        MouseArea {
            id: ma

            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.clicked()
        }
    }

    component Label: Text {
        color: Colours.palette.m3onSurfaceVariant
        font.pixelSize: 13
        Layout.alignment: Qt.AlignVCenter
    }

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: Math.min(root.cappedWidth, 1100)
        spacing: 14

        Text {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            color: Colours.palette.m3onSurfaceVariant
            font.pixelSize: 14
            text: "Click the grid to put a note down, click it again to take it away. Click a piano key to hear it. One column is a sixteenth note. Songs are kept in ~/.config/caelestia/compositions.json and exports go to ~/Music/Compositions."
        }

        // saved songs
        Flow {
            Layout.fillWidth: true
            spacing: 8

            Chip {
                icon: "add"
                label: "New"
                filled: true
                onClicked: root.newSong()
            }
            Repeater {
                model: root.songs

                delegate: Chip {
                    required property var modelData

                    icon: "music_note"
                    label: modelData.name
                    filled: modelData.name === root.songName
                    onClicked: root.loadSong(modelData)
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            StyledTextField {
                id: nameF

                Layout.fillWidth: true
                text: root.songName
                placeholderText: "Name of the song"
            }
            Chip {
                icon: root.playing ? "stop" : "play_arrow"
                label: root.playing ? "Stop" : "Play"
                filled: true
                onClicked: root.playing ? root.stop() : root.play()
            }
            Chip {
                icon: root.loopOn ? "repeat_on" : "repeat"
                label: "Loop"
                filled: root.loopOn
                onClicked: root.loopOn = !root.loopOn
            }
            Chip {
                icon: "save"
                label: "Save"
                onClicked: root.save()
            }
            Chip {
                icon: "delete"
                label: root.armed ? "Sure?" : ""
                danger: true
                onClicked: root.del()
            }
        }

        // tempo, length, sound
        Flow {
            Layout.fillWidth: true
            spacing: 8

            Label { text: "Tempo " + root.bpm + " BPM" }
            Chip { icon: "remove"; label: "10"; onClicked: root.bpm = Math.max(40, root.bpm - 10) }
            Chip { icon: "add"; label: "10"; onClicked: root.bpm = Math.min(240, root.bpm + 10) }
            Label { text: "   Length" }
            Repeater {
                model: [16, 32, 64]

                delegate: Chip {
                    required property int modelData

                    label: modelData + " steps"
                    filled: root.steps === modelData
                    onClicked: root.setSteps(modelData)
                }
            }
            Label { text: "   Volume " + Math.round(root.vol * 100) + "%" }
            Chip { icon: "volume_down"; onClicked: root.vol = Math.max(0.1, root.vol - 0.1) }
            Chip { icon: "volume_up"; onClicked: root.vol = Math.min(1, root.vol + 0.1) }
        }

        Flow {
            Layout.fillWidth: true
            spacing: 8

            Label { text: "Sound" }
            Repeater {
                model: ["pluck", "sine", "triangle", "square", "saw", "organ"]

                delegate: Chip {
                    required property string modelData

                    label: modelData
                    filled: root.wave === modelData
                    onClicked: root.wave = modelData
                }
            }
            Label { text: "   Note length" }
            Repeater {
                model: [1, 2, 4, 8]

                delegate: Chip {
                    required property int modelData

                    label: modelData === 1 ? "1/16" : modelData === 2 ? "1/8" : modelData === 4 ? "1/4" : "1/2"
                    filled: root.noteLen === modelData
                    onClicked: root.noteLen = modelData
                }
            }
        }

        Flow {
            Layout.fillWidth: true
            spacing: 8

            Label { text: "Scale" }
            Repeater {
                model: ["chromatic", "major", "minor", "pentatonic", "blues"]

                delegate: Chip {
                    required property string modelData

                    label: modelData
                    filled: root.scale === modelData
                    onClicked: {
                        root.scale = modelData;
                        roll.requestPaint();
                    }
                }
            }
            Label { text: "   Key" }
            Repeater {
                model: root.names

                delegate: Chip {
                    required property string modelData
                    required property int index

                    label: modelData
                    filled: root.rootNote === index
                    onClicked: {
                        root.rootNote = index;
                        roll.requestPaint();
                    }
                }
            }
            Chip {
                icon: root.snapOn ? "check_box" : "check_box_outline_blank"
                label: "Snap to scale"
                onClicked: root.snapOn = !root.snapOn
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 360
            radius: 20
            color: Colours.palette.m3surfaceContainerLow
            clip: true

            Flickable {
                id: fl

                anchors.fill: parent
                anchors.margins: 6
                clip: true
                contentWidth: root.keyW + root.steps * root.cellW + 4
                contentHeight: root.rows * root.rowH + 22
                boundsBehavior: Flickable.StopAtBounds
                onContentXChanged: roll.requestPaint()
                onContentYChanged: roll.requestPaint()

                Canvas {
                    id: roll

                    width: fl.contentWidth
                    height: fl.contentHeight
                    onWidthChanged: requestPaint()

                    onPaint: {
                        const c = getContext("2d");
                        c.reset();
                        const W = root.cellW, H = root.rowH, K = root.keyW, top = 22;
                        const pal = Colours.palette;
                        const bg = String(pal.m3surfaceContainer), line = String(pal.m3outlineVariant), prim = String(pal.m3primary), txt = String(pal.m3onSurfaceVariant);
                        c.fillStyle = bg;
                        c.fillRect(0, 0, width, height);
                        for (let r = 0; r < root.rows; r++) {
                            const m = root.topNote - r;
                            const black = [1, 3, 6, 8, 10].indexOf(m % 12) >= 0;
                            const ok = root.inScale(m);
                            const y = top + r * H;
                            c.fillStyle = ok ? (black ? String(pal.m3surfaceContainerHigh) : String(pal.m3surfaceContainerHighest)) : String(pal.m3surfaceContainerLowest);
                            c.fillRect(K, y, root.steps * W, H);
                            if ((m - root.rootNote) % 12 === 0 && root.scale !== "chromatic") {
                                c.fillStyle = prim;
                                c.globalAlpha = 0.18;
                                c.fillRect(K, y, root.steps * W, H);
                                c.globalAlpha = 1;
                            }
                        }
                        c.strokeStyle = line;
                        c.lineWidth = 1;
                        for (let s = 0; s <= root.steps; s++) {
                            c.globalAlpha = s % 16 === 0 ? 1 : s % 4 === 0 ? 0.7 : 0.25;
                            c.beginPath();
                            c.moveTo(K + s * W + 0.5, top);
                            c.lineTo(K + s * W + 0.5, top + root.rows * H);
                            c.stroke();
                            if (s % 4 === 0 && s < root.steps) {
                                c.globalAlpha = 1;
                                c.fillStyle = txt;
                                c.font = "10px sans-serif";
                                c.fillText(String(s / 4 + 1), K + s * W + 3, 14);
                            }
                        }
                        c.globalAlpha = 0.25;
                        for (let r = 0; r <= root.rows; r++) {
                            c.beginPath();
                            c.moveTo(K, top + r * H + 0.5);
                            c.lineTo(K + root.steps * W, top + r * H + 0.5);
                            c.stroke();
                        }
                        c.globalAlpha = 1;
                        c.fillStyle = prim;
                        for (const n of root.notes) {
                            const r = root.topNote - n[1];
                            if (r < 0 || r >= root.rows)
                                continue;
                            c.fillRect(K + n[0] * W + 1, top + r * H + 1, n[2] * W - 2, H - 2);
                        }
                        if (root.head >= 0 && root.head <= root.steps) {
                            c.fillStyle = String(pal.m3tertiary);
                            c.fillRect(K + root.head * W - 1, top, 2, root.rows * H);
                        }
                        // the piano keys stay at the left edge while the grid scrolls
                        const kx = fl.contentX;
                        for (let r = 0; r < root.rows; r++) {
                            const m = root.topNote - r;
                            const black = [1, 3, 6, 8, 10].indexOf(m % 12) >= 0;
                            c.fillStyle = black ? String(pal.m3surfaceContainerHighest) : String(pal.m3onSurface);
                            c.fillRect(kx, top + r * H, K, H - 1);
                            if (m % 12 === 0 || root.scale !== "chromatic" && (m - root.rootNote) % 12 === 0) {
                                c.fillStyle = black ? String(pal.m3onSurface) : String(pal.m3surface);
                                c.font = "10px sans-serif";
                                c.fillText(root.names[m % 12] + (Math.floor(m / 12) - 1), kx + 6, top + r * H + 13);
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            const r = Math.floor((mouse.y - 22) / root.rowH);
                            if (r < 0 || r >= root.rows)
                                return;
                            const m = root.topNote - r;
                            if (mouse.x < fl.contentX + root.keyW) {
                                root.preview(m);
                                return;
                            }
                            const s = Math.floor((mouse.x - root.keyW) / root.cellW);
                            if (s >= 0 && s < root.steps)
                                root.toggleAt(s, m);
                        }
                    }
                }
            }
        }

        RowLayout {
            spacing: 8

            Chip { icon: "arrow_upward"; label: "Octave up"; onClicked: root.transpose(12) }
            Chip { icon: "arrow_downward"; label: "Octave down"; onClicked: root.transpose(-12) }
            Chip { icon: "arrow_upward"; label: "1"; onClicked: root.transpose(1) }
            Chip { icon: "arrow_downward"; label: "1"; onClicked: root.transpose(-1) }
            Chip { icon: "backspace"; label: "Clear"; danger: true; onClicked: { root.notes = []; roll.requestPaint(); } }
            Item { Layout.fillWidth: true }
            Chip { icon: "audio_file"; label: "Export .wav"; onClicked: root.exportAs("wav") }
            Chip { icon: "piano"; label: "Export .mid"; onClicked: root.exportAs("mid") }
        }

        Text {
            Layout.fillWidth: true
            elide: Text.ElideRight
            color: Colours.palette.m3primary
            font.pixelSize: 13
            text: root.status
        }
    }
}
