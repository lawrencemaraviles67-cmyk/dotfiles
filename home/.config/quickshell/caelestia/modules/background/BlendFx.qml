import QtQuick
import qs.services

// Blends one item (a visualiser) with the wallpaper behind it: add, screen, overlay and so on.
// The item is hidden and redrawn by a shader that reads both, so it only costs anything while a mode is picked.
Item {
    id: fx

    required property Item source
    required property Item backdrop
    property string mode: "normal"
    property real amount: 1

    readonly property var modes: ({
            "add": 1,
            "screen": 2,
            "overlay": 3,
            "softlight": 4,
            "multiply": 5,
            "difference": 6,
            "dodge": 7,
            "lighten": 8
        })
    readonly property bool on: mode !== "normal" && modes[mode] !== undefined && !ExtrasState.ultraPerf && source.visible

    anchors.fill: parent
    visible: on

    ShaderEffectSource {
        id: srcTex

        sourceItem: fx.source
        live: fx.on
        hideSource: fx.on
        visible: false
    }

    ShaderEffectSource {
        id: bgTex

        sourceItem: fx.backdrop
        live: fx.on
        visible: false
    }

    ShaderEffect {
        anchors.fill: parent
        property variant src: srcTex
        property variant bg: bgTex
        property real mode: fx.modes[fx.mode] ?? 1
        property real amt: fx.amount
        fragmentShader: Qt.resolvedUrl("blend.frag.qsb")
    }
}
