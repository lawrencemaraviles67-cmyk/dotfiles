import QtQuick

Item {
    id: root

    property color primaryColor: "#ff2a6d"
    property color secondaryColor: "#05d9e8"
    property int wingCount: 6
    property real spinSpeed: 1.0
    property bool burst: false

    width: 150
    height: 150

    property real outerAngle: 0
    property real innerAngle: 0
    property real pulsePhase: 0

    Connections {
        target: root
        function onPrimaryColorChanged() { ringCanvas.requestPaint(); }
        function onSecondaryColorChanged() { ringCanvas.requestPaint(); }
    }

    NumberAnimation on outerAngle {
        from: 0
        to: 360
        duration: Math.max(2200, Math.round(14000 / Math.max(0.3, root.spinSpeed)))
        loops: Animation.Infinite
        running: true
    }

    NumberAnimation on innerAngle {
        from: 360
        to: 0
        duration: Math.max(1600, Math.round(9500 / Math.max(0.3, root.spinSpeed)))
        loops: Animation.Infinite
        running: true
    }

    NumberAnimation on pulsePhase {
        from: 0
        to: Math.PI * 2
        duration: 2400
        loops: Animation.Infinite
        running: true
    }

    Repeater {
        model: root.wingCount
        delegate: Item {
            required property int index
            width: root.width
            height: root.height
            anchors.centerIn: parent
            rotation: root.outerAngle + (360 / root.wingCount) * index

            Rectangle {
                width: 4
                height: root.burst ? 44 : (32 + Math.sin(root.pulsePhase + index) * 5)
                radius: 1
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top
                anchors.topMargin: 4
                gradient: Gradient {
                    GradientStop { position: 0.0; color: root.primaryColor }
                    GradientStop { position: 0.65; color: root.secondaryColor }
                    GradientStop { position: 1.0; color: "transparent" }
                }

                Behavior on height {
                    NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                }
            }

            Rectangle {
                width: 2
                height: 18
                color: root.secondaryColor
                opacity: 0.75
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.horizontalCenterOffset: 7
                anchors.top: parent.top
                anchors.topMargin: 14
                rotation: 18
            }
        }
    }

    Canvas {
        id: ringCanvas
        anchors.fill: parent
        rotation: root.innerAngle

        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            const cx = width / 2;
            const cy = height / 2;
            const r = Math.min(cx, cy) - 26;

            ctx.lineWidth = 2;
            ctx.strokeStyle = root.primaryColor;
            for (let i = 0; i < 4; i++) {
                const start = i * (Math.PI / 2) + 0.18;
                const end = (i + 1) * (Math.PI / 2) - 0.18;
                ctx.beginPath();
                ctx.arc(cx, cy, r, start, end);
                ctx.stroke();
            }

            ctx.lineWidth = 1.5;
            ctx.strokeStyle = root.secondaryColor;
            ctx.beginPath();
            ctx.arc(cx, cy, r - 8, 0, Math.PI * 2);
            ctx.stroke();
        }
    }

    Rectangle {
        width: root.burst ? 30 : 22
        height: root.burst ? 30 : 22
        anchors.centerIn: parent
        rotation: 45 + (root.outerAngle * 0.5)
        color: "transparent"
        border.color: root.primaryColor
        border.width: 2

        Rectangle {
            width: 10
            height: 10
            anchors.centerIn: parent
            color: root.secondaryColor
        }
    }
}
