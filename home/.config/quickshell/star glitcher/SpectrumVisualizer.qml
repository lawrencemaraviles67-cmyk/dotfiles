import QtQuick
import QtQuick.Layouts

Item {
    id: root

    property color primaryColor: "#ff2a6d"
    property color secondaryColor: "#05d9e8"
    property int barCount: 24
    property real energy: 1.0
    property bool burst: false

    implicitWidth: 260
    implicitHeight: 36

    RowLayout {
        anchors.fill: parent
        spacing: 3

        Repeater {
            model: root.barCount
            delegate: Item {
                required property int index
                Layout.fillWidth: true
                Layout.fillHeight: true

                property real level: 0.25

                Timer {
                    interval: 75 + (index % 4) * 15
                    running: true
                    repeat: true
                    onTriggered: {
                        const centerBias = 1.0 - Math.abs((index - root.barCount / 2) / (root.barCount / 2)) * 0.55;
                        const boost = root.burst ? 1.45 : 1.0;
                        const raw = (0.15 + Math.random() * 0.85) * centerBias * root.energy * boost;
                        parent.level = Math.min(1.0, Math.max(0.1, raw));
                    }
                }

                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: Math.max(3, parent.height * parent.level)
                    radius: 1
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: root.secondaryColor }
                        GradientStop { position: 1.0; color: root.primaryColor }
                    }

                    Behavior on height {
                        NumberAnimation { duration: 90; easing.type: Easing.OutQuad }
                    }
                }
            }
        }
    }
}
