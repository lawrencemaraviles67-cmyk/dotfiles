import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services

// Pick a picture for the lyrics card (jpg, png, webp and the like).
Rectangle {
    id: root

    Layout.fillWidth: true
    implicitHeight: 72
    radius: 6
    color: Colours.tPalette.m3surfaceContainer

    Process {
        id: picker

        command: ["sh", "-c", "f='*.jpg *.jpeg *.png *.webp *.bmp *.gif *.avif *.tif *.tiff *.svg *.JPG *.JPEG *.PNG *.WEBP'; " + "if command -v zenity >/dev/null; then zenity --file-selection --title='Choose a picture' --file-filter=\"Pictures | $f\"; " + "elif command -v kdialog >/dev/null; then kdialog --getopenfilename \"$HOME\" \"$f\"; " + "elif command -v yad >/dev/null; then yad --file --title='Choose a picture'; fi"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim();
                if (p)
                    ExtrasState.lyricsBgPath = p;
            }
        }
    }

    Text {
        x: 20
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 160
        elide: Text.ElideMiddle
        text: ExtrasState.lyricsBgPath ? ExtrasState.lyricsBgPath : "No picture chosen (needs zenity or kdialog)"
        color: Colours.palette.m3onSurface
        font.pixelSize: 14
    }

    Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        width: 110
        height: 36
        radius: 18
        color: Colours.palette.m3primary

        Text {
            anchors.centerIn: parent
            text: "Choose..."
            color: Colours.palette.m3onPrimary
            font.pixelSize: 14
        }

        MouseArea {
            anchors.fill: parent
            onClicked: picker.running = true
        }
    }
}
