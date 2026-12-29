import QtQuick
import Quickshell
import Quickshell.Io
import QtQuick.Layouts
import Caelestia.Config
import qs.services
import qs.modules.nexus.common

PageBase {
    id: page

    title: "Virtual keyboard"
    isSubPage: true

    ColumnLayout {
        id: root

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: page.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

    SectionHeader {
        text: "Virtual keyboard"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.vkOn
        visible: true
        text: "Virtual keyboard"
        subtext: "An on-screen keyboard that types into the window you are using (needs wtype). Toggle it from a keybind with: qs ipc call vkeyboard toggle"
        checked: ExtrasState.vkOn
        onToggled: ExtrasState.vkOn = checked
    }

    ToggleRow {
        visible: ExtrasState.vkOn
        text: "Button in the utilities panel"
        subtext: "A keyboard button in the utilities panel's quick toggles"
        checked: ExtrasState.vkButton
        onToggled: ExtrasState.vkButton = checked
    }

    ToggleRow {
        visible: true
        text: "Ultra performance button in the utilities panel"
        subtext: "A button next to it that switches ultra performance mode"
        checked: ExtrasState.ultraButton
        onToggled: ExtrasState.ultraButton = checked
    }

    Rectangle {
        visible: ExtrasState.vkOn
        Layout.fillWidth: true
        implicitHeight: 46 + flow_vkMode.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Behaviour"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_vkMode

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["floating", "Floating: drag it anywhere"], ["locked", "Locked in place"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.vkMode === modelData[0]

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
                        onClicked: ExtrasState.vkMode = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.vkOn
        Layout.fillWidth: true
        implicitHeight: 46 + flow_vkPos.implicitHeight + 16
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
            id: flow_vkPos

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["bottom", "Bottom"], ["top", "Top"], ["center", "Center"], ["bottom-left", "Bottom left"], ["bottom-right", "Bottom right"], ["top-left", "Top left"], ["top-right", "Top right"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.vkPos === modelData[0]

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
                        onClicked: ExtrasState.vkPos = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.vkOn
        icon: "zoom_in"
        label: "Key size"
        valueLabel: ExtrasState.vkScale.toFixed(2) + "x"
        value: (ExtrasState.vkScale - 0.6) / (1.8 - 0.6)
        onMoved: v => ExtrasState.vkScale = 0.6 + v * (1.8 - 0.6)
    }

    SliderRow {
        visible: ExtrasState.vkOn
        icon: "width"
        label: "Widest it can get (share of the screen)"
        valueLabel: Math.round(ExtrasState.vkWidth * 100) + "%"
        value: (ExtrasState.vkWidth - 0.3) / (1 - 0.3)
        onMoved: v => ExtrasState.vkWidth = 0.3 + v * (1 - 0.3)
    }

    SliderRow {
        visible: ExtrasState.vkOn
        icon: "opacity"
        label: "Opacity"
        valueLabel: Math.round(ExtrasState.vkOpacity * 100) + "%"
        value: (ExtrasState.vkOpacity - 0.3) / (1 - 0.3)
        onMoved: v => ExtrasState.vkOpacity = 0.3 + v * (1 - 0.3)
    }

    SliderRow {
        visible: ExtrasState.vkOn
        icon: "rounded_corner"
        label: "Corner rounding"
        valueLabel: Math.round(ExtrasState.vkRadius) + " px"
        value: (ExtrasState.vkRadius - 4) / (50 - 4)
        onMoved: v => ExtrasState.vkRadius = 4 + v * (50 - 4)
    }

    SliderRow {
        visible: ExtrasState.vkOn
        icon: "check_box_outline_blank"
        label: "Key roundness"
        valueLabel: ExtrasState.vkKeyRound.toFixed(2) + "x"
        value: (ExtrasState.vkKeyRound - 0) / (0.5 - 0)
        onMoved: v => ExtrasState.vkKeyRound = 0 + v * (0.5 - 0)
    }

    ToggleRow {
        visible: ExtrasState.vkOn
        text: "Close button on the keyboard"
        checked: ExtrasState.vkClose
        onToggled: ExtrasState.vkClose = checked
    }

    SliderRow {
        visible: false
        icon: "drag_pan"
        label: "Dragged sideways"
        valueLabel: Math.round(ExtrasState.vkDx) + " px"
        value: (ExtrasState.vkDx - -4000) / (4000 - -4000)
        onMoved: v => ExtrasState.vkDx = -4000 + v * (4000 - -4000)
    }

    SliderRow {
        visible: false
        icon: "drag_pan"
        label: "Dragged up or down"
        valueLabel: Math.round(ExtrasState.vkDy) + " px"
        value: (ExtrasState.vkDy - -4000) / (4000 - -4000)
        onMoved: v => ExtrasState.vkDy = -4000 + v * (4000 - -4000)
    }

    RowButton {
        visible: ExtrasState.vkOn
        icon: "keyboard"
        text: ExtrasState.vkShown ? "Hide the keyboard" : "Show the keyboard"
        onClicked: ExtrasState.vkShown = !ExtrasState.vkShown
    }

    RowButton {
        visible: ExtrasState.vkOn && ExtrasState.vkMode === "floating"
        icon: "restart_alt"
        text: "Put it back where it started"
        onClicked: {
            ExtrasState.vkDx = 0;
            ExtrasState.vkDy = 0;
        }
    }

    ExtrasReset {
        what: "virtual keyboard"
        onConfirmed: {
            ExtrasState.vkOn = true;
            ExtrasState.vkButton = true;
            ExtrasState.ultraButton = true;
            ExtrasState.vkMode = "floating";
            ExtrasState.vkPos = "bottom";
            ExtrasState.vkScale = 1;
            ExtrasState.vkWidth = 0.7;
            ExtrasState.vkOpacity = 0.95;
            ExtrasState.vkRadius = 28;
            ExtrasState.vkKeyRound = 0.28;
            ExtrasState.vkClose = true;
            ExtrasState.vkDx = 0;
            ExtrasState.vkDy = 0;
        }
    }
    }
}
