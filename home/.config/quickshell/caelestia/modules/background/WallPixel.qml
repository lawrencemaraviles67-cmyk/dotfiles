pragma ComponentBehavior: Bound

import QtQuick
import qs.services

// Pixelation for still wallpapers: blocks of a chosen size, optional fewer colours, and a pulse that
// pixelates the picture each time the palette changes. A playing video wallpaper is drawn outside the shell, so it is not touched.
Item {
    id: root

    required property Item target
    property real kick: 0
    readonly property bool on: ExtrasState.pixOn || (ExtrasState.pixPulse && ExtrasState.palOn)
    readonly property real size: Number(ExtrasState.pixSize)
    readonly property real amount: (ExtrasState.pixOn ? Number(ExtrasState.pixMix) : 0) * (1 - kick) + kick
    readonly property real px: ExtrasState.pixOn ? size + kick * Number(ExtrasState.pixPulseSize) : Math.max(1, kick * Number(ExtrasState.pixPulseSize))

    Binding {
        target: root.target
        property: "layer.enabled"
        value: root.on
    }

    Binding {
        target: root.target
        property: "layer.effect"
        value: root.on ? fx : null
        restoreMode: Binding.RestoreNone
    }

    Component {
        id: fx

        ShaderEffect {
            property real px: root.px
            property real amount: root.amount
            property real levels: ExtrasState.pixOn ? Number(ExtrasState.pixLevels) : 0
            property vector2d size: Qt.vector2d(width, height)

            fragmentShader: Qt.resolvedUrl("pixel.frag.qsb")
        }
    }

    SequentialAnimation {
        id: pulse

        NumberAnimation {
            target: root
            property: "kick"
            to: 1
            duration: Math.max(40, Number(ExtrasState.pixPulseMs) * 0.35)
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: root
            property: "kick"
            to: 0
            duration: Math.max(60, Number(ExtrasState.pixPulseMs) * 0.65)
            easing.type: Easing.InOutQuad
        }
    }

    Connections {
        target: ExtrasState

        function onPalPulseChanged(): void {
            if (ExtrasState.pixPulse) {
                pulse.restart();
            }
        }
    }
}
