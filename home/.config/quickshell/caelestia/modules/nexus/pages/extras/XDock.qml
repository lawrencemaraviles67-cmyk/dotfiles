import QtQuick
import Quickshell
import Quickshell.Io
import QtQuick.Layouts
import Caelestia.Config
import qs.services
import qs.modules.nexus.common

PageBase {
    id: page

    title: "Dock"
    isSubPage: true

    ColumnLayout {
        id: root

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: page.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

    SectionHeader {
        text: "Dock"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.dock
        visible: true
        text: "Dock"
        subtext: "A rounded dock with your pinned and running apps. Right click an icon to pin or unpin it. Toggle with: qs ipc call dock toggle"
        checked: ExtrasState.dock
        onToggled: ExtrasState.dock = checked
    }

    Rectangle {
        visible: ExtrasState.dock
        Layout.fillWidth: true
        implicitHeight: 46 + flow_dockPos.implicitHeight + 16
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
            id: flow_dockPos

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["bottom", "Bottom"], ["left", "Left"], ["right", "Right"], ["top", "Top"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.dockPos === modelData[0]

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
                        onClicked: ExtrasState.dockPos = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.dock
        icon: "rounded_corner"
        label: "Rounding"
        valueLabel: Math.round(ExtrasState.dockRadius) + " px"
        value: (ExtrasState.dockRadius - 0) / (60 - 0)
        onMoved: v => ExtrasState.dockRadius = 0 + v * (60 - 0)
    }

    SliderRow {
        visible: ExtrasState.dock
        icon: "apps"
        label: "Icon size"
        valueLabel: Math.round(ExtrasState.dockIcon) + " px"
        value: (ExtrasState.dockIcon - 24) / (96 - 24)
        onMoved: v => ExtrasState.dockIcon = 24 + v * (96 - 24)
    }

    SliderRow {
        visible: ExtrasState.dock
        icon: "space_bar"
        label: "Space between icons"
        valueLabel: Math.round(ExtrasState.dockSpacing) + " px"
        value: (ExtrasState.dockSpacing - 0) / (24 - 0)
        onMoved: v => ExtrasState.dockSpacing = 0 + v * (24 - 0)
    }

    SliderRow {
        visible: ExtrasState.dock
        icon: "zoom_in"
        label: "Icon magnify on hover"
        valueLabel: ExtrasState.dockMagnify.toFixed(2) + "x"
        value: (ExtrasState.dockMagnify - 1) / (2.5 - 1)
        onMoved: v => ExtrasState.dockMagnify = 1 + v * (2.5 - 1)
    }

    SliderRow {
        visible: ExtrasState.dock
        icon: "radar"
        label: "Magnify radius"
        valueLabel: Math.round(ExtrasState.dockMagRadius) + " px"
        value: (ExtrasState.dockMagRadius - 20) / (400 - 20)
        onMoved: v => ExtrasState.dockMagRadius = 20 + v * (400 - 20)
    }

    Rectangle {
        visible: ExtrasState.dock
        Layout.fillWidth: true
        implicitHeight: 46 + flow_dockMagStyle.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Magnify animation"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_dockMagStyle

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["default", "Default"], ["sine", "Sine"], ["expo", "Exponential"], ["ease", "Ease"], ["elastic", "Elastic"], ["custom", "Custom graph"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.dockMagStyle === modelData[0]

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
                        onClicked: ExtrasState.dockMagStyle = opt.modelData[0]
                    }
                }
            }
        }
    }

    CurveEditor {
        visible: ExtrasState.dock
        title: "Magnify graph (icon size against distance, the right side is under the cursor)"
        style: ExtrasState.dockMagStyle
        curve: ExtrasState.dockMagCurve
        onEdited: v => ExtrasState.dockMagCurve = v
    }

    SliderRow {
        visible: ExtrasState.dock
        icon: "padding"
        label: "Distance from the screen edge"
        valueLabel: Math.round(ExtrasState.dockMargin) + " px"
        value: (ExtrasState.dockMargin - 0) / (80 - 0)
        onMoved: v => ExtrasState.dockMargin = 0 + v * (80 - 0)
    }

    SliderRow {
        visible: ExtrasState.dock
        icon: "opacity"
        label: "Opacity"
        valueLabel: Math.round(ExtrasState.dockOpacity * 100) + "%"
        value: (ExtrasState.dockOpacity - 0.1) / (1 - 0.1)
        onMoved: v => ExtrasState.dockOpacity = 0.1 + v * (1 - 0.1)
    }

    ToggleRow {
        visible: ExtrasState.dock
        text: "Thin border"
        checked: ExtrasState.dockBorder
        onToggled: ExtrasState.dockBorder = checked
    }

    ToggleRow {
        visible: ExtrasState.dock
        text: "Show running apps that are not pinned"
        checked: ExtrasState.dockRunning
        onToggled: ExtrasState.dockRunning = checked
    }

    ToggleRow {
        visible: ExtrasState.dock
        text: "Above windows"
        subtext: "Off: windows cover it"
        checked: ExtrasState.dockAbove
        onToggled: ExtrasState.dockAbove = checked
    }

    ToggleRow {
        visible: ExtrasState.dock && !ExtrasState.dockAutoHide
        text: "Keep room for it"
        subtext: "Windows stop above the dock instead of going under it"
        checked: ExtrasState.dockReserve
        onToggled: ExtrasState.dockReserve = checked
    }

    ToggleRow {
        visible: ExtrasState.dock
        text: "Auto hide"
        subtext: "It slides away and comes back when you point at the screen edge"
        checked: ExtrasState.dockAutoHide
        onToggled: ExtrasState.dockAutoHide = checked
    }

    SliderRow {
        visible: ExtrasState.dock && ExtrasState.dockAutoHide
        icon: "timer"
        label: "Hide after the mouse leaves"
        valueLabel: Math.round(ExtrasState.dockHideMs) + " ms"
        value: (ExtrasState.dockHideMs - 100) / (4000 - 100)
        onMoved: v => ExtrasState.dockHideMs = 100 + v * (4000 - 100)
    }

    Rectangle {
        visible: ExtrasState.dock
        Layout.fillWidth: true
        implicitHeight: 46 + flow_dockOutline.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Outline visualiser"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_dockOutline

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["off", "Off"], ["aurora", "Aurora"], ["glow", "Glow"], ["wave", "Wave"], ["bars", "Bars"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.dockOutline === modelData[0]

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
                        onClicked: ExtrasState.dockOutline = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.dock && ExtrasState.dockOutline !== 'off'
        icon: "line_weight"
        label: "Outline thickness"
        valueLabel: Math.round(ExtrasState.dockOutlineSize) + " px"
        value: (ExtrasState.dockOutlineSize - 1) / (10 - 1)
        onMoved: v => ExtrasState.dockOutlineSize = 1 + v * (10 - 1)
    }

    ToggleRow {
        visible: ExtrasState.dock
        text: "Glow"
        subtext: "A soft glow behind the dock that pulses with the sound"
        checked: ExtrasState.dockGlow
        onToggled: ExtrasState.dockGlow = checked
    }

    SliderRow {
        visible: ExtrasState.dock && ExtrasState.dockGlow
        icon: "blur_on"
        label: "Glow strength"
        valueLabel: ExtrasState.dockGlowStr.toFixed(2) + "x"
        value: (ExtrasState.dockGlowStr - 0.2) / (2.5 - 0.2)
        onMoved: v => ExtrasState.dockGlowStr = 0.2 + v * (2.5 - 0.2)
    }

    SliderRow {
        visible: ExtrasState.dock && ExtrasState.dockGlow
        icon: "light_mode"
        label: "Glow intensity"
        valueLabel: ExtrasState.dockGlowInt.toFixed(2) + "x"
        value: (ExtrasState.dockGlowInt - 0.1) / (1.5 - 0.1)
        onMoved: v => ExtrasState.dockGlowInt = 0.1 + v * (1.5 - 0.1)
    }

    ToggleRow {
        visible: ExtrasState.dock
        text: "Recolor icons"
        subtext: "Paints the dock icons in one colour from your theme"
        checked: ExtrasState.dockRecolor
        onToggled: ExtrasState.dockRecolor = checked
    }

    TextFieldRow {
        visible: ExtrasState.dock
        first: true
        last: true
        label: "Pinned apps"
        subtext: "Desktop entry names or window classes, separated by commas"
        value: ExtrasState.dockApps
        onEditingFinished: v => ExtrasState.dockApps = v
    }

    ExtrasReset {
        what: "dock"
        onConfirmed: {
            ExtrasState.dock = false;
            ExtrasState.dockPos = "bottom";
            ExtrasState.dockRadius = 28;
            ExtrasState.dockIcon = 48;
            ExtrasState.dockSpacing = 6;
            ExtrasState.dockMagnify = 1.35;
            ExtrasState.dockMagRadius = 110;
            ExtrasState.dockMagStyle = "default";
            ExtrasState.dockMagCurve = "0.25,0.1,0.25,1";
            ExtrasState.dockMargin = 12;
            ExtrasState.dockOpacity = 0.85;
            ExtrasState.dockBorder = true;
            ExtrasState.dockRunning = true;
            ExtrasState.dockAbove = true;
            ExtrasState.dockReserve = false;
            ExtrasState.dockAutoHide = false;
            ExtrasState.dockHideMs = 600;
            ExtrasState.dockOutline = "off";
            ExtrasState.dockOutlineSize = 3;
            ExtrasState.dockGlow = false;
            ExtrasState.dockGlowStr = 1;
            ExtrasState.dockGlowInt = 0.8;
            ExtrasState.dockRecolor = false;
            ExtrasState.dockApps = "firefox,kitty,org.kde.dolphin";
        }
    }

    SectionHeader {
        text: "Icon recolor"
    }

    Rectangle {
        visible: ExtrasState.dockRecolor || ExtrasState.launcherRecolor
        Layout.fillWidth: true
        implicitHeight: 46 + flow_iconRecolorMode.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Recolor colour"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_iconRecolorMode

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["primary", "Primary"], ["secondary", "Secondary"], ["tertiary", "Tertiary"], ["text", "Text colour"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.iconRecolorMode === modelData[0]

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
                        onClicked: ExtrasState.iconRecolorMode = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.dockRecolor || ExtrasState.launcherRecolor
        icon: "palette"
        label: "Recolor strength"
        valueLabel: Math.round(ExtrasState.iconRecolorAmt * 100) + "%"
        value: (ExtrasState.iconRecolorAmt - 0.1) / (1 - 0.1)
        onMoved: v => ExtrasState.iconRecolorAmt = 0.1 + v * (1 - 0.1)
    }

    ToggleRow {
        last: true
        visible: ExtrasState.launcherNew
        text: "Recolor icons in the new launcher"
        subtext: "Paints the app icons in the launcher in one colour from your theme"
        checked: ExtrasState.launcherRecolor
        onToggled: ExtrasState.launcherRecolor = checked
    }

    ExtrasReset {
        what: "icon recolor"
        onConfirmed: {
            ExtrasState.iconRecolorMode = "primary";
            ExtrasState.iconRecolorAmt = 0.8;
            ExtrasState.launcherRecolor = false;
        }
    }
    }
}
