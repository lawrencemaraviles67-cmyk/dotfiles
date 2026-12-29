import QtQuick
import Quickshell
import Quickshell.Io
import QtQuick.Layouts
import Caelestia.Config
import qs.services
import qs.modules.nexus.common

PageBase {
    id: page

    title: "Other visualisers"
    isSubPage: true

    ColumnLayout {
        id: root

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: page.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

    SectionHeader {
        text: "Centre visualiser"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.cv
        text: "Centre visualiser"
        subtext: "A visualiser in the middle of the screen. It is its own window, so it can sit behind or in front of your windows"
        checked: ExtrasState.cv
        onToggled: ExtrasState.cv = checked
    }

    Rectangle {
        visible: ExtrasState.cv
        Layout.fillWidth: true
        implicitHeight: 46 + flow_cvStyle.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Style"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_cvStyle

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["ncs", "NCS: mirrored capsules, bass in the middle"], ["bars", "Bars"], ["mirror", "Mirrored bars"], ["wave", "Wave"], ["ring", "Ring"], ["dots", "Dots: columns of circles"], ["orbs", "Orbs: round balls that swell"], ["dotRing", "Dot ring"], ["fireBars", "Fire bars"], ["fireWave", "Fire wave"], ["fireRing", "Fire ring"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.cvStyle === modelData[0]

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
                        onClicked: ExtrasState.cvStyle = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.cv && !ExtrasState.cvStyle.startsWith('fire')
        Layout.fillWidth: true
        implicitHeight: 46 + flow_cvColor.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Colour"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_cvColor

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["theme", "Theme gradient"], ["primary", "Primary"], ["secondary", "Secondary"], ["tertiary", "Tertiary"], ["rainbow", "Rainbow"], ["white", "White"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.cvColor === modelData[0]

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
                        onClicked: ExtrasState.cvColor = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.cv && ExtrasState.cvStyle.startsWith('fire')
        Layout.fillWidth: true
        implicitHeight: 46 + flow_cvFire.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Flame colour"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_cvFire

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["fire", "Fire"], ["blue", "Blue"], ["green", "Green"], ["purple", "Purple"], ["white", "White"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.cvFire === modelData[0]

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
                        onClicked: ExtrasState.cvFire = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.cv
        icon: "layers"
        label: "Layer (1 to 3 under your windows, 4 above them, 5 above everything)"
        valueLabel: ExtrasState.cvLayer.toFixed(1)
        value: (ExtrasState.cvLayer - 1) / (5 - 1)
        onMoved: v => ExtrasState.cvLayer = 1 + v * (5 - 1)
    }

    SliderRow {
        visible: ExtrasState.cv
        icon: "swap_horiz"
        label: "Horizontal position"
        valueLabel: Math.round(ExtrasState.cvX * 100) + "%"
        value: (ExtrasState.cvX - 0) / (1 - 0)
        onMoved: v => ExtrasState.cvX = 0 + v * (1 - 0)
    }

    SliderRow {
        visible: ExtrasState.cv
        icon: "swap_vert"
        label: "Vertical position"
        valueLabel: Math.round(ExtrasState.cvY * 100) + "%"
        value: (ExtrasState.cvY - 0) / (1 - 0)
        onMoved: v => ExtrasState.cvY = 0 + v * (1 - 0)
    }

    SliderRow {
        visible: ExtrasState.cv
        icon: "width"
        label: "Width (the size of a ring)"
        valueLabel: Math.round(ExtrasState.cvW) + " px"
        value: (ExtrasState.cvW - 120) / (2400 - 120)
        onMoved: v => ExtrasState.cvW = 120 + v * (2400 - 120)
    }

    SliderRow {
        visible: ExtrasState.cv && !['ring', 'fireRing', 'dotRing'].includes(ExtrasState.cvStyle)
        icon: "height"
        label: "Height"
        valueLabel: Math.round(ExtrasState.cvH) + " px"
        value: (ExtrasState.cvH - 60) / (1200 - 60)
        onMoved: v => ExtrasState.cvH = 60 + v * (1200 - 60)
    }

    SliderRow {
        visible: ExtrasState.cv && !['wave', 'fireWave'].includes(ExtrasState.cvStyle)
        icon: "equalizer"
        label: "Bars"
        valueLabel: ExtrasState.cvBars.toFixed(1)
        value: (ExtrasState.cvBars - 8) / (128 - 8)
        onMoved: v => ExtrasState.cvBars = 8 + v * (128 - 8)
    }

    SliderRow {
        visible: ExtrasState.cv && !['wave', 'fireWave'].includes(ExtrasState.cvStyle)
        icon: "line_weight"
        label: "Bar thickness"
        valueLabel: Math.round(ExtrasState.cvThick) + " px"
        value: (ExtrasState.cvThick - 2) / (40 - 2)
        onMoved: v => ExtrasState.cvThick = 2 + v * (40 - 2)
    }

    ToggleRow {
        visible: ExtrasState.cv && !['wave', 'fireWave', 'fireBars', 'fireRing'].includes(ExtrasState.cvStyle)
        text: "3D shading"
        subtext: "Rounds the shapes: tubes and marbles lit from one side instead of flat colour"
        checked: ExtrasState.cvShade
        onToggled: ExtrasState.cvShade = checked
    }

    ToggleRow {
        visible: ExtrasState.cv
        text: "Glow mode"
        subtext: "Adds a soft glow to every shape, including the flat ones like fire and wave"
        checked: ExtrasState.cvNeon
        onToggled: ExtrasState.cvNeon = checked
    }

    SliderRow {
        visible: ExtrasState.cv && ExtrasState.cvNeon
        icon: "flare"
        label: "Glow mode strength"
        valueLabel: ExtrasState.cvNeonAmt.toFixed(2) + "x"
        value: (ExtrasState.cvNeonAmt - 0.2) / (2 - 0.2)
        onMoved: v => ExtrasState.cvNeonAmt = 0.2 + v * (2 - 0.2)
    }

    SliderRow {
        visible: ExtrasState.cv
        icon: "graphic_eq"
        label: "Sensitivity"
        valueLabel: ExtrasState.cvSens.toFixed(2) + "x"
        value: (ExtrasState.cvSens - 0.3) / (3 - 0.3)
        onMoved: v => ExtrasState.cvSens = 0.3 + v * (3 - 0.3)
    }

    SliderRow {
        visible: ExtrasState.cv
        icon: "waves"
        label: "Smoothness"
        valueLabel: Math.round(ExtrasState.cvSmooth * 100) + "%"
        value: (ExtrasState.cvSmooth - 0) / (0.95 - 0)
        onMoved: v => ExtrasState.cvSmooth = 0 + v * (0.95 - 0)
    }

    SliderRow {
        visible: ExtrasState.cv && !ExtrasState.cvStyle.startsWith('fire')
        icon: "blur_on"
        label: "Glow"
        valueLabel: ExtrasState.cvGlow.toFixed(2) + "x"
        value: (ExtrasState.cvGlow - 0) / (2 - 0)
        onMoved: v => ExtrasState.cvGlow = 0 + v * (2 - 0)
    }

    SliderRow {
        visible: ExtrasState.cv && ['ring', 'fireRing', 'dotRing'].includes(ExtrasState.cvStyle)
        icon: "360"
        label: "Ring turning speed"
        valueLabel: ExtrasState.cvSpin.toFixed(2) + "x"
        value: (ExtrasState.cvSpin - 0) / (5 - 0)
        onMoved: v => ExtrasState.cvSpin = 0 + v * (5 - 0)
    }

    SliderRow {
        visible: ExtrasState.cv && ExtrasState.cvStyle.startsWith('fire')
        icon: "local_fire_department"
        label: "Flame flicker"
        valueLabel: ExtrasState.cvFlicker.toFixed(2) + "x"
        value: (ExtrasState.cvFlicker - 0) / (2 - 0)
        onMoved: v => ExtrasState.cvFlicker = 0 + v * (2 - 0)
    }

    ToggleRow {
        visible: ExtrasState.cv && ExtrasState.cvStyle.startsWith('fire')
        text: "Sparks flying off the flames"
        checked: ExtrasState.cvEmbers
        onToggled: ExtrasState.cvEmbers = checked
    }

    SliderRow {
        visible: ExtrasState.cv
        icon: "opacity"
        label: "Opacity"
        valueLabel: Math.round(ExtrasState.cvOpacity * 100) + "%"
        value: (ExtrasState.cvOpacity - 0.1) / (1 - 0.1)
        onMoved: v => ExtrasState.cvOpacity = 0.1 + v * (1 - 0.1)
    }

    SliderRow {
        last: true
        visible: ExtrasState.cv
        icon: "speed"
        label: "Frames per second"
        valueLabel: ExtrasState.cvFps.toFixed(1)
        value: (ExtrasState.cvFps - 10) / (60 - 10)
        onMoved: v => ExtrasState.cvFps = 10 + v * (60 - 10)
    }

    ExtrasReset {
        what: "centre visualiser"
        onConfirmed: {
            ExtrasState.cv = false;
            ExtrasState.cvStyle = "ncs";
            ExtrasState.cvColor = "theme";
            ExtrasState.cvFire = "fire";
            ExtrasState.cvLayer = 2;
            ExtrasState.cvX = 0.5;
            ExtrasState.cvY = 0.5;
            ExtrasState.cvW = 640;
            ExtrasState.cvH = 240;
            ExtrasState.cvBars = 48;
            ExtrasState.cvThick = 8;
            ExtrasState.cvShade = false;
            ExtrasState.cvNeon = false;
            ExtrasState.cvNeonAmt = 1;
            ExtrasState.cvSens = 1;
            ExtrasState.cvSmooth = 0.5;
            ExtrasState.cvGlow = 0.8;
            ExtrasState.cvSpin = 0.5;
            ExtrasState.cvFlicker = 1;
            ExtrasState.cvEmbers = true;
            ExtrasState.cvOpacity = 1;
            ExtrasState.cvFps = 30;
        }
    }

    SectionHeader {
        text: "Background visualiser"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.viz
        text: "Background visualiser"
        subtext: "Audio visualiser on your wallpaper, separate from the aurora"
        checked: ExtrasState.viz
        onToggled: ExtrasState.viz = checked
    }

    ToggleRow {
        visible: true
        text: "Auto hide from windows"
        subtext: "Every background visualiser (bars, outline, wallpaper dim and vignette) hides while a window is open on your workspace"
        checked: ExtrasState.vizAutoHide
        onToggled: ExtrasState.vizAutoHide = checked
    }

    ToggleRow {
        visible: false
        text: "Ultra performance mode"
        subtext: "Strips Hyprland to the bone (no gaps, borders, rounding, blur, shadows, animations or logo), hides the Hyprland logo, widgets and dock and stops the desktop extras from drawing. The video wallpaper (mpv parallax) stops and comes back when you turn it off. A still wallpaper stays unless you turn on the option for it. Turning it off reloads your Hyprland config"
        checked: ExtrasState.ultraPerf
        onToggled: ExtrasState.ultraPerf = checked
    }

    ToggleRow {
        visible: false
        text: "Ultra performance also hides my wallpaper"
        subtext: "Off: your still wallpaper stays. On: it is hidden too, so the screen goes plain black. The video wallpaper (mpv parallax) always stops in this mode and starts again when you turn it off"
        checked: ExtrasState.ultraHideWall
        onToggled: ExtrasState.ultraHideWall = checked
    }

    Rectangle {
        visible: ExtrasState.viz
        Layout.fillWidth: true
        implicitHeight: 46 + flow_vizType.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Type"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_vizType

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["bars", "Bars"], ["levels", "Levels (stacked blocks)"], ["dots", "Dots"], ["wave", "Wave"], ["glow", "Glow"], ["caelestia", "Caelestia's own"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.vizType === modelData[0]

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
                        onClicked: ExtrasState.vizType = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.viz
        Layout.fillWidth: true
        implicitHeight: 46 + flow_vizSide.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Placement"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_vizSide

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["bottom", "Bottom"], ["top", "Top"], ["left", "Left"], ["right", "Right"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.vizSide === modelData[0]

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
                        onClicked: ExtrasState.vizSide = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.viz
        icon: "height"
        label: "Size"
        valueLabel: Math.round(ExtrasState.vizSize * 100) + "%"
        value: (ExtrasState.vizSize - 0.05) / (0.6 - 0.05)
        onMoved: v => ExtrasState.vizSize = 0.05 + v * (0.6 - 0.05)
    }

    SliderRow {
        visible: ExtrasState.viz
        icon: "opacity"
        label: "Opacity"
        valueLabel: Math.round(ExtrasState.vizOpacity * 100) + "%"
        value: (ExtrasState.vizOpacity - 0.1) / (1 - 0.1)
        onMoved: v => ExtrasState.vizOpacity = 0.1 + v * (1 - 0.1)
    }

    SliderRow {
        visible: ExtrasState.viz
        icon: "graphic_eq"
        label: "Sensitivity"
        valueLabel: Math.round(ExtrasState.vizSensitivity * 100) + "%"
        value: (ExtrasState.vizSensitivity - 0.3) / (3 - 0.3)
        onMoved: v => ExtrasState.vizSensitivity = 0.3 + v * (3 - 0.3)
    }

    SliderRow {
        visible: ExtrasState.viz && ["bars", "levels", "dots"].includes(ExtrasState.vizType)
        icon: "bar_chart"
        label: "Bar count"
        valueLabel: ExtrasState.vizBars.toFixed(1)
        value: (ExtrasState.vizBars - 12) / (120 - 12)
        onMoved: v => ExtrasState.vizBars = 12 + v * (120 - 12)
    }

    SliderRow {
        visible: ExtrasState.viz && ["levels", "dots"].includes(ExtrasState.vizType)
        icon: "stacks"
        label: "Blocks or dots in each stack"
        valueLabel: ExtrasState.vizSegs.toFixed(1)
        value: (ExtrasState.vizSegs - 3) / (40 - 3)
        onMoved: v => ExtrasState.vizSegs = 3 + v * (40 - 3)
    }

    ToggleRow {
        visible: ExtrasState.viz && ExtrasState.vizType !== "caelestia"
        text: "Shapes glow"
        subtext: "A soft halo in the colour of every bar, block and dot"
        checked: ExtrasState.vizNeon
        onToggled: ExtrasState.vizNeon = checked
    }

    SliderRow {
        visible: ExtrasState.viz && ExtrasState.vizNeon && ExtrasState.vizType !== "caelestia"
        icon: "flare"
        label: "Shape glow amount"
        valueLabel: ExtrasState.vizNeonAmt.toFixed(2) + "x"
        value: (ExtrasState.vizNeonAmt - 0.2) / (2 - 0.2)
        onMoved: v => ExtrasState.vizNeonAmt = 0.2 + v * (2 - 0.2)
    }

    ToggleRow {
        visible: ExtrasState.viz
        text: "In front of windows"
        subtext: "Draws the background visualiser over your windows (above fullscreen too)"
        checked: ExtrasState.vizFront
        onToggled: ExtrasState.vizFront = checked
    }

    Rectangle {
        visible: ExtrasState.viz && !ExtrasState.vizFront
        Layout.fillWidth: true
        implicitHeight: 46 + flow_vizBlend.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Blend mode"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_vizBlend

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["normal", "Normal (no blending)"], ["add", "Add (light up)"], ["screen", "Screen"], ["overlay", "Overlay"], ["softlight", "Soft light"], ["multiply", "Multiply"], ["difference", "Difference"], ["dodge", "Colour dodge"], ["lighten", "Lighten"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.vizBlend === modelData[0]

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
                        onClicked: ExtrasState.vizBlend = opt.modelData[0]
                    }
                }
            }
        }
    }

    ExtrasReset {
        what: "background visualiser"
        onConfirmed: {
            ExtrasState.viz = false;
            ExtrasState.vizAutoHide = false;
            ExtrasState.ultraPerf = false;
            ExtrasState.ultraHideWall = false;
            ExtrasState.vizType = "bars";
            ExtrasState.vizSide = "bottom";
            ExtrasState.vizSize = 0.18;
            ExtrasState.vizOpacity = 0.8;
            ExtrasState.vizSensitivity = 1.2;
            ExtrasState.vizBars = 48;
            ExtrasState.vizSegs = 12;
            ExtrasState.vizNeon = false;
            ExtrasState.vizNeonAmt = 1;
            ExtrasState.vizFront = false;
            ExtrasState.vizBlend = "normal";
        }
    }

    SectionHeader {
        text: "Bar visualiser"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.barVizNeon
        text: "Shapes glow"
        subtext: "A soft halo around the bars of the visualiser in the bar"
        checked: ExtrasState.barVizNeon
        onToggled: ExtrasState.barVizNeon = checked
    }

    SliderRow {
        visible: ExtrasState.barVizNeon
        icon: "flare"
        label: "Glow amount"
        valueLabel: ExtrasState.barVizNeonAmt.toFixed(2) + "x"
        value: (ExtrasState.barVizNeonAmt - 0.2) / (2 - 0.2)
        onMoved: v => ExtrasState.barVizNeonAmt = 0.2 + v * (2 - 0.2)
    }

    ToggleRow {
        text: "Levels"
        subtext: "Each bar is cut into separate blocks that light up one by one, like an LED meter"
        checked: ExtrasState.barVizLevels
        onToggled: ExtrasState.barVizLevels = checked
    }

    SliderRow {
        last: true
        visible: ExtrasState.barVizLevels
        icon: "stacks"
        label: "Blocks in each bar"
        valueLabel: ExtrasState.barVizSegs.toFixed(1)
        value: (ExtrasState.barVizSegs - 3) / (24 - 3)
        onMoved: v => ExtrasState.barVizSegs = 3 + v * (24 - 3)
    }

    ExtrasReset {
        what: "bar visualiser"
        onConfirmed: {
            ExtrasState.barVizNeon = false;
            ExtrasState.barVizNeonAmt = 1;
            ExtrasState.barVizLevels = false;
            ExtrasState.barVizSegs = 8;
        }
    }

    SectionHeader {
        text: "Aurora placement"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.auroraNoStars
        visible: true
        text: "Hide the stars in the aurora"
        subtext: "Turns off the twinkling stars the aurora draws behind its curtains"
        checked: ExtrasState.auroraNoStars
        onToggled: ExtrasState.auroraNoStars = checked
    }

    PlacementRow {
        title: "Aurora borealis placement"
        options: [["bottom", "Bottom"], ["top", "Top"], ["left", "Left"], ["right", "Right"]]
        value: ExtrasState.auroraSide || (AuroraState.fromTop ? "top" : "bottom")
        onPicked: v => {
            AuroraState.fromTop = v === "top";
            ExtrasState.auroraSide = v === "left" || v === "right" ? v : "";
        }
    }

    ToggleRow {
        visible: true
        text: "Aurora in front of windows"
        subtext: "Draws the aurora over your windows (above fullscreen too)"
        checked: ExtrasState.auroraFront
        onToggled: ExtrasState.auroraFront = checked
    }

    Rectangle {
        visible: !ExtrasState.auroraFront && ExtrasState.auroraSide === ''
        Layout.fillWidth: true
        implicitHeight: 46 + flow_auroraBlend.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Aurora blend mode"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_auroraBlend

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["normal", "Normal (no blending)"], ["add", "Add (light up)"], ["screen", "Screen"], ["overlay", "Overlay"], ["softlight", "Soft light"], ["multiply", "Multiply"], ["difference", "Difference"], ["dodge", "Colour dodge"], ["lighten", "Lighten"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.auroraBlend === modelData[0]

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
                        onClicked: ExtrasState.auroraBlend = opt.modelData[0]
                    }
                }
            }
        }
    }

    ExtrasReset {
        what: "aurora placement"
        onConfirmed: {
            ExtrasState.auroraNoStars = false;
            ExtrasState.auroraSide = "";
            ExtrasState.auroraFront = false;
            ExtrasState.auroraBlend = "normal";
            ExtrasState.barSide = "left";
            ExtrasState.dashPos = "top";
            ExtrasState.utilPos = "bottom-right";
        }
    }

    SectionHeader {
        text: "Volume and brightness bars"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.volViz
        text: "Volume bar"
        subtext: "A bar on your wallpaper. Drag, click or scroll it to change the volume, click the icon to mute"
        checked: ExtrasState.volViz
        onToggled: ExtrasState.volViz = checked
    }

    Rectangle {
        visible: ExtrasState.volViz
        Layout.fillWidth: true
        implicitHeight: 46 + flow_volSide.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Volume bar side"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_volSide

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["left", "Left"], ["right", "Right"], ["top", "Top"], ["bottom", "Bottom"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.volSide === modelData[0]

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
                        onClicked: ExtrasState.volSide = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.volViz
        icon: "swap_vert"
        label: "Volume bar position"
        valueLabel: Math.round(ExtrasState.volPos * 100) + "%"
        value: (ExtrasState.volPos - 0) / (1 - 0)
        onMoved: v => ExtrasState.volPos = 0 + v * (1 - 0)
    }

    ToggleRow {
        text: "Brightness bar"
        subtext: "A bar on your wallpaper. Drag, click or scroll it to change the brightness"
        checked: ExtrasState.brightViz
        onToggled: ExtrasState.brightViz = checked
    }

    Rectangle {
        visible: ExtrasState.brightViz
        Layout.fillWidth: true
        implicitHeight: 46 + flow_brightSide.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Brightness bar side"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_brightSide

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["left", "Left"], ["right", "Right"], ["top", "Top"], ["bottom", "Bottom"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.brightSide === modelData[0]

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
                        onClicked: ExtrasState.brightSide = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.brightViz
        icon: "swap_vert"
        label: "Brightness bar position"
        valueLabel: Math.round(ExtrasState.brightPos * 100) + "%"
        value: (ExtrasState.brightPos - 0) / (1 - 0)
        onMoved: v => ExtrasState.brightPos = 0 + v * (1 - 0)
    }

    SliderRow {
        visible: ExtrasState.volViz || ExtrasState.brightViz
        icon: "straighten"
        label: "Bar length"
        valueLabel: Math.round(ExtrasState.lvlLength * 100) + "%"
        value: (ExtrasState.lvlLength - 0.15) / (0.8 - 0.15)
        onMoved: v => ExtrasState.lvlLength = 0.15 + v * (0.8 - 0.15)
    }

    SliderRow {
        visible: ExtrasState.volViz || ExtrasState.brightViz
        icon: "bar_chart"
        label: "Segments"
        valueLabel: ExtrasState.lvlBars.toFixed(1)
        value: (ExtrasState.lvlBars - 6) / (32 - 6)
        onMoved: v => ExtrasState.lvlBars = 6 + v * (32 - 6)
    }

    SliderRow {
        visible: ExtrasState.volViz || ExtrasState.brightViz
        icon: "padding"
        label: "Distance from the screen edge"
        valueLabel: Math.round(ExtrasState.lvlInset) + " px"
        value: (ExtrasState.lvlInset - 0) / (200 - 0)
        onMoved: v => ExtrasState.lvlInset = 0 + v * (200 - 0)
    }

    SliderRow {
        visible: ExtrasState.volViz || ExtrasState.brightViz
        icon: "format_size"
        label: "Icon size"
        valueLabel: Math.round(ExtrasState.lvlIcon) + " px"
        value: (ExtrasState.lvlIcon - 12) / (48 - 12)
        onMoved: v => ExtrasState.lvlIcon = 12 + v * (48 - 12)
    }

    SliderRow {
        last: true
        visible: ExtrasState.volViz || ExtrasState.brightViz
        icon: "zoom_out_map"
        label: "Icon grows when selected"
        valueLabel: ExtrasState.lvlExpand.toFixed(2) + "x"
        value: (ExtrasState.lvlExpand - 1) / (2.5 - 1)
        onMoved: v => ExtrasState.lvlExpand = 1 + v * (2.5 - 1)
    }

    ExtrasReset {
        what: "volume and brightness bars"
        onConfirmed: {
            ExtrasState.volViz = false;
            ExtrasState.volSide = "right";
            ExtrasState.volPos = 0.5;
            ExtrasState.brightViz = false;
            ExtrasState.brightSide = "right";
            ExtrasState.brightPos = 0.25;
            ExtrasState.lvlLength = 0.3;
            ExtrasState.lvlBars = 16;
            ExtrasState.lvlInset = 70;
            ExtrasState.lvlIcon = 22;
            ExtrasState.lvlExpand = 1.5;
        }
    }

    SectionHeader {
        text: "Outline visualiser"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.outline
        text: "Outline visualiser"
        subtext: "An audio visualiser that follows the edge of the whole screen"
        checked: ExtrasState.outline
        onToggled: ExtrasState.outline = checked
    }

    Rectangle {
        visible: ExtrasState.outline
        Layout.fillWidth: true
        implicitHeight: 46 + flow_outlineStyle.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Style"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_outlineStyle

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["lightning", "Lightning"], ["wave", "Wave"], ["glow", "Glow"], ["bars", "Bars"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.outlineStyle === modelData[0]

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
                        onClicked: ExtrasState.outlineStyle = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.outline
        icon: "line_weight"
        label: "Thickness"
        valueLabel: Math.round(ExtrasState.outlineThickness) + " px"
        value: (ExtrasState.outlineThickness - 1) / (10 - 1)
        onMoved: v => ExtrasState.outlineThickness = 1 + v * (10 - 1)
    }

    SliderRow {
        visible: ExtrasState.outline
        icon: "graphic_eq"
        label: "Sensitivity"
        valueLabel: Math.round(ExtrasState.outlineSensitivity * 100) + "%"
        value: (ExtrasState.outlineSensitivity - 0.3) / (3 - 0.3)
        onMoved: v => ExtrasState.outlineSensitivity = 0.3 + v * (3 - 0.3)
    }

    SliderRow {
        visible: ExtrasState.outline
        icon: "opacity"
        label: "Opacity"
        valueLabel: Math.round(ExtrasState.outlineOpacity * 100) + "%"
        value: (ExtrasState.outlineOpacity - 0.1) / (1 - 0.1)
        onMoved: v => ExtrasState.outlineOpacity = 0.1 + v * (1 - 0.1)
    }

    ToggleRow {
        visible: ExtrasState.outline
        text: "In front of windows"
        subtext: "Draws the outline over your windows instead of on the desktop behind them"
        checked: ExtrasState.outlineFront
        onToggled: ExtrasState.outlineFront = checked
    }

    Rectangle {
        visible: ExtrasState.outline && !ExtrasState.outlineFront
        Layout.fillWidth: true
        implicitHeight: 46 + flow_outlineBlend.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Blend mode"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_outlineBlend

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["normal", "Normal (no blending)"], ["add", "Add (light up)"], ["screen", "Screen"], ["overlay", "Overlay"], ["softlight", "Soft light"], ["multiply", "Multiply"], ["difference", "Difference"], ["dodge", "Colour dodge"], ["lighten", "Lighten"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.outlineBlend === modelData[0]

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
                        onClicked: ExtrasState.outlineBlend = opt.modelData[0]
                    }
                }
            }
        }
    }

    ExtrasReset {
        what: "outline visualiser"
        onConfirmed: {
            ExtrasState.outline = false;
            ExtrasState.outlineStyle = "lightning";
            ExtrasState.outlineThickness = 3;
            ExtrasState.outlineSensitivity = 1.3;
            ExtrasState.outlineOpacity = 0.9;
            ExtrasState.outlineFront = false;
            ExtrasState.outlineBlend = "normal";
        }
    }

    SectionHeader {
        text: "Audio cursor"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.cursorFx
        visible: true
        text: "Audio reactive cursor"
        subtext: "A glow, ring or burst around your mouse pointer that moves with the music"
        checked: ExtrasState.cursorFx
        onToggled: ExtrasState.cursorFx = checked
    }

    Rectangle {
        visible: ExtrasState.cursorFx
        Layout.fillWidth: true
        implicitHeight: 46 + flow_cursorFxStyle.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Style"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_cursorFxStyle

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["ring", "Ring"], ["glow", "Glow"], ["burst", "Burst"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.cursorFxStyle === modelData[0]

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
                        onClicked: ExtrasState.cursorFxStyle = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.cursorFx
        Layout.fillWidth: true
        implicitHeight: 46 + flow_cursorFxColor.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Colour"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_cursorFxColor

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["primary", "Primary"], ["secondary", "Secondary"], ["tertiary", "Tertiary"], ["rainbow", "Rainbow"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.cursorFxColor === modelData[0]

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
                        onClicked: ExtrasState.cursorFxColor = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.cursorFx
        icon: "radio_button_unchecked"
        label: "Size"
        valueLabel: Math.round(ExtrasState.cursorFxSize) + " px"
        value: (ExtrasState.cursorFxSize - 16) / (120 - 16)
        onMoved: v => ExtrasState.cursorFxSize = 16 + v * (120 - 16)
    }

    SliderRow {
        last: true
        visible: ExtrasState.cursorFx
        icon: "graphic_eq"
        label: "Sensitivity"
        valueLabel: ExtrasState.cursorFxSens.toFixed(2) + "x"
        value: (ExtrasState.cursorFxSens - 0.3) / (3 - 0.3)
        onMoved: v => ExtrasState.cursorFxSens = 0.3 + v * (3 - 0.3)
    }

    ExtrasReset {
        what: "audio cursor"
        onConfirmed: {
            ExtrasState.cursorFx = false;
            ExtrasState.cursorFxStyle = "ring";
            ExtrasState.cursorFxColor = "primary";
            ExtrasState.cursorFxSize = 44;
            ExtrasState.cursorFxSens = 1.2;
        }
    }
    }
}
