import QtQuick
import qs.services

// A full-screen cover that comes in and goes out in different ways. t is how much of the screen is covered: 0 nothing, 1 everything.
Item {
    id: root

    property string type: "fade"
    property real t: 0
    property color cover: "black"
    property string dir: "up"
    property int seed: 0

    readonly property real diag: Math.sqrt(width * width + height * height)
    readonly property real tt: Math.max(0, Math.min(1, t))

    function rnd(i: int, k: int): real {
        const s = Math.sin((i + 1) * 12.9898 + k * 78.233 + root.seed * 37.719) * 43758.5453;
        return s - Math.floor(s);
    }

    // fade
    Rectangle {
        anchors.fill: parent
        visible: root.type === "fade"
        color: root.cover
        opacity: root.tt
    }

    // circle: the picture closes (or opens) like an iris
    Rectangle {
        readonly property real hole: (1 - root.tt) * root.diag * 1.05

        visible: root.type === "circle" && root.tt > 0.001
        anchors.centerIn: parent
        width: hole + root.diag * 2
        height: width
        radius: width / 2
        color: "transparent"
        border.width: root.diag
        border.color: root.cover
    }

    // slide: a sheet that moves across
    Rectangle {
        visible: root.type === "slide" && root.tt > 0.001
        width: parent.width
        height: parent.height
        color: root.cover
        x: root.dir === "left" ? -(1 - root.tt) * width : root.dir === "right" ? (1 - root.tt) * width : 0
        y: root.dir === "up" ? -(1 - root.tt) * height : root.dir === "down" ? (1 - root.tt) * height : 0
    }

    // blinds
    Repeater {
        model: root.type === "blinds" ? 12 : 0

        Rectangle {
            required property int index
            readonly property real p: Math.max(0, Math.min(1, root.tt * 1.6 - index / 12 * 0.6))

            x: 0
            width: root.width
            height: root.height / 12 * p + (p > 0 ? 1 : 0)
            y: index * (root.height / 12) + (root.height / 12 - height) / 2
            color: root.cover
        }
    }

    // zoom: a rounded square that grows from the middle
    Rectangle {
        visible: root.type === "zoom" && root.tt > 0.001
        anchors.centerIn: parent
        width: root.width * root.tt * 1.02
        height: root.height * root.tt * 1.02
        radius: Math.min(width, height) * 0.3 * (1 - root.tt)
        color: root.cover
    }

    // glitch: torn strips that flicker
    Item {
        id: gl

        property int tick: 0

        anchors.fill: parent
        visible: root.type === "glitch" && root.tt > 0.001

        Timer {
            interval: 55
            repeat: true
            running: gl.visible
            onTriggered: gl.tick++
        }

        Repeater {
            model: root.type === "glitch" ? 22 : 0

            Rectangle {
                required property int index
                readonly property real thr: root.rnd(index, 1) * 0.85

                y: index * (root.height / 22)
                height: root.height / 22 + 1
                width: root.width
                x: (root.rnd(index + gl.tick, 2) - 0.5) * 140 * Math.min(1, root.tt * 2) * (root.tt < 0.98 ? 1 : 0)
                color: root.rnd(index + gl.tick, 3) < 0.12 ? Colours.palette.m3primary : root.rnd(index + gl.tick, 3) < 0.2 ? Colours.palette.m3tertiary : root.cover
                visible: root.tt >= thr && (root.tt > 0.95 || root.rnd(index + gl.tick, 4) < 0.85)
            }
        }
    }

    // dissolve
    Repeater {
        model: root.type === "dissolve" ? 24 * 14 : 0

        Rectangle {
            required property int index

            x: (index % 24) * (root.width / 24)
            y: Math.floor(index / 24) * (root.height / 14)
            width: root.width / 24 + 1
            height: root.height / 14 + 1
            color: root.cover
            visible: root.tt >= root.rnd(index, 5) * 0.92 && root.tt > 0
        }
    }

    // old TV: the picture squeezes into a bright line, then a dot
    Item {
        anchors.fill: parent
        visible: root.type === "crt" && root.tt > 0.001

        Rectangle {
            width: parent.width
            height: parent.height / 2 * Math.min(1, root.tt * 1.6)
            color: root.cover
        }
        Rectangle {
            y: parent.height - height
            width: parent.width
            height: parent.height / 2 * Math.min(1, root.tt * 1.6)
            color: root.cover
        }
        Rectangle {
            visible: root.tt > 0.45
            anchors.centerIn: parent
            width: parent.width * Math.max(0, 1 - (root.tt - 0.45) * 1.9)
            height: 3
            radius: 2
            color: "white"
            opacity: Math.max(0, 1 - (root.tt - 0.45) * 1.5)
        }
        Rectangle {
            visible: root.tt > 0.8
            anchors.fill: parent
            color: root.cover
            opacity: (root.tt - 0.8) * 5
        }
    }
}
