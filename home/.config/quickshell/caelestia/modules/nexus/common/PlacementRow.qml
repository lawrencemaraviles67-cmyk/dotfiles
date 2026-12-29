import QtQuick
import QtQuick.Layouts
import qs.services

Rectangle {
    id: root

    property string title
    property string value
    property var options: [] // [[value, label], ...]
    signal picked(value: string)

    Layout.fillWidth: true
    implicitHeight: flow.y + flow.height + 14
    radius: 6
    color: Colours.tPalette.m3surfaceContainer

    Text {
        x: 20
        y: 14
        text: root.title
        color: Colours.palette.m3onSurface
        font.pixelSize: 14
    }

    Flow {
        id: flow

        x: 20
        y: 44
        width: root.width - 40
        spacing: 6

        Repeater {
            model: root.options

            Rectangle {
                id: opt

                required property var modelData
                readonly property bool current: root.value === modelData[0]

                objectName: "opt-" + modelData[0]
                width: label.implicitWidth + 30
                height: 34
                radius: current ? 17 : 10
                color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                function choose(): void {
                    root.picked(modelData[0]);
                }

                Text {
                    id: label

                    anchors.centerIn: parent
                    text: opt.modelData[1]
                    color: opt.current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                    font.pixelSize: 13
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: opt.choose()
                }
            }
        }
    }
}
