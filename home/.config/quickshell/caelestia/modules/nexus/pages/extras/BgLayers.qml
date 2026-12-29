import QtQuick
import Quickshell
import Quickshell.Io
import QtQuick.Layouts
import Caelestia.Config
import qs.services
import qs.modules.nexus.common

PageBase {
    id: page

    title: "Visualiser layers"
    isSubPage: true

    ColumnLayout {
        id: root

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: page.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

    SectionHeader {
        text: "Visualiser layers"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.vz
        visible: true
        text: "Visualiser layers"
        subtext: "Up to five visualisers on top of each other. Each one is bars, a wave, a glow or particles, with its own settings"
        checked: ExtrasState.vz
        onToggled: ExtrasState.vz = checked
    }

    SliderRow {
        visible: ExtrasState.vz
        icon: "layers"
        label: "How many layers"
        valueLabel: ExtrasState.vzCount.toFixed(1)
        value: (ExtrasState.vzCount - 1) / (5 - 1)
        onMoved: v => ExtrasState.vzCount = 1 + v * (5 - 1)
    }

    Rectangle {
        visible: ExtrasState.vz
        Layout.fillWidth: true
        implicitHeight: 46 + flow_vzBlend.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Blend mode for layers on the desktop (layers 1 to 3)"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_vzBlend

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["normal", "Normal (no blending)"], ["add", "Add (light up)"], ["screen", "Screen"], ["overlay", "Overlay"], ["softlight", "Soft light"], ["multiply", "Multiply"], ["difference", "Difference"], ["dodge", "Colour dodge"], ["lighten", "Lighten"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.vzBlend === modelData[0]

                    width: optText.implicitWidth + 30
                    height: 34
                    radius: current ? 17 : 10
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    Text {
                        id: optText

                        anchors.centerIn: parent
                        text: opt.modelData[1]
                        color: opt.current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        font.pixelSize: 13
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ExtrasState.vzBlend = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzBlend !== 'normal'
        icon: "tune"
        label: "Blend strength"
        valueLabel: Math.round(ExtrasState.vzBlendAmt * 100) + "%"
        value: (ExtrasState.vzBlendAmt - 0.1) / (1 - 0.1)
        onMoved: v => ExtrasState.vzBlendAmt = 0.1 + v * (1 - 0.1)
    }

    Rectangle {
        visible: ExtrasState.vz
        Layout.fillWidth: true
        implicitHeight: 46 + flow_vzSource.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "React to"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_vzSource

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["output", "Music and anything the speakers play"], ["mic", "Microphone only"], ["both", "Speakers and microphone"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.vzSource === modelData[0]

                    width: optText.implicitWidth + 30
                    height: 34
                    radius: current ? 17 : 10
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    Text {
                        id: optText

                        anchors.centerIn: parent
                        text: opt.modelData[1]
                        color: opt.current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        font.pixelSize: 13
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ExtrasState.vzSource = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.vz
        icon: "speed"
        label: "Frames per second (lower is lighter)"
        valueLabel: ExtrasState.vzFps.toFixed(1)
        value: (ExtrasState.vzFps - 10) / (60 - 10)
        onMoved: v => ExtrasState.vzFps = 10 + v * (60 - 10)
    }

    SliderRow {
        visible: ExtrasState.vz
        icon: "photo_size_select_large"
        label: "Drawing quality (lower is lighter)"
        valueLabel: Math.round(ExtrasState.vzScale * 100) + "%"
        value: (ExtrasState.vzScale - 0.25) / (1 - 0.25)
        onMoved: v => ExtrasState.vzScale = 0.25 + v * (1 - 0.25)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzSource !== 'output'
        icon: "mic"
        label: "Microphone sensitivity"
        valueLabel: ExtrasState.vzMicSens.toFixed(2) + "x"
        value: (ExtrasState.vzMicSens - 0.3) / (4 - 0.3)
        onMoved: v => ExtrasState.vzMicSens = 0.3 + v * (4 - 0.3)
    }

    ToggleRow {
        visible: ExtrasState.vz && ExtrasState.vzSource !== 'output'
        text: "Noise suppression"
        subtext: "Learns the steady background noise (fans, hiss, hum) and removes it, so only voices and real sounds move the visualiser"
        checked: ExtrasState.vzNs
        onToggled: ExtrasState.vzNs = checked
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzSource !== 'output' && ExtrasState.vzNs
        icon: "noise_control_on"
        label: "Suppression strength"
        valueLabel: ExtrasState.vzNsAmt.toFixed(2) + "x"
        value: (ExtrasState.vzNsAmt - 0.2) / (2 - 0.2)
        onMoved: v => ExtrasState.vzNsAmt = 0.2 + v * (2 - 0.2)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzSource !== 'output' && ExtrasState.vzNs
        icon: "vertical_align_bottom"
        label: "Silence gate (ignores anything quieter than this)"
        valueLabel: Math.round(ExtrasState.vzNsGate * 100) + "%"
        value: (ExtrasState.vzNsGate - 0) / (0.4 - 0)
        onMoved: v => ExtrasState.vzNsGate = 0 + v * (0.4 - 0)
    }

    Rectangle {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 1
        Layout.fillWidth: true
        implicitHeight: 46 + flow_vzType_1.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Layer 1: type"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_vzType_1

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["bars", "Bars"], ["levels", "Levels (stacked blocks)"], ["dots", "Dots"], ["wave", "Wave"], ["glow", "Glow"], ["particles", "Particles"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.vzType_1 === modelData[0]

                    width: optText.implicitWidth + 30
                    height: 34
                    radius: current ? 17 : 10
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    Text {
                        id: optText

                        anchors.centerIn: parent
                        text: opt.modelData[1]
                        color: opt.current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        font.pixelSize: 13
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ExtrasState.vzType_1 = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 1
        Layout.fillWidth: true
        implicitHeight: 46 + flow_vzSide_1.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Layer 1: placement"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_vzSide_1

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["bottom", "Bottom"], ["top", "Top"], ["left", "Left"], ["right", "Right"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.vzSide_1 === modelData[0]

                    width: optText.implicitWidth + 30
                    height: 34
                    radius: current ? 17 : 10
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    Text {
                        id: optText

                        anchors.centerIn: parent
                        text: opt.modelData[1]
                        color: opt.current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        font.pixelSize: 13
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ExtrasState.vzSide_1 = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 1
        Layout.fillWidth: true
        implicitHeight: 46 + flow_vzColor_1.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Layer 1: colour"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_vzColor_1

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["primary", "Primary"], ["secondary", "Secondary"], ["tertiary", "Tertiary"], ["theme", "Theme mix"], ["rainbow", "Rainbow"], ["white", "White"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.vzColor_1 === modelData[0]

                    width: optText.implicitWidth + 30
                    height: 34
                    radius: current ? 17 : 10
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    Text {
                        id: optText

                        anchors.centerIn: parent
                        text: opt.modelData[1]
                        color: opt.current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        font.pixelSize: 13
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ExtrasState.vzColor_1 = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 1 && (ExtrasState.vzType_1 === 'bars' || ExtrasState.vzType_1 === 'levels' || ExtrasState.vzType_1 === 'dots' || ExtrasState.vzType_1 === 'wave' || ExtrasState.vzType_1 === 'glow')
        icon: "height"
        label: "Layer 1: size"
        valueLabel: Math.round(ExtrasState.vzSize_1 * 100) + "%"
        value: (ExtrasState.vzSize_1 - 0.05) / (0.8 - 0.05)
        onMoved: v => ExtrasState.vzSize_1 = 0.05 + v * (0.8 - 0.05)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 1 && (ExtrasState.vzType_1 === 'bars' || ExtrasState.vzType_1 === 'levels' || ExtrasState.vzType_1 === 'dots')
        icon: "bar_chart"
        label: "Layer 1: bar count"
        valueLabel: ExtrasState.vzBars_1.toFixed(1)
        value: (ExtrasState.vzBars_1 - 4) / (120 - 4)
        onMoved: v => ExtrasState.vzBars_1 = 4 + v * (120 - 4)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 1 && (ExtrasState.vzType_1 === 'levels' || ExtrasState.vzType_1 === 'dots')
        icon: "stacks"
        label: "Layer 1: blocks or dots in each stack"
        valueLabel: ExtrasState.vzSegs_1.toFixed(1)
        value: (ExtrasState.vzSegs_1 - 3) / (40 - 3)
        onMoved: v => ExtrasState.vzSegs_1 = 3 + v * (40 - 3)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 1
        icon: "layers"
        label: "Layer 1: stacking layer (1 to 3 behind your windows, 4 and 5 in front of them)"
        valueLabel: ExtrasState.vzZ_1.toFixed(1)
        value: (ExtrasState.vzZ_1 - 1) / (5 - 1)
        onMoved: v => ExtrasState.vzZ_1 = 1 + v * (5 - 1)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 1
        icon: "graphic_eq"
        label: "Layer 1: sensitivity"
        valueLabel: ExtrasState.vzSens_1.toFixed(2) + "x"
        value: (ExtrasState.vzSens_1 - 0.3) / (4 - 0.3)
        onMoved: v => ExtrasState.vzSens_1 = 0.3 + v * (4 - 0.3)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 1
        icon: "opacity"
        label: "Layer 1: opacity"
        valueLabel: Math.round(ExtrasState.vzOpacity_1 * 100) + "%"
        value: (ExtrasState.vzOpacity_1 - 0.1) / (1 - 0.1)
        onMoved: v => ExtrasState.vzOpacity_1 = 0.1 + v * (1 - 0.1)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 1
        icon: "blur_on"
        label: "Layer 1: glow strength"
        valueLabel: ExtrasState.vzGlowStr_1.toFixed(2) + "x"
        value: (ExtrasState.vzGlowStr_1 - 0) / (2 - 0)
        onMoved: v => ExtrasState.vzGlowStr_1 = 0 + v * (2 - 0)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 1
        icon: "light_mode"
        label: "Layer 1: glow intensity"
        valueLabel: ExtrasState.vzGlowInt_1.toFixed(2) + "x"
        value: (ExtrasState.vzGlowInt_1 - 0.1) / (1.5 - 0.1)
        onMoved: v => ExtrasState.vzGlowInt_1 = 0.1 + v * (1.5 - 0.1)
    }

    ToggleRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 1
        text: "Layer 1: shapes glow"
        subtext: "A soft halo in the colour of every shape, bars, dots and particles too"
        checked: ExtrasState.vzNeon_1
        onToggled: ExtrasState.vzNeon_1 = checked
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 1 && ExtrasState.vzNeon_1
        icon: "flare"
        label: "Layer 1: shape glow amount"
        valueLabel: ExtrasState.vzNeonAmt_1.toFixed(2) + "x"
        value: (ExtrasState.vzNeonAmt_1 - 0.2) / (2 - 0.2)
        onMoved: v => ExtrasState.vzNeonAmt_1 = 0.2 + v * (2 - 0.2)
    }

    Rectangle {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 1 && (ExtrasState.vzType_1 === 'particles')
        Layout.fillWidth: true
        implicitHeight: 46 + flow_vzPShape_1.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Layer 1: particle shape"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_vzPShape_1

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["circle", "Circle"], ["gradcircle", "Gradient circle"], ["square", "Square"], ["gradsquare", "Gradient square"], ["material", "Material You shapes"], ["all", "All of them, random"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.vzPShape_1 === modelData[0]

                    width: optText.implicitWidth + 30
                    height: 34
                    radius: current ? 17 : 10
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    Text {
                        id: optText

                        anchors.centerIn: parent
                        text: opt.modelData[1]
                        color: opt.current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        font.pixelSize: 13
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ExtrasState.vzPShape_1 = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 1 && (ExtrasState.vzType_1 === 'particles')
        Layout.fillWidth: true
        implicitHeight: 46 + flow_vzPOrigin_1.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Layer 1: particles come from"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_vzPOrigin_1

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["edge", "The placement edge"], ["center", "The screen centre"], ["ring", "A ring around the centre"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.vzPOrigin_1 === modelData[0]

                    width: optText.implicitWidth + 30
                    height: 34
                    radius: current ? 17 : 10
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    Text {
                        id: optText

                        anchors.centerIn: parent
                        text: opt.modelData[1]
                        color: opt.current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        font.pixelSize: 13
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ExtrasState.vzPOrigin_1 = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 1 && (ExtrasState.vzType_1 === 'particles')
        icon: "scatter_plot"
        label: "Layer 1: particle count"
        valueLabel: ExtrasState.vzPCount_1.toFixed(1)
        value: (ExtrasState.vzPCount_1 - 10) / (400 - 10)
        onMoved: v => ExtrasState.vzPCount_1 = 10 + v * (400 - 10)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 1 && (ExtrasState.vzType_1 === 'particles')
        icon: "photo_size_select_small"
        label: "Layer 1: particle size"
        valueLabel: Math.round(ExtrasState.vzPSize_1) + " px"
        value: (ExtrasState.vzPSize_1 - 2) / (40 - 2)
        onMoved: v => ExtrasState.vzPSize_1 = 2 + v * (40 - 2)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 1 && (ExtrasState.vzType_1 === 'particles')
        icon: "speed"
        label: "Layer 1: particle speed"
        valueLabel: ExtrasState.vzPSpeed_1.toFixed(2) + "x"
        value: (ExtrasState.vzPSpeed_1 - 0.2) / (4 - 0.2)
        onMoved: v => ExtrasState.vzPSpeed_1 = 0.2 + v * (4 - 0.2)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 1 && (ExtrasState.vzType_1 === 'particles')
        icon: "flare"
        label: "Layer 1: particle glow sensitivity"
        valueLabel: ExtrasState.vzPGlowSens_1.toFixed(2) + "x"
        value: (ExtrasState.vzPGlowSens_1 - 0) / (3 - 0)
        onMoved: v => ExtrasState.vzPGlowSens_1 = 0 + v * (3 - 0)
    }

    Rectangle {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 2
        Layout.fillWidth: true
        implicitHeight: 46 + flow_vzType_2.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Layer 2: type"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_vzType_2

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["bars", "Bars"], ["levels", "Levels (stacked blocks)"], ["dots", "Dots"], ["wave", "Wave"], ["glow", "Glow"], ["particles", "Particles"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.vzType_2 === modelData[0]

                    width: optText.implicitWidth + 30
                    height: 34
                    radius: current ? 17 : 10
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    Text {
                        id: optText

                        anchors.centerIn: parent
                        text: opt.modelData[1]
                        color: opt.current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        font.pixelSize: 13
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ExtrasState.vzType_2 = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 2
        Layout.fillWidth: true
        implicitHeight: 46 + flow_vzSide_2.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Layer 2: placement"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_vzSide_2

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["bottom", "Bottom"], ["top", "Top"], ["left", "Left"], ["right", "Right"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.vzSide_2 === modelData[0]

                    width: optText.implicitWidth + 30
                    height: 34
                    radius: current ? 17 : 10
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    Text {
                        id: optText

                        anchors.centerIn: parent
                        text: opt.modelData[1]
                        color: opt.current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        font.pixelSize: 13
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ExtrasState.vzSide_2 = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 2
        Layout.fillWidth: true
        implicitHeight: 46 + flow_vzColor_2.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Layer 2: colour"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_vzColor_2

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["primary", "Primary"], ["secondary", "Secondary"], ["tertiary", "Tertiary"], ["theme", "Theme mix"], ["rainbow", "Rainbow"], ["white", "White"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.vzColor_2 === modelData[0]

                    width: optText.implicitWidth + 30
                    height: 34
                    radius: current ? 17 : 10
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    Text {
                        id: optText

                        anchors.centerIn: parent
                        text: opt.modelData[1]
                        color: opt.current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        font.pixelSize: 13
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ExtrasState.vzColor_2 = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 2 && (ExtrasState.vzType_2 === 'bars' || ExtrasState.vzType_2 === 'levels' || ExtrasState.vzType_2 === 'dots' || ExtrasState.vzType_2 === 'wave' || ExtrasState.vzType_2 === 'glow')
        icon: "height"
        label: "Layer 2: size"
        valueLabel: Math.round(ExtrasState.vzSize_2 * 100) + "%"
        value: (ExtrasState.vzSize_2 - 0.05) / (0.8 - 0.05)
        onMoved: v => ExtrasState.vzSize_2 = 0.05 + v * (0.8 - 0.05)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 2 && (ExtrasState.vzType_2 === 'bars' || ExtrasState.vzType_2 === 'levels' || ExtrasState.vzType_2 === 'dots')
        icon: "bar_chart"
        label: "Layer 2: bar count"
        valueLabel: ExtrasState.vzBars_2.toFixed(1)
        value: (ExtrasState.vzBars_2 - 4) / (120 - 4)
        onMoved: v => ExtrasState.vzBars_2 = 4 + v * (120 - 4)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 2 && (ExtrasState.vzType_2 === 'levels' || ExtrasState.vzType_2 === 'dots')
        icon: "stacks"
        label: "Layer 2: blocks or dots in each stack"
        valueLabel: ExtrasState.vzSegs_2.toFixed(1)
        value: (ExtrasState.vzSegs_2 - 3) / (40 - 3)
        onMoved: v => ExtrasState.vzSegs_2 = 3 + v * (40 - 3)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 2
        icon: "layers"
        label: "Layer 2: stacking layer (1 to 3 behind your windows, 4 and 5 in front of them)"
        valueLabel: ExtrasState.vzZ_2.toFixed(1)
        value: (ExtrasState.vzZ_2 - 1) / (5 - 1)
        onMoved: v => ExtrasState.vzZ_2 = 1 + v * (5 - 1)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 2
        icon: "graphic_eq"
        label: "Layer 2: sensitivity"
        valueLabel: ExtrasState.vzSens_2.toFixed(2) + "x"
        value: (ExtrasState.vzSens_2 - 0.3) / (4 - 0.3)
        onMoved: v => ExtrasState.vzSens_2 = 0.3 + v * (4 - 0.3)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 2
        icon: "opacity"
        label: "Layer 2: opacity"
        valueLabel: Math.round(ExtrasState.vzOpacity_2 * 100) + "%"
        value: (ExtrasState.vzOpacity_2 - 0.1) / (1 - 0.1)
        onMoved: v => ExtrasState.vzOpacity_2 = 0.1 + v * (1 - 0.1)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 2
        icon: "blur_on"
        label: "Layer 2: glow strength"
        valueLabel: ExtrasState.vzGlowStr_2.toFixed(2) + "x"
        value: (ExtrasState.vzGlowStr_2 - 0) / (2 - 0)
        onMoved: v => ExtrasState.vzGlowStr_2 = 0 + v * (2 - 0)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 2
        icon: "light_mode"
        label: "Layer 2: glow intensity"
        valueLabel: ExtrasState.vzGlowInt_2.toFixed(2) + "x"
        value: (ExtrasState.vzGlowInt_2 - 0.1) / (1.5 - 0.1)
        onMoved: v => ExtrasState.vzGlowInt_2 = 0.1 + v * (1.5 - 0.1)
    }

    ToggleRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 2
        text: "Layer 2: shapes glow"
        subtext: "A soft halo in the colour of every shape, bars, dots and particles too"
        checked: ExtrasState.vzNeon_2
        onToggled: ExtrasState.vzNeon_2 = checked
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 2 && ExtrasState.vzNeon_2
        icon: "flare"
        label: "Layer 2: shape glow amount"
        valueLabel: ExtrasState.vzNeonAmt_2.toFixed(2) + "x"
        value: (ExtrasState.vzNeonAmt_2 - 0.2) / (2 - 0.2)
        onMoved: v => ExtrasState.vzNeonAmt_2 = 0.2 + v * (2 - 0.2)
    }

    Rectangle {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 2 && (ExtrasState.vzType_2 === 'particles')
        Layout.fillWidth: true
        implicitHeight: 46 + flow_vzPShape_2.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Layer 2: particle shape"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_vzPShape_2

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["circle", "Circle"], ["gradcircle", "Gradient circle"], ["square", "Square"], ["gradsquare", "Gradient square"], ["material", "Material You shapes"], ["all", "All of them, random"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.vzPShape_2 === modelData[0]

                    width: optText.implicitWidth + 30
                    height: 34
                    radius: current ? 17 : 10
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    Text {
                        id: optText

                        anchors.centerIn: parent
                        text: opt.modelData[1]
                        color: opt.current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        font.pixelSize: 13
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ExtrasState.vzPShape_2 = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 2 && (ExtrasState.vzType_2 === 'particles')
        Layout.fillWidth: true
        implicitHeight: 46 + flow_vzPOrigin_2.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Layer 2: particles come from"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_vzPOrigin_2

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["edge", "The placement edge"], ["center", "The screen centre"], ["ring", "A ring around the centre"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.vzPOrigin_2 === modelData[0]

                    width: optText.implicitWidth + 30
                    height: 34
                    radius: current ? 17 : 10
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    Text {
                        id: optText

                        anchors.centerIn: parent
                        text: opt.modelData[1]
                        color: opt.current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        font.pixelSize: 13
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ExtrasState.vzPOrigin_2 = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 2 && (ExtrasState.vzType_2 === 'particles')
        icon: "scatter_plot"
        label: "Layer 2: particle count"
        valueLabel: ExtrasState.vzPCount_2.toFixed(1)
        value: (ExtrasState.vzPCount_2 - 10) / (400 - 10)
        onMoved: v => ExtrasState.vzPCount_2 = 10 + v * (400 - 10)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 2 && (ExtrasState.vzType_2 === 'particles')
        icon: "photo_size_select_small"
        label: "Layer 2: particle size"
        valueLabel: Math.round(ExtrasState.vzPSize_2) + " px"
        value: (ExtrasState.vzPSize_2 - 2) / (40 - 2)
        onMoved: v => ExtrasState.vzPSize_2 = 2 + v * (40 - 2)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 2 && (ExtrasState.vzType_2 === 'particles')
        icon: "speed"
        label: "Layer 2: particle speed"
        valueLabel: ExtrasState.vzPSpeed_2.toFixed(2) + "x"
        value: (ExtrasState.vzPSpeed_2 - 0.2) / (4 - 0.2)
        onMoved: v => ExtrasState.vzPSpeed_2 = 0.2 + v * (4 - 0.2)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 2 && (ExtrasState.vzType_2 === 'particles')
        icon: "flare"
        label: "Layer 2: particle glow sensitivity"
        valueLabel: ExtrasState.vzPGlowSens_2.toFixed(2) + "x"
        value: (ExtrasState.vzPGlowSens_2 - 0) / (3 - 0)
        onMoved: v => ExtrasState.vzPGlowSens_2 = 0 + v * (3 - 0)
    }

    Rectangle {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 3
        Layout.fillWidth: true
        implicitHeight: 46 + flow_vzType_3.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Layer 3: type"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_vzType_3

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["bars", "Bars"], ["levels", "Levels (stacked blocks)"], ["dots", "Dots"], ["wave", "Wave"], ["glow", "Glow"], ["particles", "Particles"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.vzType_3 === modelData[0]

                    width: optText.implicitWidth + 30
                    height: 34
                    radius: current ? 17 : 10
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    Text {
                        id: optText

                        anchors.centerIn: parent
                        text: opt.modelData[1]
                        color: opt.current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        font.pixelSize: 13
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ExtrasState.vzType_3 = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 3
        Layout.fillWidth: true
        implicitHeight: 46 + flow_vzSide_3.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Layer 3: placement"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_vzSide_3

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["bottom", "Bottom"], ["top", "Top"], ["left", "Left"], ["right", "Right"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.vzSide_3 === modelData[0]

                    width: optText.implicitWidth + 30
                    height: 34
                    radius: current ? 17 : 10
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    Text {
                        id: optText

                        anchors.centerIn: parent
                        text: opt.modelData[1]
                        color: opt.current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        font.pixelSize: 13
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ExtrasState.vzSide_3 = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 3
        Layout.fillWidth: true
        implicitHeight: 46 + flow_vzColor_3.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Layer 3: colour"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_vzColor_3

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["primary", "Primary"], ["secondary", "Secondary"], ["tertiary", "Tertiary"], ["theme", "Theme mix"], ["rainbow", "Rainbow"], ["white", "White"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.vzColor_3 === modelData[0]

                    width: optText.implicitWidth + 30
                    height: 34
                    radius: current ? 17 : 10
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    Text {
                        id: optText

                        anchors.centerIn: parent
                        text: opt.modelData[1]
                        color: opt.current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        font.pixelSize: 13
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ExtrasState.vzColor_3 = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 3 && (ExtrasState.vzType_3 === 'bars' || ExtrasState.vzType_3 === 'levels' || ExtrasState.vzType_3 === 'dots' || ExtrasState.vzType_3 === 'wave' || ExtrasState.vzType_3 === 'glow')
        icon: "height"
        label: "Layer 3: size"
        valueLabel: Math.round(ExtrasState.vzSize_3 * 100) + "%"
        value: (ExtrasState.vzSize_3 - 0.05) / (0.8 - 0.05)
        onMoved: v => ExtrasState.vzSize_3 = 0.05 + v * (0.8 - 0.05)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 3 && (ExtrasState.vzType_3 === 'bars' || ExtrasState.vzType_3 === 'levels' || ExtrasState.vzType_3 === 'dots')
        icon: "bar_chart"
        label: "Layer 3: bar count"
        valueLabel: ExtrasState.vzBars_3.toFixed(1)
        value: (ExtrasState.vzBars_3 - 4) / (120 - 4)
        onMoved: v => ExtrasState.vzBars_3 = 4 + v * (120 - 4)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 3 && (ExtrasState.vzType_3 === 'levels' || ExtrasState.vzType_3 === 'dots')
        icon: "stacks"
        label: "Layer 3: blocks or dots in each stack"
        valueLabel: ExtrasState.vzSegs_3.toFixed(1)
        value: (ExtrasState.vzSegs_3 - 3) / (40 - 3)
        onMoved: v => ExtrasState.vzSegs_3 = 3 + v * (40 - 3)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 3
        icon: "layers"
        label: "Layer 3: stacking layer (1 to 3 behind your windows, 4 and 5 in front of them)"
        valueLabel: ExtrasState.vzZ_3.toFixed(1)
        value: (ExtrasState.vzZ_3 - 1) / (5 - 1)
        onMoved: v => ExtrasState.vzZ_3 = 1 + v * (5 - 1)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 3
        icon: "graphic_eq"
        label: "Layer 3: sensitivity"
        valueLabel: ExtrasState.vzSens_3.toFixed(2) + "x"
        value: (ExtrasState.vzSens_3 - 0.3) / (4 - 0.3)
        onMoved: v => ExtrasState.vzSens_3 = 0.3 + v * (4 - 0.3)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 3
        icon: "opacity"
        label: "Layer 3: opacity"
        valueLabel: Math.round(ExtrasState.vzOpacity_3 * 100) + "%"
        value: (ExtrasState.vzOpacity_3 - 0.1) / (1 - 0.1)
        onMoved: v => ExtrasState.vzOpacity_3 = 0.1 + v * (1 - 0.1)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 3
        icon: "blur_on"
        label: "Layer 3: glow strength"
        valueLabel: ExtrasState.vzGlowStr_3.toFixed(2) + "x"
        value: (ExtrasState.vzGlowStr_3 - 0) / (2 - 0)
        onMoved: v => ExtrasState.vzGlowStr_3 = 0 + v * (2 - 0)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 3
        icon: "light_mode"
        label: "Layer 3: glow intensity"
        valueLabel: ExtrasState.vzGlowInt_3.toFixed(2) + "x"
        value: (ExtrasState.vzGlowInt_3 - 0.1) / (1.5 - 0.1)
        onMoved: v => ExtrasState.vzGlowInt_3 = 0.1 + v * (1.5 - 0.1)
    }

    ToggleRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 3
        text: "Layer 3: shapes glow"
        subtext: "A soft halo in the colour of every shape, bars, dots and particles too"
        checked: ExtrasState.vzNeon_3
        onToggled: ExtrasState.vzNeon_3 = checked
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 3 && ExtrasState.vzNeon_3
        icon: "flare"
        label: "Layer 3: shape glow amount"
        valueLabel: ExtrasState.vzNeonAmt_3.toFixed(2) + "x"
        value: (ExtrasState.vzNeonAmt_3 - 0.2) / (2 - 0.2)
        onMoved: v => ExtrasState.vzNeonAmt_3 = 0.2 + v * (2 - 0.2)
    }

    Rectangle {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 3 && (ExtrasState.vzType_3 === 'particles')
        Layout.fillWidth: true
        implicitHeight: 46 + flow_vzPShape_3.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Layer 3: particle shape"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_vzPShape_3

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["circle", "Circle"], ["gradcircle", "Gradient circle"], ["square", "Square"], ["gradsquare", "Gradient square"], ["material", "Material You shapes"], ["all", "All of them, random"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.vzPShape_3 === modelData[0]

                    width: optText.implicitWidth + 30
                    height: 34
                    radius: current ? 17 : 10
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    Text {
                        id: optText

                        anchors.centerIn: parent
                        text: opt.modelData[1]
                        color: opt.current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        font.pixelSize: 13
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ExtrasState.vzPShape_3 = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 3 && (ExtrasState.vzType_3 === 'particles')
        Layout.fillWidth: true
        implicitHeight: 46 + flow_vzPOrigin_3.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Layer 3: particles come from"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_vzPOrigin_3

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["edge", "The placement edge"], ["center", "The screen centre"], ["ring", "A ring around the centre"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.vzPOrigin_3 === modelData[0]

                    width: optText.implicitWidth + 30
                    height: 34
                    radius: current ? 17 : 10
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    Text {
                        id: optText

                        anchors.centerIn: parent
                        text: opt.modelData[1]
                        color: opt.current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        font.pixelSize: 13
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ExtrasState.vzPOrigin_3 = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 3 && (ExtrasState.vzType_3 === 'particles')
        icon: "scatter_plot"
        label: "Layer 3: particle count"
        valueLabel: ExtrasState.vzPCount_3.toFixed(1)
        value: (ExtrasState.vzPCount_3 - 10) / (400 - 10)
        onMoved: v => ExtrasState.vzPCount_3 = 10 + v * (400 - 10)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 3 && (ExtrasState.vzType_3 === 'particles')
        icon: "photo_size_select_small"
        label: "Layer 3: particle size"
        valueLabel: Math.round(ExtrasState.vzPSize_3) + " px"
        value: (ExtrasState.vzPSize_3 - 2) / (40 - 2)
        onMoved: v => ExtrasState.vzPSize_3 = 2 + v * (40 - 2)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 3 && (ExtrasState.vzType_3 === 'particles')
        icon: "speed"
        label: "Layer 3: particle speed"
        valueLabel: ExtrasState.vzPSpeed_3.toFixed(2) + "x"
        value: (ExtrasState.vzPSpeed_3 - 0.2) / (4 - 0.2)
        onMoved: v => ExtrasState.vzPSpeed_3 = 0.2 + v * (4 - 0.2)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 3 && (ExtrasState.vzType_3 === 'particles')
        icon: "flare"
        label: "Layer 3: particle glow sensitivity"
        valueLabel: ExtrasState.vzPGlowSens_3.toFixed(2) + "x"
        value: (ExtrasState.vzPGlowSens_3 - 0) / (3 - 0)
        onMoved: v => ExtrasState.vzPGlowSens_3 = 0 + v * (3 - 0)
    }

    Rectangle {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 4
        Layout.fillWidth: true
        implicitHeight: 46 + flow_vzType_4.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Layer 4: type"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_vzType_4

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["bars", "Bars"], ["levels", "Levels (stacked blocks)"], ["dots", "Dots"], ["wave", "Wave"], ["glow", "Glow"], ["particles", "Particles"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.vzType_4 === modelData[0]

                    width: optText.implicitWidth + 30
                    height: 34
                    radius: current ? 17 : 10
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    Text {
                        id: optText

                        anchors.centerIn: parent
                        text: opt.modelData[1]
                        color: opt.current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        font.pixelSize: 13
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ExtrasState.vzType_4 = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 4
        Layout.fillWidth: true
        implicitHeight: 46 + flow_vzSide_4.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Layer 4: placement"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_vzSide_4

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["bottom", "Bottom"], ["top", "Top"], ["left", "Left"], ["right", "Right"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.vzSide_4 === modelData[0]

                    width: optText.implicitWidth + 30
                    height: 34
                    radius: current ? 17 : 10
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    Text {
                        id: optText

                        anchors.centerIn: parent
                        text: opt.modelData[1]
                        color: opt.current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        font.pixelSize: 13
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ExtrasState.vzSide_4 = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 4
        Layout.fillWidth: true
        implicitHeight: 46 + flow_vzColor_4.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Layer 4: colour"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_vzColor_4

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["primary", "Primary"], ["secondary", "Secondary"], ["tertiary", "Tertiary"], ["theme", "Theme mix"], ["rainbow", "Rainbow"], ["white", "White"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.vzColor_4 === modelData[0]

                    width: optText.implicitWidth + 30
                    height: 34
                    radius: current ? 17 : 10
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    Text {
                        id: optText

                        anchors.centerIn: parent
                        text: opt.modelData[1]
                        color: opt.current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        font.pixelSize: 13
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ExtrasState.vzColor_4 = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 4 && (ExtrasState.vzType_4 === 'bars' || ExtrasState.vzType_4 === 'levels' || ExtrasState.vzType_4 === 'dots' || ExtrasState.vzType_4 === 'wave' || ExtrasState.vzType_4 === 'glow')
        icon: "height"
        label: "Layer 4: size"
        valueLabel: Math.round(ExtrasState.vzSize_4 * 100) + "%"
        value: (ExtrasState.vzSize_4 - 0.05) / (0.8 - 0.05)
        onMoved: v => ExtrasState.vzSize_4 = 0.05 + v * (0.8 - 0.05)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 4 && (ExtrasState.vzType_4 === 'bars' || ExtrasState.vzType_4 === 'levels' || ExtrasState.vzType_4 === 'dots')
        icon: "bar_chart"
        label: "Layer 4: bar count"
        valueLabel: ExtrasState.vzBars_4.toFixed(1)
        value: (ExtrasState.vzBars_4 - 4) / (120 - 4)
        onMoved: v => ExtrasState.vzBars_4 = 4 + v * (120 - 4)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 4 && (ExtrasState.vzType_4 === 'levels' || ExtrasState.vzType_4 === 'dots')
        icon: "stacks"
        label: "Layer 4: blocks or dots in each stack"
        valueLabel: ExtrasState.vzSegs_4.toFixed(1)
        value: (ExtrasState.vzSegs_4 - 3) / (40 - 3)
        onMoved: v => ExtrasState.vzSegs_4 = 3 + v * (40 - 3)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 4
        icon: "layers"
        label: "Layer 4: stacking layer (1 to 3 behind your windows, 4 and 5 in front of them)"
        valueLabel: ExtrasState.vzZ_4.toFixed(1)
        value: (ExtrasState.vzZ_4 - 1) / (5 - 1)
        onMoved: v => ExtrasState.vzZ_4 = 1 + v * (5 - 1)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 4
        icon: "graphic_eq"
        label: "Layer 4: sensitivity"
        valueLabel: ExtrasState.vzSens_4.toFixed(2) + "x"
        value: (ExtrasState.vzSens_4 - 0.3) / (4 - 0.3)
        onMoved: v => ExtrasState.vzSens_4 = 0.3 + v * (4 - 0.3)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 4
        icon: "opacity"
        label: "Layer 4: opacity"
        valueLabel: Math.round(ExtrasState.vzOpacity_4 * 100) + "%"
        value: (ExtrasState.vzOpacity_4 - 0.1) / (1 - 0.1)
        onMoved: v => ExtrasState.vzOpacity_4 = 0.1 + v * (1 - 0.1)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 4
        icon: "blur_on"
        label: "Layer 4: glow strength"
        valueLabel: ExtrasState.vzGlowStr_4.toFixed(2) + "x"
        value: (ExtrasState.vzGlowStr_4 - 0) / (2 - 0)
        onMoved: v => ExtrasState.vzGlowStr_4 = 0 + v * (2 - 0)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 4
        icon: "light_mode"
        label: "Layer 4: glow intensity"
        valueLabel: ExtrasState.vzGlowInt_4.toFixed(2) + "x"
        value: (ExtrasState.vzGlowInt_4 - 0.1) / (1.5 - 0.1)
        onMoved: v => ExtrasState.vzGlowInt_4 = 0.1 + v * (1.5 - 0.1)
    }

    ToggleRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 4
        text: "Layer 4: shapes glow"
        subtext: "A soft halo in the colour of every shape, bars, dots and particles too"
        checked: ExtrasState.vzNeon_4
        onToggled: ExtrasState.vzNeon_4 = checked
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 4 && ExtrasState.vzNeon_4
        icon: "flare"
        label: "Layer 4: shape glow amount"
        valueLabel: ExtrasState.vzNeonAmt_4.toFixed(2) + "x"
        value: (ExtrasState.vzNeonAmt_4 - 0.2) / (2 - 0.2)
        onMoved: v => ExtrasState.vzNeonAmt_4 = 0.2 + v * (2 - 0.2)
    }

    Rectangle {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 4 && (ExtrasState.vzType_4 === 'particles')
        Layout.fillWidth: true
        implicitHeight: 46 + flow_vzPShape_4.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Layer 4: particle shape"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_vzPShape_4

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["circle", "Circle"], ["gradcircle", "Gradient circle"], ["square", "Square"], ["gradsquare", "Gradient square"], ["material", "Material You shapes"], ["all", "All of them, random"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.vzPShape_4 === modelData[0]

                    width: optText.implicitWidth + 30
                    height: 34
                    radius: current ? 17 : 10
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    Text {
                        id: optText

                        anchors.centerIn: parent
                        text: opt.modelData[1]
                        color: opt.current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        font.pixelSize: 13
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ExtrasState.vzPShape_4 = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 4 && (ExtrasState.vzType_4 === 'particles')
        Layout.fillWidth: true
        implicitHeight: 46 + flow_vzPOrigin_4.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Layer 4: particles come from"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_vzPOrigin_4

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["edge", "The placement edge"], ["center", "The screen centre"], ["ring", "A ring around the centre"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.vzPOrigin_4 === modelData[0]

                    width: optText.implicitWidth + 30
                    height: 34
                    radius: current ? 17 : 10
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    Text {
                        id: optText

                        anchors.centerIn: parent
                        text: opt.modelData[1]
                        color: opt.current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        font.pixelSize: 13
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ExtrasState.vzPOrigin_4 = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 4 && (ExtrasState.vzType_4 === 'particles')
        icon: "scatter_plot"
        label: "Layer 4: particle count"
        valueLabel: ExtrasState.vzPCount_4.toFixed(1)
        value: (ExtrasState.vzPCount_4 - 10) / (400 - 10)
        onMoved: v => ExtrasState.vzPCount_4 = 10 + v * (400 - 10)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 4 && (ExtrasState.vzType_4 === 'particles')
        icon: "photo_size_select_small"
        label: "Layer 4: particle size"
        valueLabel: Math.round(ExtrasState.vzPSize_4) + " px"
        value: (ExtrasState.vzPSize_4 - 2) / (40 - 2)
        onMoved: v => ExtrasState.vzPSize_4 = 2 + v * (40 - 2)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 4 && (ExtrasState.vzType_4 === 'particles')
        icon: "speed"
        label: "Layer 4: particle speed"
        valueLabel: ExtrasState.vzPSpeed_4.toFixed(2) + "x"
        value: (ExtrasState.vzPSpeed_4 - 0.2) / (4 - 0.2)
        onMoved: v => ExtrasState.vzPSpeed_4 = 0.2 + v * (4 - 0.2)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 4 && (ExtrasState.vzType_4 === 'particles')
        icon: "flare"
        label: "Layer 4: particle glow sensitivity"
        valueLabel: ExtrasState.vzPGlowSens_4.toFixed(2) + "x"
        value: (ExtrasState.vzPGlowSens_4 - 0) / (3 - 0)
        onMoved: v => ExtrasState.vzPGlowSens_4 = 0 + v * (3 - 0)
    }

    Rectangle {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 5
        Layout.fillWidth: true
        implicitHeight: 46 + flow_vzType_5.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Layer 5: type"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_vzType_5

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["bars", "Bars"], ["levels", "Levels (stacked blocks)"], ["dots", "Dots"], ["wave", "Wave"], ["glow", "Glow"], ["particles", "Particles"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.vzType_5 === modelData[0]

                    width: optText.implicitWidth + 30
                    height: 34
                    radius: current ? 17 : 10
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    Text {
                        id: optText

                        anchors.centerIn: parent
                        text: opt.modelData[1]
                        color: opt.current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        font.pixelSize: 13
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ExtrasState.vzType_5 = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 5
        Layout.fillWidth: true
        implicitHeight: 46 + flow_vzSide_5.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Layer 5: placement"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_vzSide_5

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["bottom", "Bottom"], ["top", "Top"], ["left", "Left"], ["right", "Right"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.vzSide_5 === modelData[0]

                    width: optText.implicitWidth + 30
                    height: 34
                    radius: current ? 17 : 10
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    Text {
                        id: optText

                        anchors.centerIn: parent
                        text: opt.modelData[1]
                        color: opt.current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        font.pixelSize: 13
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ExtrasState.vzSide_5 = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 5
        Layout.fillWidth: true
        implicitHeight: 46 + flow_vzColor_5.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Layer 5: colour"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_vzColor_5

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["primary", "Primary"], ["secondary", "Secondary"], ["tertiary", "Tertiary"], ["theme", "Theme mix"], ["rainbow", "Rainbow"], ["white", "White"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.vzColor_5 === modelData[0]

                    width: optText.implicitWidth + 30
                    height: 34
                    radius: current ? 17 : 10
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    Text {
                        id: optText

                        anchors.centerIn: parent
                        text: opt.modelData[1]
                        color: opt.current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        font.pixelSize: 13
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ExtrasState.vzColor_5 = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 5 && (ExtrasState.vzType_5 === 'bars' || ExtrasState.vzType_5 === 'levels' || ExtrasState.vzType_5 === 'dots' || ExtrasState.vzType_5 === 'wave' || ExtrasState.vzType_5 === 'glow')
        icon: "height"
        label: "Layer 5: size"
        valueLabel: Math.round(ExtrasState.vzSize_5 * 100) + "%"
        value: (ExtrasState.vzSize_5 - 0.05) / (0.8 - 0.05)
        onMoved: v => ExtrasState.vzSize_5 = 0.05 + v * (0.8 - 0.05)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 5 && (ExtrasState.vzType_5 === 'bars' || ExtrasState.vzType_5 === 'levels' || ExtrasState.vzType_5 === 'dots')
        icon: "bar_chart"
        label: "Layer 5: bar count"
        valueLabel: ExtrasState.vzBars_5.toFixed(1)
        value: (ExtrasState.vzBars_5 - 4) / (120 - 4)
        onMoved: v => ExtrasState.vzBars_5 = 4 + v * (120 - 4)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 5 && (ExtrasState.vzType_5 === 'levels' || ExtrasState.vzType_5 === 'dots')
        icon: "stacks"
        label: "Layer 5: blocks or dots in each stack"
        valueLabel: ExtrasState.vzSegs_5.toFixed(1)
        value: (ExtrasState.vzSegs_5 - 3) / (40 - 3)
        onMoved: v => ExtrasState.vzSegs_5 = 3 + v * (40 - 3)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 5
        icon: "layers"
        label: "Layer 5: stacking layer (1 to 3 behind your windows, 4 and 5 in front of them)"
        valueLabel: ExtrasState.vzZ_5.toFixed(1)
        value: (ExtrasState.vzZ_5 - 1) / (5 - 1)
        onMoved: v => ExtrasState.vzZ_5 = 1 + v * (5 - 1)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 5
        icon: "graphic_eq"
        label: "Layer 5: sensitivity"
        valueLabel: ExtrasState.vzSens_5.toFixed(2) + "x"
        value: (ExtrasState.vzSens_5 - 0.3) / (4 - 0.3)
        onMoved: v => ExtrasState.vzSens_5 = 0.3 + v * (4 - 0.3)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 5
        icon: "opacity"
        label: "Layer 5: opacity"
        valueLabel: Math.round(ExtrasState.vzOpacity_5 * 100) + "%"
        value: (ExtrasState.vzOpacity_5 - 0.1) / (1 - 0.1)
        onMoved: v => ExtrasState.vzOpacity_5 = 0.1 + v * (1 - 0.1)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 5
        icon: "blur_on"
        label: "Layer 5: glow strength"
        valueLabel: ExtrasState.vzGlowStr_5.toFixed(2) + "x"
        value: (ExtrasState.vzGlowStr_5 - 0) / (2 - 0)
        onMoved: v => ExtrasState.vzGlowStr_5 = 0 + v * (2 - 0)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 5
        icon: "light_mode"
        label: "Layer 5: glow intensity"
        valueLabel: ExtrasState.vzGlowInt_5.toFixed(2) + "x"
        value: (ExtrasState.vzGlowInt_5 - 0.1) / (1.5 - 0.1)
        onMoved: v => ExtrasState.vzGlowInt_5 = 0.1 + v * (1.5 - 0.1)
    }

    ToggleRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 5
        text: "Layer 5: shapes glow"
        subtext: "A soft halo in the colour of every shape, bars, dots and particles too"
        checked: ExtrasState.vzNeon_5
        onToggled: ExtrasState.vzNeon_5 = checked
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 5 && ExtrasState.vzNeon_5
        icon: "flare"
        label: "Layer 5: shape glow amount"
        valueLabel: ExtrasState.vzNeonAmt_5.toFixed(2) + "x"
        value: (ExtrasState.vzNeonAmt_5 - 0.2) / (2 - 0.2)
        onMoved: v => ExtrasState.vzNeonAmt_5 = 0.2 + v * (2 - 0.2)
    }

    Rectangle {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 5 && (ExtrasState.vzType_5 === 'particles')
        Layout.fillWidth: true
        implicitHeight: 46 + flow_vzPShape_5.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Layer 5: particle shape"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_vzPShape_5

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["circle", "Circle"], ["gradcircle", "Gradient circle"], ["square", "Square"], ["gradsquare", "Gradient square"], ["material", "Material You shapes"], ["all", "All of them, random"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.vzPShape_5 === modelData[0]

                    width: optText.implicitWidth + 30
                    height: 34
                    radius: current ? 17 : 10
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    Text {
                        id: optText

                        anchors.centerIn: parent
                        text: opt.modelData[1]
                        color: opt.current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        font.pixelSize: 13
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ExtrasState.vzPShape_5 = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 5 && (ExtrasState.vzType_5 === 'particles')
        Layout.fillWidth: true
        implicitHeight: 46 + flow_vzPOrigin_5.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Layer 5: particles come from"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_vzPOrigin_5

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["edge", "The placement edge"], ["center", "The screen centre"], ["ring", "A ring around the centre"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.vzPOrigin_5 === modelData[0]

                    width: optText.implicitWidth + 30
                    height: 34
                    radius: current ? 17 : 10
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    Text {
                        id: optText

                        anchors.centerIn: parent
                        text: opt.modelData[1]
                        color: opt.current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        font.pixelSize: 13
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ExtrasState.vzPOrigin_5 = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 5 && (ExtrasState.vzType_5 === 'particles')
        icon: "scatter_plot"
        label: "Layer 5: particle count"
        valueLabel: ExtrasState.vzPCount_5.toFixed(1)
        value: (ExtrasState.vzPCount_5 - 10) / (400 - 10)
        onMoved: v => ExtrasState.vzPCount_5 = 10 + v * (400 - 10)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 5 && (ExtrasState.vzType_5 === 'particles')
        icon: "photo_size_select_small"
        label: "Layer 5: particle size"
        valueLabel: Math.round(ExtrasState.vzPSize_5) + " px"
        value: (ExtrasState.vzPSize_5 - 2) / (40 - 2)
        onMoved: v => ExtrasState.vzPSize_5 = 2 + v * (40 - 2)
    }

    SliderRow {
        visible: ExtrasState.vz && ExtrasState.vzCount >= 5 && (ExtrasState.vzType_5 === 'particles')
        icon: "speed"
        label: "Layer 5: particle speed"
        valueLabel: ExtrasState.vzPSpeed_5.toFixed(2) + "x"
        value: (ExtrasState.vzPSpeed_5 - 0.2) / (4 - 0.2)
        onMoved: v => ExtrasState.vzPSpeed_5 = 0.2 + v * (4 - 0.2)
    }

    SliderRow {
        last: true
        visible: ExtrasState.vz && ExtrasState.vzCount >= 5 && (ExtrasState.vzType_5 === 'particles')
        icon: "flare"
        label: "Layer 5: particle glow sensitivity"
        valueLabel: ExtrasState.vzPGlowSens_5.toFixed(2) + "x"
        value: (ExtrasState.vzPGlowSens_5 - 0) / (3 - 0)
        onMoved: v => ExtrasState.vzPGlowSens_5 = 0 + v * (3 - 0)
    }

    ExtrasReset {
        what: "visualiser layers"
        onConfirmed: {
            ExtrasState.vz = false;
            ExtrasState.vzCount = 1;
            ExtrasState.vzBlend = "normal";
            ExtrasState.vzBlendAmt = 1;
            ExtrasState.vzSource = "output";
            ExtrasState.vzFps = 30;
            ExtrasState.vzScale = 0.5;
            ExtrasState.vzMicSens = 1.5;
            ExtrasState.vzNs = false;
            ExtrasState.vzNsAmt = 1.0;
            ExtrasState.vzNsGate = 0.08;
            ExtrasState.vzType_1 = "bars";
            ExtrasState.vzSide_1 = "bottom";
            ExtrasState.vzColor_1 = "primary";
            ExtrasState.vzSize_1 = 0.22;
            ExtrasState.vzBars_1 = 48;
            ExtrasState.vzSegs_1 = 12;
            ExtrasState.vzZ_1 = 1;
            ExtrasState.vzSens_1 = 1.2;
            ExtrasState.vzOpacity_1 = 0.85;
            ExtrasState.vzGlowStr_1 = 0.6;
            ExtrasState.vzGlowInt_1 = 0.7;
            ExtrasState.vzNeon_1 = false;
            ExtrasState.vzNeonAmt_1 = 1;
            ExtrasState.vzPShape_1 = "circle";
            ExtrasState.vzPOrigin_1 = "edge";
            ExtrasState.vzPCount_1 = 60;
            ExtrasState.vzPSize_1 = 9;
            ExtrasState.vzPSpeed_1 = 1;
            ExtrasState.vzPGlowSens_1 = 1;
            ExtrasState.vzType_2 = "wave";
            ExtrasState.vzSide_2 = "bottom";
            ExtrasState.vzColor_2 = "secondary";
            ExtrasState.vzSize_2 = 0.22;
            ExtrasState.vzBars_2 = 48;
            ExtrasState.vzSegs_2 = 12;
            ExtrasState.vzZ_2 = 2;
            ExtrasState.vzSens_2 = 1.2;
            ExtrasState.vzOpacity_2 = 0.85;
            ExtrasState.vzGlowStr_2 = 0.6;
            ExtrasState.vzGlowInt_2 = 0.7;
            ExtrasState.vzNeon_2 = false;
            ExtrasState.vzNeonAmt_2 = 1;
            ExtrasState.vzPShape_2 = "circle";
            ExtrasState.vzPOrigin_2 = "edge";
            ExtrasState.vzPCount_2 = 60;
            ExtrasState.vzPSize_2 = 9;
            ExtrasState.vzPSpeed_2 = 1;
            ExtrasState.vzPGlowSens_2 = 1;
            ExtrasState.vzType_3 = "glow";
            ExtrasState.vzSide_3 = "bottom";
            ExtrasState.vzColor_3 = "tertiary";
            ExtrasState.vzSize_3 = 0.22;
            ExtrasState.vzBars_3 = 48;
            ExtrasState.vzSegs_3 = 12;
            ExtrasState.vzZ_3 = 3;
            ExtrasState.vzSens_3 = 1.2;
            ExtrasState.vzOpacity_3 = 0.85;
            ExtrasState.vzGlowStr_3 = 0.6;
            ExtrasState.vzGlowInt_3 = 0.7;
            ExtrasState.vzNeon_3 = false;
            ExtrasState.vzNeonAmt_3 = 1;
            ExtrasState.vzPShape_3 = "circle";
            ExtrasState.vzPOrigin_3 = "edge";
            ExtrasState.vzPCount_3 = 60;
            ExtrasState.vzPSize_3 = 9;
            ExtrasState.vzPSpeed_3 = 1;
            ExtrasState.vzPGlowSens_3 = 1;
            ExtrasState.vzType_4 = "particles";
            ExtrasState.vzSide_4 = "bottom";
            ExtrasState.vzColor_4 = "theme";
            ExtrasState.vzSize_4 = 0.22;
            ExtrasState.vzBars_4 = 48;
            ExtrasState.vzSegs_4 = 12;
            ExtrasState.vzZ_4 = 4;
            ExtrasState.vzSens_4 = 1.2;
            ExtrasState.vzOpacity_4 = 0.85;
            ExtrasState.vzGlowStr_4 = 0.6;
            ExtrasState.vzGlowInt_4 = 0.7;
            ExtrasState.vzNeon_4 = false;
            ExtrasState.vzNeonAmt_4 = 1;
            ExtrasState.vzPShape_4 = "material";
            ExtrasState.vzPOrigin_4 = "edge";
            ExtrasState.vzPCount_4 = 60;
            ExtrasState.vzPSize_4 = 9;
            ExtrasState.vzPSpeed_4 = 1;
            ExtrasState.vzPGlowSens_4 = 1;
            ExtrasState.vzType_5 = "particles";
            ExtrasState.vzSide_5 = "bottom";
            ExtrasState.vzColor_5 = "rainbow";
            ExtrasState.vzSize_5 = 0.22;
            ExtrasState.vzBars_5 = 48;
            ExtrasState.vzSegs_5 = 12;
            ExtrasState.vzZ_5 = 5;
            ExtrasState.vzSens_5 = 1.2;
            ExtrasState.vzOpacity_5 = 0.85;
            ExtrasState.vzGlowStr_5 = 0.6;
            ExtrasState.vzGlowInt_5 = 0.7;
            ExtrasState.vzNeon_5 = false;
            ExtrasState.vzNeonAmt_5 = 1;
            ExtrasState.vzPShape_5 = "all";
            ExtrasState.vzPOrigin_5 = "center";
            ExtrasState.vzPCount_5 = 60;
            ExtrasState.vzPSize_5 = 9;
            ExtrasState.vzPSpeed_5 = 1;
            ExtrasState.vzPGlowSens_5 = 1;
        }
    }
    }
}
