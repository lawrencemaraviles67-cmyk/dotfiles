import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import qs.services

Rectangle {
    id: root

    property string what
    signal confirmed

    Layout.fillWidth: true
    Layout.topMargin: 6
    implicitHeight: 44
    radius: height / 2
    color: area.containsMouse ? Colours.palette.m3secondaryContainer : Colours.palette.m3surfaceContainerHigh

    Text {
        anchors.centerIn: parent
        text: "Reset to default settings"
        color: Colours.palette.m3primary
        font.pixelSize: 14
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: dialog.open()
    }

    component DialogButton: Rectangle {
        id: btn

        property string label
        property bool filled
        signal clicked

        implicitWidth: t.implicitWidth + 40
        implicitHeight: 40
        radius: height / 2
        color: filled ? Colours.palette.m3primary : "transparent"
        opacity: m.containsMouse ? 0.85 : 1

        Text {
            id: t

            anchors.centerIn: parent
            text: btn.label
            color: btn.filled ? Colours.palette.m3onPrimary : Colours.palette.m3primary
            font.pixelSize: 14
        }

        MouseArea {
            id: m

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.clicked()
        }
    }

    Popup {
        id: dialog

        parent: Overlay.overlay
        anchors.centerIn: parent
        width: 340
        padding: 24
        modal: true

        background: Rectangle {
            radius: 28
            color: Colours.palette.m3surfaceContainerHigh
        }

        contentItem: ColumnLayout {
            spacing: 16

            Text {
                text: "Reset " + root.what + "?"
                color: Colours.palette.m3onSurface
                font.pixelSize: 22
            }

            Text {
                Layout.fillWidth: true
                text: "All " + root.what + " settings will go back to their defaults."
                wrapMode: Text.WordWrap
                color: Colours.palette.m3onSurfaceVariant
                font.pixelSize: 14
            }

            RowLayout {
                Layout.alignment: Qt.AlignRight
                spacing: 8

                DialogButton {
                    label: "Cancel"
                    onClicked: dialog.close()
                }

                DialogButton {
                    label: "Reset"
                    filled: true
                    onClicked: {
                        root.confirmed();
                        dialog.close();
                    }
                }
            }
        }
    }
}
