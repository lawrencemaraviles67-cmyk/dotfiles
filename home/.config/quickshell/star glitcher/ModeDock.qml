import QtQuick
import QtQuick.Layouts

Item {
    id: root

    implicitWidth: 680
    implicitHeight: 62

    Rectangle {
        anchors.fill: parent
        anchors.margins: 4
        color: Qt.rgba(
            Qt.color(ModeData.currentMode.panel).r,
            Qt.color(ModeData.currentMode.panel).g,
            Qt.color(ModeData.currentMode.panel).b,
            0.90
        )
        border.color: ModeData.currentMode.secondary
        border.width: 1

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 8

            Repeater {
                model: ModeData.modes
                delegate: Rectangle {
                    id: chip
                    required property var modelData
                    required property int index

                    readonly property bool active: index === ModeData.currentIndex

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.topMargin: 6
                    Layout.bottomMargin: 6

                    color: active
                        ? Qt.rgba(Qt.color(modelData.primary).r, Qt.color(modelData.primary).g, Qt.color(modelData.primary).b, 0.24)
                        : "#0b0b12"
                    border.color: active ? modelData.primary : "#262638"
                    border.width: active ? 1.5 : 1

                    Behavior on color { ColorAnimation { duration: 160 } }
                    Behavior on border.color { ColorAnimation { duration: 160 } }

                    Rectangle {
                        height: 2
                        visible: chip.active
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        color: modelData.secondary
                    }

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 6

                        Rectangle {
                            width: 16
                            height: 16
                            color: chip.active ? modelData.primary : "transparent"
                            border.color: modelData.primary
                            border.width: 1

                            Text {
                                anchors.centerIn: parent
                                text: modelData.key
                                color: chip.active ? "#09070f" : modelData.primary
                                font.family: "JetBrains Mono"
                                font.pixelSize: 10
                                font.bold: true
                            }
                        }

                        Text {
                            text: modelData.name
                            color: chip.active ? "#ffffff" : "#94a3b8"
                            font.family: "JetBrains Mono"
                            font.pixelSize: 11
                            font.bold: chip.active
                            font.letterSpacing: 1.1
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ModeData.setMode(chip.index)
                        onEntered: {
                            if (!chip.active)
                                chip.border.color = modelData.secondary;
                        }
                        onExited: {
                            if (!chip.active)
                                chip.border.color = "#262638";
                        }
                    }
                }
            }
        }
    }
}
