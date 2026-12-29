import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services

Rectangle {
    id: root

    property var devices: []
    property bool searched: false

    function search(): void {
        scan.running = true;
    }

    function parse(out: string): void {
        devices = out.split("\n").filter(l => l.length > 0).map(l => {
            const p = l.split("\t");
            return { id: p[0], name: p[1] || "" };
        });
        searched = true;
    }

    function use(id: string, name: string): void {
        ExtrasState.ledLabel = name;
        ExtrasState.ledDevice = id;
    }

    function test(id: string): void {
        Quickshell.execDetached(["sh", "-c", 'for i in 1 2 3; do brightnessctl -q -d "$0" set 1; sleep 0.25; brightnessctl -q -d "$0" set 0; sleep 0.25; done', id]);
    }

    Component.onCompleted: search()

    Layout.fillWidth: true
    implicitHeight: col.implicitHeight + 28
    radius: 6
    color: Colours.tPalette.m3surfaceContainer

    Process {
        id: scan

        command: ["sh", "-c", 'for l in /sys/class/leds/*::scrolllock; do [ -e "$l" ] || continue; printf "%s\\t%s\\n" "${l##*/}" "$(cat "$l/device/name" 2>/dev/null)"; done']
        stdout: StdioCollector {
            onStreamFinished: root.parse(text)
        }
    }

    component PillButton: Rectangle {
        id: btn

        property string label
        property bool filled
        signal clicked

        implicitWidth: t.implicitWidth + 28
        implicitHeight: 32
        radius: height / 2
        color: filled ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer
        opacity: m.containsMouse ? 0.85 : 1

        Text {
            id: t

            anchors.centerIn: parent
            text: btn.label
            color: btn.filled ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
            font.pixelSize: 13
        }

        MouseArea {
            id: m

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.clicked()
        }
    }

    ColumnLayout {
        id: col

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 14
        anchors.leftMargin: 20
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: "Scroll Lock device"
                color: Colours.palette.m3onSurface
                font.pixelSize: 14
            }

            PillButton {
                label: "Search"
                onClicked: root.search()
            }

            PillButton {
                label: filled ? "Using all" : "Use all"
                filled: ExtrasState.ledDevice === ""
                onClicked: root.use("", "")
            }
        }

        Text {
            Layout.fillWidth: true
            visible: root.searched && root.devices.length === 0
            text: "No Scroll Lock lights found. Plug the keyboard in and search again."
            wrapMode: Text.WordWrap
            color: Colours.palette.m3onSurfaceVariant
            font.pixelSize: 12
        }

        Repeater {
            model: root.devices

            RowLayout {
                id: row

                required property var modelData

                Layout.fillWidth: true
                spacing: 8

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    Text {
                        Layout.fillWidth: true
                        text: row.modelData.name || "Unknown keyboard"
                        elide: Text.ElideRight
                        color: Colours.palette.m3onSurface
                        font.pixelSize: 13
                    }

                    Text {
                        text: row.modelData.id
                        color: Colours.palette.m3onSurfaceVariant
                        font.pixelSize: 11
                    }
                }

                PillButton {
                    label: "Test"
                    onClicked: root.test(row.modelData.id)
                }

                PillButton {
                    label: filled ? "Using" : "Use"
                    filled: ExtrasState.ledDevice === row.modelData.id
                    onClicked: root.use(row.modelData.id, row.modelData.name)
                }
            }
        }
    }
}
