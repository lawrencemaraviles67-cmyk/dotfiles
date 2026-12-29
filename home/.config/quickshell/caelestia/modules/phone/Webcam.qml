// Webcam inside the phone: ffmpeg writes frames to a file and we show the newest one
import QtQuick
import Quickshell
import Quickshell.Io

Rectangle {
    id: root

    required property string folder
    readonly property string frame: `${Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"}/phone-webcam.jpg`

    property var devices: []
    property int device: 0
    property string status: "Starting camera..."
    property bool switching
    property bool live
    property int tick
    property bool recording
    property bool withAudio: true
    property int seconds
    property string video

    signal captured
    signal closed

    color: "black"

    // One ffmpeg does everything: the preview frames, plus a video file while recording
    function start(): void {
        if (devices.length === 0)
            return;
        if (!recording) {
            status = "Starting camera...";
            live = false;
        }

        let args = ["-hide_banner", "-loglevel", "error", "-nostdin", "-f", "v4l2", "-use_wallclock_as_timestamps", "1", "-thread_queue_size", "512", "-i", devices[device]];
        if (recording && withAudio)
            args = args.concat(["-f", "pulse", "-thread_queue_size", "512", "-i", "default"]);

        args = args.concat(["-map", "0:v", "-vf", "fps=15", "-q:v", "3", "-f", "image2", "-update", "1", "-atomic_writing", "1", "-y", frame]);

        if (recording) {
            args = args.concat(["-map", "0:v"]);
            if (withAudio)
                args = args.concat(["-map", "1:a", "-c:a", "aac"]);
            // Fragmented MP4 stays playable even if ffmpeg is cut off
            args = args.concat(["-c:v", "libx264", "-preset", "veryfast", "-pix_fmt", "yuv420p", "-movflags", "+frag_keyframe+empty_moov", "-y", video]);
        }

        camera.command = ["sh", "-c", 'rm -f "$1"; mkdir -p "$2"; shift 2; exec ffmpeg "$@"', "sh", frame, folder].concat(args);
        camera.running = true;
    }

    // ffmpeg can't add an output while running, so stop it and start it again
    function restart(): void {
        if (camera.running) {
            switching = true;
            camera.signal(2); // Ctrl+C, so the video file is finished properly
        } else {
            start();
        }
    }

    function toggleRecording(): void {
        if (recording) {
            recording = false;
            status = "Video saved to Pictures/Webcam";
            clearStatus.restart();
        } else {
            video = `${folder}/video-${Qt.formatDateTime(new Date(), "yyyyMMdd-HHmmss")}.mp4`;
            withAudio = true;
            seconds = 0;
            status = "";
            recording = true;
        }
        restart();
    }

    Timer {
        running: root.recording
        interval: 1000
        repeat: true
        onTriggered: root.seconds++
    }

    Component.onCompleted: finder.running = true
    Component.onDestruction: camera.running = false

    // Capture nodes only (index 0); the other /dev/video* entries are metadata
    Process {
        id: finder

        command: ["sh", "-c", 'for d in /sys/class/video4linux/video*; do [ "$(cat "$d/index" 2>/dev/null)" = 0 ] && echo "/dev/${d##*/}"; done; true']
        stdout: StdioCollector {
            onStreamFinished: {
                root.devices = text.trim().split("\n").filter(d => d);
                if (root.devices.length === 0)
                    root.status = "No webcam found";
                else
                    root.start();
            }
        }
    }

    Process {
        id: camera

        stderr: StdioCollector {
            id: errors
        }
        onExited: code => {
            if (root.switching) {
                root.switching = false;
                root.start();
                return;
            }
            // Recording failed: try once more without the microphone
            if (root.recording && root.withAudio && code !== 127) {
                root.withAudio = false;
                root.status = "No microphone, recording without sound";
                clearStatus.restart();
                root.start();
                return;
            }
            root.live = false;
            root.recording = false;
            if (code === 127) {
                root.status = "Install ffmpeg to use the webcam";
            } else {
                root.status = errors.text.trim().split("\n").pop() || "The camera stopped";
            }
        }
    }

    Process {
        id: save

        onExited: code => {
            if (code === 0) {
                root.status = "Saved to Pictures/Webcam";
                clearStatus.restart();
                root.captured();
            } else {
                root.status = "Couldn't save the photo";
            }
        }
    }

    Timer {
        id: clearStatus

        interval: 2000
        onTriggered: root.status = ""
    }

    // Swallow clicks so nothing underneath reacts
    MouseArea {
        anchors.fill: parent
        onWheel: wheel => wheel.accepted = true
    }

    // Two images take turns, so the picture never blinks while the next one loads
    Item {
        id: preview

        property Image front: a
        property Image back: b

        anchors.fill: parent
        anchors.bottomMargin: 90
        clip: true

        function swap(loaded: Image): void {
            if (loaded !== back || loaded.status !== Image.Ready)
                return;
            back = front;
            front = loaded;
            if (!root.live) {
                root.live = true;
                root.status = "";
            }
        }

        Image {
            id: a

            anchors.fill: parent
            visible: preview.front === a && root.live
            cache: false
            asynchronous: true
            mirror: true
            fillMode: Image.PreserveAspectCrop
            onStatusChanged: preview.swap(a)
        }

        Image {
            id: b

            anchors.fill: parent
            visible: preview.front === b && root.live
            cache: false
            asynchronous: true
            mirror: true
            fillMode: Image.PreserveAspectCrop
            onStatusChanged: preview.swap(b)
        }

        Timer {
            running: camera.running
            interval: 70
            repeat: true
            onTriggered: {
                if (preview.back.status !== Image.Loading)
                    preview.back.source = `file://${root.frame}?${++root.tick}`;
            }
        }
    }

    Text {
        anchors.centerIn: preview
        width: parent.width - 30
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        color: "white"
        text: root.status
        style: Text.Outline
        styleColor: "black"
    }

    Rectangle {
        anchors.top: parent.top
        anchors.topMargin: 10
        anchors.horizontalCenter: parent.horizontalCenter
        visible: root.recording
        width: badge.implicitWidth + 24
        height: 24
        radius: 12
        color: "#e11d48"

        Text {
            id: badge

            anchors.centerIn: parent
            text: `● REC ${Math.floor(root.seconds / 60)}:${String(root.seconds % 60).padStart(2, "0")}`
            color: "white"
            font.pixelSize: 12
            font.bold: true
        }
    }

    // Video record button: a red dot that turns into a stop square
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: -68
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 22
        width: 46
        height: 46
        radius: 23
        color: "transparent"
        border.width: 3
        border.color: "white"
        opacity: root.live ? 1 : 0.4
        scale: record.pressed ? 0.88 : 1

        Behavior on scale {
            NumberAnimation {
                duration: 200
            }
        }

        Rectangle {
            anchors.centerIn: parent
            width: root.recording ? 18 : 30
            height: width
            radius: root.recording ? 4 : width / 2
            color: "#ff4d5e"

            Behavior on width {
                NumberAnimation {
                    duration: 200
                    easing.type: Easing.OutBack
                }
            }
        }

        MouseArea {
            id: record

            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if ((root.live || root.recording) && !root.switching)
                    root.toggleRecording();
            }
        }
    }

    // Shutter
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 14
        width: 62
        height: 62
        radius: 31
        color: "transparent"
        border.width: 4
        border.color: "white"
        opacity: root.live ? 1 : 0.4

        Rectangle {
            anchors.centerIn: parent
            width: shutter.pressed ? 42 : 48
            height: width
            radius: width / 2
            color: "white"
        }

        MouseArea {
            id: shutter

            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (!root.live || save.running)
                    return;
                const file = `${root.folder}/webcam-${Qt.formatDateTime(new Date(), "yyyyMMdd-HHmmss")}.jpg`;
                save.command = ["sh", "-c", 'mkdir -p "$(dirname "$2")" && cp "$1" "$2"', "sh", root.frame, file];
                save.running = true;
            }
        }
    }

    Text {
        anchors.left: parent.left
        anchors.leftMargin: 20
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 34
        text: "Close"
        color: "white"

        MouseArea {
            anchors.fill: parent
            anchors.margins: -12
            cursorShape: Qt.PointingHandCursor
            onClicked: root.closed()
        }
    }

    Text {
        anchors.right: parent.right
        anchors.rightMargin: 20
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 34
        visible: root.devices.length > 1 && !root.recording
        text: "Switch"
        color: "white"

        MouseArea {
            anchors.fill: parent
            anchors.margins: -12
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                root.device = (root.device + 1) % root.devices.length;
                root.restart();
            }
        }
    }
}
