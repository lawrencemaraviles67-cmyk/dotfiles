pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia.Config
import qs.components
import qs.services

// Wallpaper picker inside the second launcher: thumbnails of the pictures and videos in a folder.
// Videos get their thumbnail from ffmpeg (the frame at 6 seconds), kept in /tmp/wallpaper_thumbs.
Item {
    id: root

    property string query: ""
    property color accent: Colours.palette.m3primary
    property int current: 0
    property int rev: 0
    property var all: []
    readonly property string home: Quickshell.env("HOME")
    readonly property string dir: {
        const d = ExtrasState.wpDir.trim();
        if (!d)
            return home + "/Pictures";
        return d.startsWith("~") ? home + d.slice(1) : d;
    }
    readonly property string thumbs: "/tmp/wallpaper_thumbs"
    readonly property string script: decodeURIComponent(Qt.resolvedUrl("wallpaper-set.sh").toString().replace("file://", ""))
    readonly property var shown: {
        const q = query.trim().toLowerCase();
        return q ? all.filter(e => e.name.toLowerCase().includes(q)) : all;
    }
    readonly property int cols: Math.max(1, Math.floor(grid.width / (ExtrasState.wpThumb + 14)))

    signal applied

    function isVideo(n: string): bool {
        return /\.(mp4|webm|mkv|mov)$/i.test(n);
    }

    function enc(p: string): string {
        return p.split("/").map(encodeURIComponent).join("/");
    }

    function scan(): void {
        if (!lister.running)
            lister.running = true;
    }

    function activate(): void {
        const e = shown[current];
        if (!e)
            return;
        Quickshell.execDetached(["bash", root.script, ExtrasState.wpMode, e.path, String(ExtrasState.wtMs), ExtrasState.wpStartup ? "1" : "0"]);
        applied();
    }

    function move(dx: int, dy: int): void {
        const n = shown.length;
        if (n)
            current = Math.max(0, Math.min(n - 1, current + dx + dy * cols));
    }

    Component.onCompleted: scan()
    onDirChanged: scan()

    Process {
        id: lister

        command: ["sh", "-c", "cd \"$1\" 2>/dev/null && find . -maxdepth 1 -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' -o -iname '*.bmp' -o -iname '*.mp4' -o -iname '*.webm' -o -iname '*.mkv' -o -iname '*.mov' \\) -printf '%f\\n' | sort -f", "sh", root.dir]
        stdout: StdioCollector {
            onStreamFinished: {
                const names = text.split("\n").filter(n => n);
                root.all = names.map(n => ({
                            name: n,
                            path: root.dir + "/" + n,
                            video: root.isVideo(n),
                            thumb: "file://" + (root.isVideo(n) ? root.thumbs + "/" + encodeURIComponent(n) + ".png" : root.enc(root.dir + "/" + n))
                        }));
                root.current = 0;
                if (names.some(n => root.isVideo(n)))
                    maker.running = true;
            }
        }
    }

    // thumbnails for the videos, only the ones that don't exist yet
    Process {
        id: maker

        command: ["sh", "-c", "mkdir -p \"$2\"; cd \"$1\" || exit 0; for f in *; do case \"$f\" in *.[mM][pP]4|*.[wW][eE][bB][mM]|*.[mM][kK][vV]|*.[mM][oO][vV]) ;; *) continue ;; esac; t=\"$2/$f.png\"; [ -s \"$t\" ] && continue; ffmpeg -y -loglevel error -ss 00:00:06 -i \"$f\" -vframes 1 -vf scale=320:-1 \"$t\" </dev/null; [ -s \"$t\" ] || ffmpeg -y -loglevel error -i \"$f\" -vframes 1 -vf scale=320:-1 \"$t\" </dev/null; done", "sh", root.dir, root.thumbs]
        onExited: root.rev++
    }

    Timer {
        interval: 1500
        repeat: true
        running: maker.running
        onTriggered: root.rev++
    }

    component Opt: Rectangle {
        id: opt

        property string label
        property string icon
        property bool on

        signal clicked

        implicitHeight: 30
        implicitWidth: optRow.implicitWidth + 22
        radius: 15
        color: on ? Qt.alpha(root.accent, 0.28) : "transparent"
        border.width: on ? 0 : 1
        border.color: Colours.palette.m3outlineVariant

        Row {
            id: optRow

            anchors.centerIn: parent
            spacing: 6

            MaterialIcon {
                anchors.verticalCenter: parent.verticalCenter
                text: opt.icon
                fontStyle: Tokens.font.icon.size(13).build()
                color: opt.on ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurfaceVariant
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: opt.label
                font.pointSize: 9
                color: opt.on ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurfaceVariant
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: opt.clicked()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        Row {
            spacing: 8

            Opt {
                label: "Static"
                icon: "image"
                on: ExtrasState.wpMode === "static"
                onClicked: ExtrasState.wpMode = "static"
            }

            Opt {
                label: "Live"
                icon: "play_circle"
                on: ExtrasState.wpMode === "live"
                onClicked: ExtrasState.wpMode = "live"
            }
        }

        GridView {
            id: grid

            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            cellWidth: width / root.cols
            cellHeight: ExtrasState.wpThumb * 0.62 + 34
            model: root.shown
            currentIndex: root.current
            boundsBehavior: Flickable.StopAtBounds
            onCurrentIndexChanged: positionViewAtIndex(currentIndex, GridView.Contain)

            Text {
                anchors.centerIn: parent
                visible: grid.count === 0
                horizontalAlignment: Text.AlignHCenter
                color: Colours.palette.m3onSurfaceVariant
                font.pointSize: 12
                text: lister.running ? "Looking..." : "No pictures or videos in " + root.dir
            }

            delegate: Item {
                id: cell

                required property var modelData
                required property int index
                readonly property bool sel: index === root.current

                width: grid.cellWidth
                height: grid.cellHeight

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 5
                    radius: 14
                    clip: true
                    color: Colours.palette.m3surfaceContainerHigh
                    border.width: cell.sel ? 2 : 0
                    border.color: root.accent

                    Image {
                        id: img

                        x: 4
                        y: 4
                        width: parent.width - 8
                        height: parent.height - (ExtrasState.wpNames ? 34 : 8)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: false
                        sourceSize: Qt.size(360, 240)
                        source: cell.modelData.thumb
                        scale: ma.containsMouse || cell.sel ? 1.05 : 1

                        Behavior on scale {
                            NumberAnimation { duration: 160 }
                        }

                        Connections {
                            target: root

                            function onRevChanged(): void {
                                if (img.status === Image.Error || img.status === Image.Null) {
                                    const s = cell.modelData.thumb;
                                    img.source = "";
                                    img.source = s;
                                }
                            }
                        }
                    }

                    MaterialIcon {
                        visible: cell.modelData.video
                        x: 10
                        y: 10
                        text: "play_circle"
                        fontStyle: Tokens.font.icon.size(20).build()
                        color: "white"
                    }

                    Text {
                        visible: ExtrasState.wpNames
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.margins: 6
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignHCenter
                        text: cell.modelData.name
                        font.pointSize: 9
                        color: Colours.palette.m3onSurface
                    }

                    MouseArea {
                        id: ma

                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: root.current = cell.index
                        onClicked: root.activate()
                    }
                }
            }
        }
    }
}
