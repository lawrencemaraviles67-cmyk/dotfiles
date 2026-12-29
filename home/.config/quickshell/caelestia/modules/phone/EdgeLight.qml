// A glowing border that moves with the music
pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Services
import qs.services

Item {
    id: root

    property bool running
    property real radius: 30

    // How loud it is right now, 0 to 1
    readonly property real level: {
        if (!running)
            return 0;
        const values = Audio.cava.values;
        let sum = 0;
        for (let i = 0; i < values.length; i++)
            sum += values[i] || 0;
        return values.length ? Math.max(0, Math.min(1, sum / values.length * 2.2)) : 0;
    }
    property real glow: level

    Behavior on glow {
        NumberAnimation {
            duration: 90
        }
    }

    // cava only runs while the light is on
    Loader {
        active: root.running

        sourceComponent: Component {
            Item {
                ServiceRef {
                    service: Audio.cava
                }
            }
        }
    }

    // Rings stacked on the edge, fainter as they get wider
    Repeater {
        model: [[2, 1], [5, 0.4], [9, 0.22], [15, 0.13], [23, 0.07]]

        Rectangle {
            required property var modelData

            anchors.fill: parent
            radius: root.radius
            color: "transparent"
            border.width: modelData[0] * (0.6 + root.glow)
            border.color: Colours.palette.m3primary
            opacity: modelData[1] * Math.min(1, root.glow * 2.5)
            visible: opacity > 0.005
        }
    }
}
