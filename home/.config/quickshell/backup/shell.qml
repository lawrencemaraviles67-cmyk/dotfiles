import QtQuick
import Quickshell

ShellRoot {
    Variants {
        id: root

        PanelWindow {
            anchors.top: true
            anchors.left: true
            anchors.right: true
            height: 40
            color: "00000" // Material design dark background

            Text {
                anchors.centerIn: parent
                text: "Quickshell is running successfully!"
                color: "white"
                font.pixelSize: 16
            }
        }
    }
}
