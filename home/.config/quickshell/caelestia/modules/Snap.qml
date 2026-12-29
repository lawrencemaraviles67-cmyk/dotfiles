import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.services

// Windows-style snapping: runs snap.py, which watches for a floating window dropped on a screen edge, and
// draws the preview of where it will land while you drag.
Scope {
    id: root

    readonly property string py: decodeURIComponent(Qt.resolvedUrl("snap.py").toString().replace("file://", ""))
    property var rect: null

    Process {
        running: ExtrasState.snap && !ExtrasState.ultraPerf
        command: ["python3", root.py, "watch", String(Math.round(Number(ExtrasState.snapEdge))), ExtrasState.snapRestore ? "1" : "0"]
        stdout: SplitParser {
            onRead: line => {
                if (line.startsWith("preview ")) {
                    const p = line.split(" ").slice(1).map(Number);
                    if (ExtrasState.snapPreview)
                        root.rect = p;
                } else if (line === "clear")
                    root.rect = null;
            }
        }
    }

    // one window for the whole desktop would not do on several screens, so each screen draws the part that lies on it
    Variants {
        model: root.rect && ExtrasState.snapPreview ? Quickshell.screens : []

        PanelWindow {
            id: win

            required property var modelData
            readonly property real rx: root.rect ? root.rect[0] - screen.x : 0
            readonly property real ry: root.rect ? root.rect[1] - screen.y : 0
            readonly property bool here: root.rect !== null && rx >= -2 && ry >= -2 && rx < screen.width && ry < screen.height

            screen: modelData
            visible: here
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "caelestia-snap-preview"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region {}

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            Rectangle {
                x: win.rx + 6
                y: win.ry + 6
                width: (root.rect ? root.rect[2] : 0) - 12
                height: (root.rect ? root.rect[3] : 0) - 12
                radius: 14
                color: Qt.alpha(Colours.palette.m3primary, 0.18)
                border.width: 2
                border.color: Qt.alpha(Colours.palette.m3primary, 0.8)

                Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                Behavior on y { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                Behavior on height { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            }
        }
    }
}
