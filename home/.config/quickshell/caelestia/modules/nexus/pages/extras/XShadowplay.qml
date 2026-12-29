import QtQuick
import Quickshell
import Quickshell.Io
import QtQuick.Layouts
import Caelestia.Config
import qs.services
import qs.modules.nexus.common

PageBase {
    id: page

    title: "Shadowplay"
    isSubPage: true

    ColumnLayout {
        id: root

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: page.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

    SectionHeader {
        text: "Shadowplay"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.shadowplay
        visible: true
        text: "Material You shadowplay"
        subtext: "A spinning wavy circle on your screen that opens into a recorder, screenshots, instant replay, a media player with lyrics, a stopwatch, a timer and an alarm clock"
        checked: ExtrasState.shadowplay
        onToggled: ExtrasState.shadowplay = checked
    }

    Rectangle {
        visible: ExtrasState.shadowplay
        Layout.fillWidth: true
        implicitHeight: 46 + flow_spPos.implicitHeight + 16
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
            id: flow_spPos

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["bottom-right", "Bottom right"], ["bottom", "Bottom"], ["bottom-left", "Bottom left"], ["left", "Left"], ["right", "Right"], ["top-left", "Top left"], ["top", "Top"], ["top-right", "Top right"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.spPos === modelData[0]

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
                        onClicked: ExtrasState.spPos = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.shadowplay
        Layout.fillWidth: true
        implicitHeight: 46 + flow_spOpen.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Opens when you"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_spOpen

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["click", "Click the circle"], ["hover", "Hover the circle"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.spOpen === modelData[0]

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
                        onClicked: ExtrasState.spOpen = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.shadowplay
        Layout.fillWidth: true
        implicitHeight: 46 + flow_spSource.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Record"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_spSource

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["screen", "The screen"], ["focused", "The focused window"], ["portal", "Ask me each time"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.spSource === modelData[0]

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
                        onClicked: ExtrasState.spSource = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.shadowplay
        Layout.fillWidth: true
        implicitHeight: 46 + flow_spAudio.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Sound"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_spAudio

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["default_output", "What you hear"], ["default_input", "Your microphone"], ["default_output|default_input", "Both"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.spAudio === modelData[0]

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
                        onClicked: ExtrasState.spAudio = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.shadowplay
        Layout.fillWidth: true
        implicitHeight: 46 + flow_spQuality.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Quality"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_spQuality

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["medium", "Medium"], ["high", "High"], ["very_high", "Very high"], ["ultra", "Ultra"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.spQuality === modelData[0]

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
                        onClicked: ExtrasState.spQuality = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.shadowplay
        icon: "speed"
        label: "Frames per second"
        valueLabel: ExtrasState.spFps.toFixed(1)
        value: (ExtrasState.spFps - 24) / (144 - 24)
        onMoved: v => ExtrasState.spFps = 24 + v * (144 - 24)
    }

    ToggleRow {
        visible: ExtrasState.shadowplay
        text: "Instant replay"
        subtext: "Keeps the last seconds in memory so you can save a clip after something cool happens"
        checked: ExtrasState.spReplay
        onToggled: ExtrasState.spReplay = checked
    }

    SliderRow {
        visible: ExtrasState.shadowplay && ExtrasState.spReplay
        icon: "history"
        label: "Replay length (seconds)"
        valueLabel: ExtrasState.spReplaySecs.toFixed(1)
        value: (ExtrasState.spReplaySecs - 10) / (300 - 10)
        onMoved: v => ExtrasState.spReplaySecs = 10 + v * (300 - 10)
    }

    ToggleRow {
        visible: ExtrasState.shadowplay
        text: "Lyrics in the panel"
        subtext: "The current lyric line, with your lyric font and glow. Needs desktop lyrics on"
        checked: ExtrasState.spLyrics
        onToggled: ExtrasState.spLyrics = checked
    }

    ToggleRow {
        visible: ExtrasState.shadowplay
        text: "Visualiser in the panel"
        checked: ExtrasState.spViz
        onToggled: ExtrasState.spViz = checked
    }

    SliderRow {
        visible: ExtrasState.shadowplay
        icon: "width"
        label: "Panel width"
        valueLabel: Math.round(ExtrasState.spW) + " px"
        value: (ExtrasState.spW - 320) / (640 - 320)
        onMoved: v => ExtrasState.spW = 320 + v * (640 - 320)
    }

    SliderRow {
        visible: ExtrasState.shadowplay
        icon: "height"
        label: "Panel height"
        valueLabel: Math.round(ExtrasState.spH) + " px"
        value: (ExtrasState.spH - 420) / (900 - 420)
        onMoved: v => ExtrasState.spH = 420 + v * (900 - 420)
    }

    SliderRow {
        visible: ExtrasState.shadowplay
        icon: "circle"
        label: "Circle size"
        valueLabel: Math.round(ExtrasState.spFab) + " px"
        value: (ExtrasState.spFab - 64) / (160 - 64)
        onMoved: v => ExtrasState.spFab = 64 + v * (160 - 64)
    }

    SliderRow {
        visible: ExtrasState.shadowplay
        icon: "smart_button"
        label: "Button size"
        valueLabel: ExtrasState.spBtnScale.toFixed(2) + "x"
        value: (ExtrasState.spBtnScale - 0.6) / (1.5 - 0.6)
        onMoved: v => ExtrasState.spBtnScale = 0.6 + v * (1.5 - 0.6)
    }

    SliderRow {
        visible: ExtrasState.shadowplay
        icon: "rounded_corner"
        label: "Panel corner roundness"
        valueLabel: Math.round(ExtrasState.spRadius) + " px"
        value: (ExtrasState.spRadius - 8) / (80 - 8)
        onMoved: v => ExtrasState.spRadius = 8 + v * (80 - 8)
    }

    SliderRow {
        visible: ExtrasState.shadowplay
        icon: "padding"
        label: "Distance from the screen edge"
        valueLabel: Math.round(ExtrasState.spMargin) + " px"
        value: (ExtrasState.spMargin - 0) / (120 - 0)
        onMoved: v => ExtrasState.spMargin = 0 + v * (120 - 0)
    }

    SliderRow {
        visible: ExtrasState.shadowplay
        icon: "opacity"
        label: "Panel background opacity"
        valueLabel: Math.round(ExtrasState.spBgOp * 100) + "%"
        value: (ExtrasState.spBgOp - 0.1) / (1 - 0.1)
        onMoved: v => ExtrasState.spBgOp = 0.1 + v * (1 - 0.1)
    }

    SliderRow {
        visible: ExtrasState.shadowplay
        icon: "blur_on"
        label: "Dim the screen behind it"
        valueLabel: Math.round(ExtrasState.spBackdrop * 100) + "%"
        value: (ExtrasState.spBackdrop - 0) / (0.8 - 0)
        onMoved: v => ExtrasState.spBackdrop = 0 + v * (0.8 - 0)
    }

    ToggleRow {
        visible: ExtrasState.shadowplay
        text: "Player block (lyric line, visualiser, play buttons)"
        subtext: "The middle of the panel. Off by default"
        checked: ExtrasState.spMedia
        onToggled: ExtrasState.spMedia = checked
    }

    SliderRow {
        visible: ExtrasState.shadowplay
        icon: "bubble_chart"
        label: "Floating shapes in the background"
        valueLabel: ExtrasState.spShapes.toFixed(1)
        value: (ExtrasState.spShapes - 1) / (125 - 1)
        onMoved: v => ExtrasState.spShapes = 1 + v * (125 - 1)
    }

    SliderRow {
        visible: ExtrasState.shadowplay
        icon: "opacity"
        label: "Shape visibility"
        valueLabel: Math.round(ExtrasState.spShapesAlpha * 100) + "%"
        value: (ExtrasState.spShapesAlpha - 0.03) / (0.45 - 0.03)
        onMoved: v => ExtrasState.spShapesAlpha = 0.03 + v * (0.45 - 0.03)
    }

    ToggleRow {
        visible: ExtrasState.shadowplay
        text: "Hide it"
        subtext: "Hides the circle. Bring it back with: qs ipc call shadowplay show"
        checked: ExtrasState.spHide
        onToggled: ExtrasState.spHide = checked
    }

    ToggleRow {
        visible: ExtrasState.shadowplay
        text: "Auto hide"
        subtext: "The circle slips behind the screen edge and slides back when you point at it"
        checked: ExtrasState.spAutoHide
        onToggled: ExtrasState.spAutoHide = checked
    }

    SliderRow {
        visible: ExtrasState.shadowplay && ExtrasState.spAutoHide
        icon: "visibility"
        label: "How much stays showing when hidden"
        valueLabel: Math.round(ExtrasState.spPeek) + " px"
        value: (ExtrasState.spPeek - 4) / (60 - 4)
        onMoved: v => ExtrasState.spPeek = 4 + v * (60 - 4)
    }

    SliderRow {
        visible: ExtrasState.shadowplay && ExtrasState.spAutoHide
        icon: "timer"
        label: "Hide after the mouse leaves"
        valueLabel: Math.round(ExtrasState.spAutoHideMs) + " ms"
        value: (ExtrasState.spAutoHideMs - 200) / (5000 - 200)
        onMoved: v => ExtrasState.spAutoHideMs = 200 + v * (5000 - 200)
    }

    Rectangle {
        visible: ExtrasState.shadowplay
        Layout.fillWidth: true
        implicitHeight: 46 + flow_spAnim.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Open and close animation"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_spAnim

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["spring", "Spring"], ["fluid", "Fluid"], ["smooth", "Smooth"], ["snappy", "Snappy"], ["none", "None"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.spAnim === modelData[0]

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
                        onClicked: ExtrasState.spAnim = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.shadowplay && ExtrasState.spAnim !== "none"
        icon: "timer"
        label: "Animation length"
        valueLabel: Math.round(ExtrasState.spAnimMs) + " ms"
        value: (ExtrasState.spAnimMs - 150) / (1600 - 150)
        onMoved: v => ExtrasState.spAnimMs = 150 + v * (1600 - 150)
    }

    SliderRow {
        visible: ExtrasState.shadowplay
        icon: "shadow"
        label: "Backdrop shadow under the panel"
        valueLabel: Math.round(ExtrasState.spShadow * 100) + "%"
        value: (ExtrasState.spShadow - 0) / (1 - 0)
        onMoved: v => ExtrasState.spShadow = 0 + v * (1 - 0)
    }

    ToggleRow {
        visible: false
        text: "Alarm on"
        checked: ExtrasState.spAlarmOn
        onToggled: ExtrasState.spAlarmOn = checked
    }

    TextFieldRow {
        visible: ExtrasState.shadowplay
        first: true
        last: true
        label: "Recordings folder"
        subtext: "Empty means ~/Videos/ShadowPlay. Needs gpu-screen-recorder, grim, slurp and wl-clipboard. Command: caelestia shell shadowplay toggle"
        value: ExtrasState.spDir
        onEditingFinished: v => ExtrasState.spDir = v
    }

    ExtrasReset {
        what: "shadowplay"
        onConfirmed: {
            ExtrasState.shadowplay = false;
            ExtrasState.spPos = "bottom-right";
            ExtrasState.spOpen = "click";
            ExtrasState.spSource = "screen";
            ExtrasState.spAudio = "default_output";
            ExtrasState.spQuality = "very_high";
            ExtrasState.spFps = 60;
            ExtrasState.spReplay = false;
            ExtrasState.spReplaySecs = 30;
            ExtrasState.spLyrics = true;
            ExtrasState.spViz = true;
            ExtrasState.spW = 420;
            ExtrasState.spH = 620;
            ExtrasState.spFab = 108;
            ExtrasState.spBtnScale = 1;
            ExtrasState.spRadius = 40;
            ExtrasState.spMargin = 24;
            ExtrasState.spBgOp = 0.97;
            ExtrasState.spBackdrop = 0;
            ExtrasState.spMedia = false;
            ExtrasState.spShapes = 3;
            ExtrasState.spShapesAlpha = 0.12;
            ExtrasState.spHide = false;
            ExtrasState.spAutoHide = false;
            ExtrasState.spPeek = 18;
            ExtrasState.spAutoHideMs = 1200;
            ExtrasState.spAnim = "spring";
            ExtrasState.spAnimMs = 620;
            ExtrasState.spShadow = 0.35;
            ExtrasState.spDir = "";
            ExtrasState.spAlarm = "07:30";
            ExtrasState.spAlarmOn = false;
        }
    }
    }
}
