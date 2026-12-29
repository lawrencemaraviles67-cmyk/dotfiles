import QtQuick
import Quickshell
import Quickshell.Io
import QtQuick.Layouts
import Caelestia.Config
import qs.services
import qs.modules.nexus.common

PageBase {
    id: page

    title: "Widgets"
    isSubPage: true

    ColumnLayout {
        id: root

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: page.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

    SectionHeader {
        text: "Desktop icons"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.diOn
        text: "Desktop icons"
        subtext: "Shows the files and apps of a folder as icons on the desktop. Drag them around: they snap to a grid when dropped, like KDE or Windows"
        checked: ExtrasState.diOn
        onToggled: ExtrasState.diOn = checked
    }

    Rectangle {
        visible: ExtrasState.diOn
        Layout.fillWidth: true
        implicitHeight: 46 + flow_diFolder.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Folder"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_diFolder

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["desktop", "Your Desktop folder"], ["custom", "A folder I choose"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.diFolder === modelData[0]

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
                        onClicked: ExtrasState.diFolder = opt.modelData[0]
                    }
                }
            }
        }
    }

    TextFieldRow {
        visible: ExtrasState.diOn && ExtrasState.diFolder === "custom"
        label: "Folder"
        value: ExtrasState.diPath
        onEditingFinished: v => ExtrasState.diPath = v
    }

    TextFieldRow {
        visible: ExtrasState.diOn
        label: "Icon theme (empty: the one your desktop uses, like Papirus)"
        value: ExtrasState.diIconTheme
        onEditingFinished: v => ExtrasState.diIconTheme = v
    }

    SliderRow {
        visible: ExtrasState.diOn
        icon: "photo_size_select_large"
        label: "Icon size"
        valueLabel: Math.round(ExtrasState.diSize) + " px"
        value: (ExtrasState.diSize - 24) / (128 - 24)
        onMoved: v => ExtrasState.diSize = 24 + v * (128 - 24)
    }

    Rectangle {
        visible: ExtrasState.diOn
        Layout.fillWidth: true
        implicitHeight: 46 + flow_diMult.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Size multiplier"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_diMult

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["1", "x1"], ["2", "x2"], ["3", "x3"], ["4", "x4"], ["5", "x5"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.diMult === modelData[0]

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
                        onClicked: ExtrasState.diMult = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.diOn
        icon: "rounded_corner"
        label: "Icon rounding"
        valueLabel: Math.round(ExtrasState.diRadius * 100) + "%"
        value: (ExtrasState.diRadius - 0) / (0.5 - 0)
        onMoved: v => ExtrasState.diRadius = 0 + v * (0.5 - 0)
    }

    ToggleRow {
        visible: ExtrasState.diOn
        text: "Tile behind each icon"
        subtext: "A rounded plate, so transparent icons look like app icons"
        checked: ExtrasState.diPlate
        onToggled: ExtrasState.diPlate = checked
    }

    ToggleRow {
        visible: ExtrasState.diOn
        text: "Show names"
        checked: ExtrasState.diLabels
        onToggled: ExtrasState.diLabels = checked
    }

    SliderRow {
        visible: ExtrasState.diOn
        icon: "zoom_in"
        label: "Magnify on hover"
        valueLabel: ExtrasState.diMag.toFixed(2) + "x"
        value: (ExtrasState.diMag - 1) / (2 - 1)
        onMoved: v => ExtrasState.diMag = 1 + v * (2 - 1)
    }

    ToggleRow {
        visible: ExtrasState.diOn
        text: "Highlight when the mouse is over"
        checked: ExtrasState.diHighlight
        onToggled: ExtrasState.diHighlight = checked
    }

    ToggleRow {
        visible: ExtrasState.diOn
        text: "Snap to a grid when dropped"
        subtext: "Off: icons stay exactly where you drop them. On: they settle in the nearest free spot"
        checked: ExtrasState.diSnap
        onToggled: ExtrasState.diSnap = checked
    }

    ToggleRow {
        visible: ExtrasState.diOn
        text: "Keep clear of the bar and the borders"
        subtext: "Icons cannot be dragged or placed over the bar or the screen border"
        checked: ExtrasState.diAvoid
        onToggled: ExtrasState.diAvoid = checked
    }

    SliderRow {
        visible: ExtrasState.diOn
        icon: "space_bar"
        label: "Space between the icons and the bar and screen edges"
        valueLabel: Math.round(ExtrasState.diBarGap) + " px"
        value: (ExtrasState.diBarGap - 0) / (200 - 0)
        onMoved: v => ExtrasState.diBarGap = 0 + v * (200 - 0)
    }

    ToggleRow {
        visible: ExtrasState.diOn
        text: "Lock icons in place"
        subtext: "No dragging"
        checked: ExtrasState.diLock
        onToggled: ExtrasState.diLock = checked
    }

    ToggleRow {
        visible: ExtrasState.diOn
        text: "Open with a single click"
        subtext: "Off: double click"
        checked: ExtrasState.diSingle
        onToggled: ExtrasState.diSingle = checked
    }

    SliderRow {
        visible: ExtrasState.diOn
        icon: "layers"
        label: "Layer (1 to 3 under your windows, 4 above them, 5 above everything)"
        valueLabel: ExtrasState.diLayer.toFixed(1)
        value: (ExtrasState.diLayer - 1) / (5 - 1)
        onMoved: v => ExtrasState.diLayer = 1 + v * (5 - 1)
    }

    ToggleRow {
        visible: ExtrasState.diOn
        text: "Front mode: stay in front of the other background layers"
        subtext: "Widgets, visualisers and the like that appear after the icons would cover them. The icons are put back on top twice, 5 and 14 seconds after the shell starts"
        checked: ExtrasState.diFront
        onToggled: ExtrasState.diFront = checked
    }

    ToggleRow {
        visible: ExtrasState.diOn
        text: "Recycle bin"
        subtext: "Adds a recycle bin icon. Drop an icon on it to move that file to the trash. Double click opens the trash, right click empties it"
        checked: ExtrasState.diBin
        onToggled: ExtrasState.diBin = checked
    }

    ToggleRow {
        last: true
        visible: ExtrasState.diOn
        text: "Reset icon positions"
        subtext: "Turn on to forget every spot you dragged icons to. It turns itself off again"
        checked: ExtrasState.diReset
        onToggled: ExtrasState.diReset = checked
    }

    ExtrasReset {
        what: "desktop icons"
        onConfirmed: {
            ExtrasState.diOn = false;
            ExtrasState.diFolder = "desktop";
            ExtrasState.diPath = "~/Desktop";
            ExtrasState.diIconTheme = "";
            ExtrasState.diSize = 56;
            ExtrasState.diMult = "1";
            ExtrasState.diRadius = 0.22;
            ExtrasState.diPlate = false;
            ExtrasState.diLabels = true;
            ExtrasState.diMag = 1.18;
            ExtrasState.diHighlight = true;
            ExtrasState.diSnap = true;
            ExtrasState.diAvoid = true;
            ExtrasState.diBarGap = 16;
            ExtrasState.diLock = false;
            ExtrasState.diSingle = false;
            ExtrasState.diLayer = 5;
            ExtrasState.diFront = true;
            ExtrasState.diBin = false;
            ExtrasState.diReset = false;
        }
    }

    SectionHeader {
        text: "Desktop widgets"
    }

    WidgetEditor {}

    Rectangle {
        visible: true
        Layout.fillWidth: true
        implicitHeight: 46 + flow_wg_mode.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "How widgets are placed"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_wg_mode

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["free", "Free: put each one anywhere"], ["tile", "Tiling: arranged automatically, never overlapping"], ["grid", "Grid: snapped to cells"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.wg_mode === modelData[0]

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
                        onClicked: ExtrasState.wg_mode = opt.modelData[0]
                    }
                }
            }
        }
    }

    ToggleRow {
        visible: true
        text: "Widgets can touch the bar and the screen border"
        subtext: "Removes the space kept between widgets and the bar or border"
        checked: ExtrasState.wg_edge
        onToggled: ExtrasState.wg_edge = checked
    }

    SliderRow {
        visible: ExtrasState.wg_mode !== 'free'
        icon: "space_bar"
        label: "Gap between widgets"
        valueLabel: Math.round(ExtrasState.wg_gap) + " px"
        value: (ExtrasState.wg_gap - 0) / (80 - 0)
        onMoved: v => ExtrasState.wg_gap = 0 + v * (80 - 0)
    }

    SliderRow {
        visible: ExtrasState.wg_mode === 'grid'
        icon: "view_column"
        label: "Grid columns"
        valueLabel: ExtrasState.wg_gridCols.toFixed(1)
        value: (ExtrasState.wg_gridCols - 2) / (12 - 2)
        onMoved: v => ExtrasState.wg_gridCols = 2 + v * (12 - 2)
    }

    SliderRow {
        visible: ExtrasState.wg_mode === 'grid'
        icon: "table_rows"
        label: "Grid rows"
        valueLabel: ExtrasState.wg_gridRows.toFixed(1)
        value: (ExtrasState.wg_gridRows - 2) / (12 - 2)
        onMoved: v => ExtrasState.wg_gridRows = 2 + v * (12 - 2)
    }

    ToggleRow {
        visible: ExtrasState.wg_mode === 'grid'
        text: "Grid: stretch each widget to fill its cell"
        checked: ExtrasState.wg_gridFill
        onToggled: ExtrasState.wg_gridFill = checked
    }

    Rectangle {
        visible: true
        Layout.fillWidth: true
        implicitHeight: 46 + flow_wg_fxBorder.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Widget border"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_wg_fxBorder

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["off", "Plain"], ["accent", "Accent colour"], ["aurora", "Shifting colours"], ["rainbow", "Rainbow"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.wg_fxBorder === modelData[0]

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
                        onClicked: ExtrasState.wg_fxBorder = opt.modelData[0]
                    }
                }
            }
        }
    }

    ToggleRow {
        visible: true
        text: "Widget glow"
        subtext: "A soft glow around every widget that breathes"
        checked: ExtrasState.wg_fxGlow
        onToggled: ExtrasState.wg_fxGlow = checked
    }

    ToggleRow {
        visible: true
        text: "Widget gloss"
        subtext: "A light sheen across the top of every card"
        checked: ExtrasState.wg_fxGloss
        onToggled: ExtrasState.wg_fxGloss = checked
    }

    ToggleRow {
        visible: true
        text: "Widget shine sweep"
        subtext: "A streak of light crosses each card every few seconds"
        checked: ExtrasState.wg_fxShine
        onToggled: ExtrasState.wg_fxShine = checked
    }

    ToggleRow {
        visible: true
        text: "Widgets float"
        subtext: "A slow gentle bob up and down"
        checked: ExtrasState.wg_fxFloat
        onToggled: ExtrasState.wg_fxFloat = checked
    }

    ToggleRow {
        visible: true
        text: "Widgets lift when the mouse is over them"
        checked: ExtrasState.wg_fxHover
        onToggled: ExtrasState.wg_fxHover = checked
    }

    ToggleRow {
        visible: true
        text: "Widgets tilt in 3D when the mouse is over them"
        subtext: "The card leans towards the mouse pointer, like a tilt card"
        checked: ExtrasState.wg_fxTilt
        onToggled: ExtrasState.wg_fxTilt = checked
    }

    SliderRow {
        visible: ExtrasState.wg_fxTilt
        icon: "3d_rotation"
        label: "Tilt amount"
        valueLabel: Math.round(ExtrasState.wg_fxTiltDeg) + "°"
        value: (ExtrasState.wg_fxTiltDeg - 2) / (35 - 2)
        onMoved: v => ExtrasState.wg_fxTiltDeg = 2 + v * (35 - 2)
    }

    ToggleRow {
        visible: true
        text: "Widgets pop in"
        subtext: "A springy entrance when the shell starts"
        checked: ExtrasState.wg_fxIn
        onToggled: ExtrasState.wg_fxIn = checked
    }

    ToggleRow {
        visible: true
        text: "Glass widgets"
        subtext: "Makes the widget cards almost clear, so a Hyprland blur or glass rule on caelestia-widget-* shows through. Each widget is its own layer named caelestia-widget-clock, -cal, -gif, -sys, -vol and -media"
        checked: ExtrasState.wg_glass
        onToggled: ExtrasState.wg_glass = checked
    }

    ToggleRow {
        visible: true
        text: "Desktop clock"
        subtext: "A big clock with the date"
        checked: ExtrasState.wg_clock_on
        onToggled: ExtrasState.wg_clock_on = checked
    }

    SliderRow {
        visible: ExtrasState.wg_clock_on
        icon: "layers"
        label: "Desktop clock: layer (1 to 3 under your windows, above the wallpaper, 4 above windows, 5 above everything)"
        valueLabel: ExtrasState.wg_clock_layer.toFixed(1)
        value: (ExtrasState.wg_clock_layer - 1) / (5 - 1)
        onMoved: v => ExtrasState.wg_clock_layer = 1 + v * (5 - 1)
    }

    SliderRow {
        visible: ExtrasState.wg_clock_on
        icon: "zoom_in"
        label: "Desktop clock: size"
        valueLabel: ExtrasState.wg_clock_scale.toFixed(2) + "x"
        value: (ExtrasState.wg_clock_scale - 0.5) / (3 - 0.5)
        onMoved: v => ExtrasState.wg_clock_scale = 0.5 + v * (3 - 0.5)
    }

    SliderRow {
        visible: ExtrasState.wg_clock_on
        icon: "rotate_right"
        label: "Desktop clock: rotation"
        valueLabel: Math.round(ExtrasState.wg_clock_rot) + "°"
        value: (ExtrasState.wg_clock_rot - -180) / (180 - -180)
        onMoved: v => ExtrasState.wg_clock_rot = -180 + v * (180 - -180)
    }

    SliderRow {
        visible: ExtrasState.wg_clock_on
        icon: "opacity"
        label: "Desktop clock: opacity"
        valueLabel: Math.round(ExtrasState.wg_clock_opacity * 100) + "%"
        value: (ExtrasState.wg_clock_opacity - 0.1) / (1 - 0.1)
        onMoved: v => ExtrasState.wg_clock_opacity = 0.1 + v * (1 - 0.1)
    }

    SliderRow {
        visible: ExtrasState.wg_clock_on
        icon: "width"
        label: "Desktop clock: width"
        valueLabel: Math.round(ExtrasState.wg_clock_w) + " px"
        value: (ExtrasState.wg_clock_w - 80) / (1400 - 80)
        onMoved: v => ExtrasState.wg_clock_w = 80 + v * (1400 - 80)
    }

    SliderRow {
        visible: ExtrasState.wg_clock_on
        icon: "height"
        label: "Desktop clock: height"
        valueLabel: Math.round(ExtrasState.wg_clock_h) + " px"
        value: (ExtrasState.wg_clock_h - 40) / (1000 - 40)
        onMoved: v => ExtrasState.wg_clock_h = 40 + v * (1000 - 40)
    }

    SliderRow {
        visible: ExtrasState.wg_clock_on
        icon: "rounded_corner"
        label: "Desktop clock: corner rounding"
        valueLabel: Math.round(ExtrasState.wg_clock_radius) + " px"
        value: (ExtrasState.wg_clock_radius - 0) / (60 - 0)
        onMoved: v => ExtrasState.wg_clock_radius = 0 + v * (60 - 0)
    }

    ToggleRow {
        visible: ExtrasState.wg_clock_on
        text: "Desktop clock: card behind it"
        checked: ExtrasState.wg_clock_bg
        onToggled: ExtrasState.wg_clock_bg = checked
    }

    Rectangle {
        visible: ExtrasState.wg_clock_on && ExtrasState.wg_mode === 'free'
        Layout.fillWidth: true
        implicitHeight: 190
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Desktop clock: placement"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        Grid {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 16
            columns: 3
            spacing: 6

            Repeater {
                model: 9

                Rectangle {
                    required property int index
                    readonly property real px: (index % 3) / 2
                    readonly property real py: Math.floor(index / 3) / 2
                    readonly property bool current: Math.abs(ExtrasState.wg_clock_x - px) < 0.01 && Math.abs(ExtrasState.wg_clock_y - py) < 0.01

                    objectName: "wgclock" + index
                    width: 64
                    height: 40
                    radius: 12
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            ExtrasState.wg_clock_x = parent.px;
                            ExtrasState.wg_clock_y = parent.py;
                        }
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.wg_clock_on && ExtrasState.wg_mode === 'free'
        icon: "swap_horiz"
        label: "Desktop clock: horizontal position"
        valueLabel: Math.round(ExtrasState.wg_clock_x * 100) + "%"
        value: (ExtrasState.wg_clock_x - 0) / (1 - 0)
        onMoved: v => ExtrasState.wg_clock_x = 0 + v * (1 - 0)
    }

    SliderRow {
        visible: ExtrasState.wg_clock_on && ExtrasState.wg_mode === 'free'
        icon: "swap_vert"
        label: "Desktop clock: vertical position"
        valueLabel: Math.round(ExtrasState.wg_clock_y * 100) + "%"
        value: (ExtrasState.wg_clock_y - 0) / (1 - 0)
        onMoved: v => ExtrasState.wg_clock_y = 0 + v * (1 - 0)
    }

    SliderRow {
        visible: ExtrasState.wg_clock_on && ExtrasState.wg_mode === 'tile'
        icon: "format_list_numbered"
        label: "Desktop clock: tiling position (smaller goes first)"
        valueLabel: ExtrasState.wg_clock_order.toFixed(1)
        value: (ExtrasState.wg_clock_order - 1) / (20 - 1)
        onMoved: v => ExtrasState.wg_clock_order = 1 + v * (20 - 1)
    }

    SliderRow {
        visible: ExtrasState.wg_clock_on && ExtrasState.wg_mode === 'grid'
        icon: "swap_horiz"
        label: "Desktop clock: grid column"
        valueLabel: ExtrasState.wg_clock_gx.toFixed(1)
        value: (ExtrasState.wg_clock_gx - 1) / (12 - 1)
        onMoved: v => ExtrasState.wg_clock_gx = 1 + v * (12 - 1)
    }

    SliderRow {
        visible: ExtrasState.wg_clock_on && ExtrasState.wg_mode === 'grid'
        icon: "swap_vert"
        label: "Desktop clock: grid row"
        valueLabel: ExtrasState.wg_clock_gy.toFixed(1)
        value: (ExtrasState.wg_clock_gy - 1) / (12 - 1)
        onMoved: v => ExtrasState.wg_clock_gy = 1 + v * (12 - 1)
    }

    Rectangle {
        visible: ExtrasState.wg_clock_on
        Layout.fillWidth: true
        implicitHeight: 46 + flow_wg_clock_mode.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Clock: what to show"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_wg_clock_mode

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["both", "Time and date"], ["time", "Time only"], ["date", "Date only (hides the clock)"], ["analog", "Analog clock"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.wg_clock_mode === modelData[0]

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
                        onClicked: ExtrasState.wg_clock_mode = opt.modelData[0]
                    }
                }
            }
        }
    }

    ToggleRow {
        visible: ExtrasState.wg_clock_on
        text: "Clock: 24 hour time"
        checked: ExtrasState.wg_clock_24h
        onToggled: ExtrasState.wg_clock_24h = checked
    }

    ToggleRow {
        visible: ExtrasState.wg_clock_on
        text: "Clock: show seconds (and the seconds hand)"
        checked: ExtrasState.wg_clock_secs
        onToggled: ExtrasState.wg_clock_secs = checked
    }

    ToggleRow {
        visible: ExtrasState.wg_clock_on
        text: "Clock: glow"
        subtext: "A soft glow in the accent colour"
        checked: ExtrasState.wg_clock_glow
        onToggled: ExtrasState.wg_clock_glow = checked
    }

    ToggleRow {
        visible: ExtrasState.wg_clock_on
        text: "Clock: line between time and date"
        subtext: "A thin line under the time, above the date (Time and date mode)"
        checked: ExtrasState.wg_clock_line
        onToggled: ExtrasState.wg_clock_line = checked
    }

    SliderRow {
        visible: ExtrasState.wg_clock_on && ExtrasState.wg_clock_line
        icon: "horizontal_rule"
        label: "Clock: line length"
        valueLabel: Math.round(ExtrasState.wg_clock_lineLen * 100) + "%"
        value: (ExtrasState.wg_clock_lineLen - 0.2) / (1.5 - 0.2)
        onMoved: v => ExtrasState.wg_clock_lineLen = 0.2 + v * (1.5 - 0.2)
    }

    SliderRow {
        visible: ExtrasState.wg_clock_on && ExtrasState.wg_clock_line
        icon: "line_weight"
        label: "Clock: line thickness"
        valueLabel: Math.round(ExtrasState.wg_clock_lineThick) + " px"
        value: (ExtrasState.wg_clock_lineThick - 1) / (8 - 1)
        onMoved: v => ExtrasState.wg_clock_lineThick = 1 + v * (8 - 1)
    }

    ToggleRow {
        visible: ExtrasState.wg_clock_on && ExtrasState.wg_clock_line
        text: "Clock: line in the accent colour"
        subtext: "Off uses the text colour"
        checked: ExtrasState.wg_clock_lineAcc
        onToggled: ExtrasState.wg_clock_lineAcc = checked
    }

    ToggleRow {
        visible: true
        text: "Hide Caelestia's own desktop clock"
        subtext: "The clock that comes with the shell, so only this widget shows"
        checked: ExtrasState.hideBuiltinClock
        onToggled: ExtrasState.hideBuiltinClock = checked
    }

    ToggleRow {
        visible: true
        text: "Calendar"
        subtext: "This month, today highlighted"
        checked: ExtrasState.wg_cal_on
        onToggled: ExtrasState.wg_cal_on = checked
    }

    SliderRow {
        visible: ExtrasState.wg_cal_on
        icon: "layers"
        label: "Calendar: layer (1 to 3 under your windows, above the wallpaper, 4 above windows, 5 above everything)"
        valueLabel: ExtrasState.wg_cal_layer.toFixed(1)
        value: (ExtrasState.wg_cal_layer - 1) / (5 - 1)
        onMoved: v => ExtrasState.wg_cal_layer = 1 + v * (5 - 1)
    }

    SliderRow {
        visible: ExtrasState.wg_cal_on
        icon: "zoom_in"
        label: "Calendar: size"
        valueLabel: ExtrasState.wg_cal_scale.toFixed(2) + "x"
        value: (ExtrasState.wg_cal_scale - 0.5) / (3 - 0.5)
        onMoved: v => ExtrasState.wg_cal_scale = 0.5 + v * (3 - 0.5)
    }

    SliderRow {
        visible: ExtrasState.wg_cal_on
        icon: "rotate_right"
        label: "Calendar: rotation"
        valueLabel: Math.round(ExtrasState.wg_cal_rot) + "°"
        value: (ExtrasState.wg_cal_rot - -180) / (180 - -180)
        onMoved: v => ExtrasState.wg_cal_rot = -180 + v * (180 - -180)
    }

    SliderRow {
        visible: ExtrasState.wg_cal_on
        icon: "opacity"
        label: "Calendar: opacity"
        valueLabel: Math.round(ExtrasState.wg_cal_opacity * 100) + "%"
        value: (ExtrasState.wg_cal_opacity - 0.1) / (1 - 0.1)
        onMoved: v => ExtrasState.wg_cal_opacity = 0.1 + v * (1 - 0.1)
    }

    SliderRow {
        visible: ExtrasState.wg_cal_on
        icon: "width"
        label: "Calendar: width"
        valueLabel: Math.round(ExtrasState.wg_cal_w) + " px"
        value: (ExtrasState.wg_cal_w - 80) / (1400 - 80)
        onMoved: v => ExtrasState.wg_cal_w = 80 + v * (1400 - 80)
    }

    SliderRow {
        visible: ExtrasState.wg_cal_on
        icon: "height"
        label: "Calendar: height"
        valueLabel: Math.round(ExtrasState.wg_cal_h) + " px"
        value: (ExtrasState.wg_cal_h - 40) / (1000 - 40)
        onMoved: v => ExtrasState.wg_cal_h = 40 + v * (1000 - 40)
    }

    SliderRow {
        visible: ExtrasState.wg_cal_on
        icon: "rounded_corner"
        label: "Calendar: corner rounding"
        valueLabel: Math.round(ExtrasState.wg_cal_radius) + " px"
        value: (ExtrasState.wg_cal_radius - 0) / (60 - 0)
        onMoved: v => ExtrasState.wg_cal_radius = 0 + v * (60 - 0)
    }

    ToggleRow {
        visible: ExtrasState.wg_cal_on
        text: "Calendar: card behind it"
        checked: ExtrasState.wg_cal_bg
        onToggled: ExtrasState.wg_cal_bg = checked
    }

    Rectangle {
        visible: ExtrasState.wg_cal_on && ExtrasState.wg_mode === 'free'
        Layout.fillWidth: true
        implicitHeight: 190
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Calendar: placement"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        Grid {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 16
            columns: 3
            spacing: 6

            Repeater {
                model: 9

                Rectangle {
                    required property int index
                    readonly property real px: (index % 3) / 2
                    readonly property real py: Math.floor(index / 3) / 2
                    readonly property bool current: Math.abs(ExtrasState.wg_cal_x - px) < 0.01 && Math.abs(ExtrasState.wg_cal_y - py) < 0.01

                    objectName: "wgcal" + index
                    width: 64
                    height: 40
                    radius: 12
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            ExtrasState.wg_cal_x = parent.px;
                            ExtrasState.wg_cal_y = parent.py;
                        }
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.wg_cal_on && ExtrasState.wg_mode === 'free'
        icon: "swap_horiz"
        label: "Calendar: horizontal position"
        valueLabel: Math.round(ExtrasState.wg_cal_x * 100) + "%"
        value: (ExtrasState.wg_cal_x - 0) / (1 - 0)
        onMoved: v => ExtrasState.wg_cal_x = 0 + v * (1 - 0)
    }

    SliderRow {
        visible: ExtrasState.wg_cal_on && ExtrasState.wg_mode === 'free'
        icon: "swap_vert"
        label: "Calendar: vertical position"
        valueLabel: Math.round(ExtrasState.wg_cal_y * 100) + "%"
        value: (ExtrasState.wg_cal_y - 0) / (1 - 0)
        onMoved: v => ExtrasState.wg_cal_y = 0 + v * (1 - 0)
    }

    SliderRow {
        visible: ExtrasState.wg_cal_on && ExtrasState.wg_mode === 'tile'
        icon: "format_list_numbered"
        label: "Calendar: tiling position (smaller goes first)"
        valueLabel: ExtrasState.wg_cal_order.toFixed(1)
        value: (ExtrasState.wg_cal_order - 1) / (20 - 1)
        onMoved: v => ExtrasState.wg_cal_order = 1 + v * (20 - 1)
    }

    SliderRow {
        visible: ExtrasState.wg_cal_on && ExtrasState.wg_mode === 'grid'
        icon: "swap_horiz"
        label: "Calendar: grid column"
        valueLabel: ExtrasState.wg_cal_gx.toFixed(1)
        value: (ExtrasState.wg_cal_gx - 1) / (12 - 1)
        onMoved: v => ExtrasState.wg_cal_gx = 1 + v * (12 - 1)
    }

    SliderRow {
        visible: ExtrasState.wg_cal_on && ExtrasState.wg_mode === 'grid'
        icon: "swap_vert"
        label: "Calendar: grid row"
        valueLabel: ExtrasState.wg_cal_gy.toFixed(1)
        value: (ExtrasState.wg_cal_gy - 1) / (12 - 1)
        onMoved: v => ExtrasState.wg_cal_gy = 1 + v * (12 - 1)
    }

    ToggleRow {
        visible: ExtrasState.wg_cal_on
        text: "Calendar: weeks start on Monday"
        subtext: "Click the arrows to change month, click the month name to come back"
        checked: ExtrasState.wg_cal_monday
        onToggled: ExtrasState.wg_cal_monday = checked
    }

    ToggleRow {
        visible: ExtrasState.wg_cal_on
        text: "Calendar: week numbers"
        checked: ExtrasState.wg_cal_weeks
        onToggled: ExtrasState.wg_cal_weeks = checked
    }

    ToggleRow {
        visible: ExtrasState.wg_cal_on
        text: "Calendar: weekends in the accent colour"
        checked: ExtrasState.wg_cal_weekend
        onToggled: ExtrasState.wg_cal_weekend = checked
    }

    ToggleRow {
        visible: true
        text: "GIF widget"
        subtext: "Any GIF, picture or animated WebP on your desktop"
        checked: ExtrasState.wg_gif_on
        onToggled: ExtrasState.wg_gif_on = checked
    }

    SliderRow {
        visible: ExtrasState.wg_gif_on
        icon: "layers"
        label: "GIF widget: layer (1 to 3 under your windows, above the wallpaper, 4 above windows, 5 above everything)"
        valueLabel: ExtrasState.wg_gif_layer.toFixed(1)
        value: (ExtrasState.wg_gif_layer - 1) / (5 - 1)
        onMoved: v => ExtrasState.wg_gif_layer = 1 + v * (5 - 1)
    }

    SliderRow {
        visible: ExtrasState.wg_gif_on
        icon: "zoom_in"
        label: "GIF widget: size"
        valueLabel: ExtrasState.wg_gif_scale.toFixed(2) + "x"
        value: (ExtrasState.wg_gif_scale - 0.5) / (3 - 0.5)
        onMoved: v => ExtrasState.wg_gif_scale = 0.5 + v * (3 - 0.5)
    }

    SliderRow {
        visible: ExtrasState.wg_gif_on
        icon: "rotate_right"
        label: "GIF widget: rotation"
        valueLabel: Math.round(ExtrasState.wg_gif_rot) + "°"
        value: (ExtrasState.wg_gif_rot - -180) / (180 - -180)
        onMoved: v => ExtrasState.wg_gif_rot = -180 + v * (180 - -180)
    }

    SliderRow {
        visible: ExtrasState.wg_gif_on
        icon: "opacity"
        label: "GIF widget: opacity"
        valueLabel: Math.round(ExtrasState.wg_gif_opacity * 100) + "%"
        value: (ExtrasState.wg_gif_opacity - 0.1) / (1 - 0.1)
        onMoved: v => ExtrasState.wg_gif_opacity = 0.1 + v * (1 - 0.1)
    }

    SliderRow {
        visible: ExtrasState.wg_gif_on
        icon: "width"
        label: "GIF widget: width"
        valueLabel: Math.round(ExtrasState.wg_gif_w) + " px"
        value: (ExtrasState.wg_gif_w - 80) / (1400 - 80)
        onMoved: v => ExtrasState.wg_gif_w = 80 + v * (1400 - 80)
    }

    SliderRow {
        visible: ExtrasState.wg_gif_on
        icon: "height"
        label: "GIF widget: height"
        valueLabel: Math.round(ExtrasState.wg_gif_h) + " px"
        value: (ExtrasState.wg_gif_h - 40) / (1000 - 40)
        onMoved: v => ExtrasState.wg_gif_h = 40 + v * (1000 - 40)
    }

    ToggleRow {
        visible: ExtrasState.wg_gif_on
        text: "GIF widget: card behind it"
        checked: ExtrasState.wg_gif_bg
        onToggled: ExtrasState.wg_gif_bg = checked
    }

    Rectangle {
        visible: ExtrasState.wg_gif_on && ExtrasState.wg_mode === 'free'
        Layout.fillWidth: true
        implicitHeight: 190
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "GIF widget: placement"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        Grid {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 16
            columns: 3
            spacing: 6

            Repeater {
                model: 9

                Rectangle {
                    required property int index
                    readonly property real px: (index % 3) / 2
                    readonly property real py: Math.floor(index / 3) / 2
                    readonly property bool current: Math.abs(ExtrasState.wg_gif_x - px) < 0.01 && Math.abs(ExtrasState.wg_gif_y - py) < 0.01

                    objectName: "wggif" + index
                    width: 64
                    height: 40
                    radius: 12
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            ExtrasState.wg_gif_x = parent.px;
                            ExtrasState.wg_gif_y = parent.py;
                        }
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.wg_gif_on && ExtrasState.wg_mode === 'free'
        icon: "swap_horiz"
        label: "GIF widget: horizontal position"
        valueLabel: Math.round(ExtrasState.wg_gif_x * 100) + "%"
        value: (ExtrasState.wg_gif_x - 0) / (1 - 0)
        onMoved: v => ExtrasState.wg_gif_x = 0 + v * (1 - 0)
    }

    SliderRow {
        visible: ExtrasState.wg_gif_on && ExtrasState.wg_mode === 'free'
        icon: "swap_vert"
        label: "GIF widget: vertical position"
        valueLabel: Math.round(ExtrasState.wg_gif_y * 100) + "%"
        value: (ExtrasState.wg_gif_y - 0) / (1 - 0)
        onMoved: v => ExtrasState.wg_gif_y = 0 + v * (1 - 0)
    }

    SliderRow {
        visible: ExtrasState.wg_gif_on && ExtrasState.wg_mode === 'tile'
        icon: "format_list_numbered"
        label: "GIF widget: tiling position (smaller goes first)"
        valueLabel: ExtrasState.wg_gif_order.toFixed(1)
        value: (ExtrasState.wg_gif_order - 1) / (20 - 1)
        onMoved: v => ExtrasState.wg_gif_order = 1 + v * (20 - 1)
    }

    SliderRow {
        visible: ExtrasState.wg_gif_on && ExtrasState.wg_mode === 'grid'
        icon: "swap_horiz"
        label: "GIF widget: grid column"
        valueLabel: ExtrasState.wg_gif_gx.toFixed(1)
        value: (ExtrasState.wg_gif_gx - 1) / (12 - 1)
        onMoved: v => ExtrasState.wg_gif_gx = 1 + v * (12 - 1)
    }

    SliderRow {
        visible: ExtrasState.wg_gif_on && ExtrasState.wg_mode === 'grid'
        icon: "swap_vert"
        label: "GIF widget: grid row"
        valueLabel: ExtrasState.wg_gif_gy.toFixed(1)
        value: (ExtrasState.wg_gif_gy - 1) / (12 - 1)
        onMoved: v => ExtrasState.wg_gif_gy = 1 + v * (12 - 1)
    }

    SliderRow {
        visible: ExtrasState.wg_gif_on
        icon: "rounded_corner"
        label: "GIF: corner rounding"
        valueLabel: Math.round(ExtrasState.wg_gif_radius) + " px"
        value: (ExtrasState.wg_gif_radius - 0) / (400 - 0)
        onMoved: v => ExtrasState.wg_gif_radius = 0 + v * (400 - 0)
    }

    SliderRow {
        visible: ExtrasState.wg_gif_on
        icon: "border_style"
        label: "GIF: border width"
        valueLabel: Math.round(ExtrasState.wg_gif_border) + " px"
        value: (ExtrasState.wg_gif_border - 0) / (16 - 0)
        onMoved: v => ExtrasState.wg_gif_border = 0 + v * (16 - 0)
    }

    ToggleRow {
        visible: ExtrasState.wg_gif_on
        text: "GIF: glow around it"
        checked: ExtrasState.wg_gif_glow
        onToggled: ExtrasState.wg_gif_glow = checked
    }

    Rectangle {
        visible: ExtrasState.wg_gif_on
        Layout.fillWidth: true
        implicitHeight: 46 + flow_wg_gif_fit.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "GIF: fit"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_wg_gif_fit

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["crop", "Fill and crop"], ["fit", "Fit inside"], ["stretch", "Stretch"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.wg_gif_fit === modelData[0]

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
                        onClicked: ExtrasState.wg_gif_fit = opt.modelData[0]
                    }
                }
            }
        }
    }

    TextFieldRow {
        visible: ExtrasState.wg_gif_on
        label: "GIF file"
        subtext: "Full path to a .gif, .webp or picture, for example /home/you/Pictures/cat.gif"
        value: ExtrasState.wg_gif_path
        onEditingFinished: v => ExtrasState.wg_gif_path = v
    }

    ToggleRow {
        visible: true
        text: "System monitor"
        subtext: "CPU, memory and disk"
        checked: ExtrasState.wg_sys_on
        onToggled: ExtrasState.wg_sys_on = checked
    }

    SliderRow {
        visible: ExtrasState.wg_sys_on
        icon: "layers"
        label: "System monitor: layer (1 to 3 under your windows, above the wallpaper, 4 above windows, 5 above everything)"
        valueLabel: ExtrasState.wg_sys_layer.toFixed(1)
        value: (ExtrasState.wg_sys_layer - 1) / (5 - 1)
        onMoved: v => ExtrasState.wg_sys_layer = 1 + v * (5 - 1)
    }

    SliderRow {
        visible: ExtrasState.wg_sys_on
        icon: "zoom_in"
        label: "System monitor: size"
        valueLabel: ExtrasState.wg_sys_scale.toFixed(2) + "x"
        value: (ExtrasState.wg_sys_scale - 0.5) / (3 - 0.5)
        onMoved: v => ExtrasState.wg_sys_scale = 0.5 + v * (3 - 0.5)
    }

    SliderRow {
        visible: ExtrasState.wg_sys_on
        icon: "rotate_right"
        label: "System monitor: rotation"
        valueLabel: Math.round(ExtrasState.wg_sys_rot) + "°"
        value: (ExtrasState.wg_sys_rot - -180) / (180 - -180)
        onMoved: v => ExtrasState.wg_sys_rot = -180 + v * (180 - -180)
    }

    SliderRow {
        visible: ExtrasState.wg_sys_on
        icon: "opacity"
        label: "System monitor: opacity"
        valueLabel: Math.round(ExtrasState.wg_sys_opacity * 100) + "%"
        value: (ExtrasState.wg_sys_opacity - 0.1) / (1 - 0.1)
        onMoved: v => ExtrasState.wg_sys_opacity = 0.1 + v * (1 - 0.1)
    }

    SliderRow {
        visible: ExtrasState.wg_sys_on
        icon: "width"
        label: "System monitor: width"
        valueLabel: Math.round(ExtrasState.wg_sys_w) + " px"
        value: (ExtrasState.wg_sys_w - 80) / (1400 - 80)
        onMoved: v => ExtrasState.wg_sys_w = 80 + v * (1400 - 80)
    }

    SliderRow {
        visible: ExtrasState.wg_sys_on
        icon: "height"
        label: "System monitor: height"
        valueLabel: Math.round(ExtrasState.wg_sys_h) + " px"
        value: (ExtrasState.wg_sys_h - 40) / (1000 - 40)
        onMoved: v => ExtrasState.wg_sys_h = 40 + v * (1000 - 40)
    }

    SliderRow {
        visible: ExtrasState.wg_sys_on
        icon: "rounded_corner"
        label: "System monitor: corner rounding"
        valueLabel: Math.round(ExtrasState.wg_sys_radius) + " px"
        value: (ExtrasState.wg_sys_radius - 0) / (60 - 0)
        onMoved: v => ExtrasState.wg_sys_radius = 0 + v * (60 - 0)
    }

    ToggleRow {
        visible: ExtrasState.wg_sys_on
        text: "System monitor: card behind it"
        checked: ExtrasState.wg_sys_bg
        onToggled: ExtrasState.wg_sys_bg = checked
    }

    Rectangle {
        visible: ExtrasState.wg_sys_on && ExtrasState.wg_mode === 'free'
        Layout.fillWidth: true
        implicitHeight: 190
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "System monitor: placement"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        Grid {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 16
            columns: 3
            spacing: 6

            Repeater {
                model: 9

                Rectangle {
                    required property int index
                    readonly property real px: (index % 3) / 2
                    readonly property real py: Math.floor(index / 3) / 2
                    readonly property bool current: Math.abs(ExtrasState.wg_sys_x - px) < 0.01 && Math.abs(ExtrasState.wg_sys_y - py) < 0.01

                    objectName: "wgsys" + index
                    width: 64
                    height: 40
                    radius: 12
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            ExtrasState.wg_sys_x = parent.px;
                            ExtrasState.wg_sys_y = parent.py;
                        }
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.wg_sys_on && ExtrasState.wg_mode === 'free'
        icon: "swap_horiz"
        label: "System monitor: horizontal position"
        valueLabel: Math.round(ExtrasState.wg_sys_x * 100) + "%"
        value: (ExtrasState.wg_sys_x - 0) / (1 - 0)
        onMoved: v => ExtrasState.wg_sys_x = 0 + v * (1 - 0)
    }

    SliderRow {
        visible: ExtrasState.wg_sys_on && ExtrasState.wg_mode === 'free'
        icon: "swap_vert"
        label: "System monitor: vertical position"
        valueLabel: Math.round(ExtrasState.wg_sys_y * 100) + "%"
        value: (ExtrasState.wg_sys_y - 0) / (1 - 0)
        onMoved: v => ExtrasState.wg_sys_y = 0 + v * (1 - 0)
    }

    SliderRow {
        visible: ExtrasState.wg_sys_on && ExtrasState.wg_mode === 'tile'
        icon: "format_list_numbered"
        label: "System monitor: tiling position (smaller goes first)"
        valueLabel: ExtrasState.wg_sys_order.toFixed(1)
        value: (ExtrasState.wg_sys_order - 1) / (20 - 1)
        onMoved: v => ExtrasState.wg_sys_order = 1 + v * (20 - 1)
    }

    SliderRow {
        visible: ExtrasState.wg_sys_on && ExtrasState.wg_mode === 'grid'
        icon: "swap_horiz"
        label: "System monitor: grid column"
        valueLabel: ExtrasState.wg_sys_gx.toFixed(1)
        value: (ExtrasState.wg_sys_gx - 1) / (12 - 1)
        onMoved: v => ExtrasState.wg_sys_gx = 1 + v * (12 - 1)
    }

    SliderRow {
        visible: ExtrasState.wg_sys_on && ExtrasState.wg_mode === 'grid'
        icon: "swap_vert"
        label: "System monitor: grid row"
        valueLabel: ExtrasState.wg_sys_gy.toFixed(1)
        value: (ExtrasState.wg_sys_gy - 1) / (12 - 1)
        onMoved: v => ExtrasState.wg_sys_gy = 1 + v * (12 - 1)
    }

    ToggleRow {
        visible: ExtrasState.wg_sys_on
        text: "System monitor: CPU graph"
        checked: ExtrasState.wg_sys_graph
        onToggled: ExtrasState.wg_sys_graph = checked
    }

    ToggleRow {
        visible: ExtrasState.wg_sys_on
        text: "System monitor: temperature"
        checked: ExtrasState.wg_sys_temp
        onToggled: ExtrasState.wg_sys_temp = checked
    }

    ToggleRow {
        visible: ExtrasState.wg_sys_on
        text: "System monitor: network speed"
        checked: ExtrasState.wg_sys_net
        onToggled: ExtrasState.wg_sys_net = checked
    }

    ToggleRow {
        visible: true
        text: "Volume"
        subtext: "Volume slider, scroll to change, click the icon to mute"
        checked: ExtrasState.wg_vol_on
        onToggled: ExtrasState.wg_vol_on = checked
    }

    SliderRow {
        visible: ExtrasState.wg_vol_on
        icon: "layers"
        label: "Volume: layer (1 to 3 under your windows, above the wallpaper, 4 above windows, 5 above everything)"
        valueLabel: ExtrasState.wg_vol_layer.toFixed(1)
        value: (ExtrasState.wg_vol_layer - 1) / (5 - 1)
        onMoved: v => ExtrasState.wg_vol_layer = 1 + v * (5 - 1)
    }

    SliderRow {
        visible: ExtrasState.wg_vol_on
        icon: "zoom_in"
        label: "Volume: size"
        valueLabel: ExtrasState.wg_vol_scale.toFixed(2) + "x"
        value: (ExtrasState.wg_vol_scale - 0.5) / (3 - 0.5)
        onMoved: v => ExtrasState.wg_vol_scale = 0.5 + v * (3 - 0.5)
    }

    SliderRow {
        visible: ExtrasState.wg_vol_on
        icon: "rotate_right"
        label: "Volume: rotation"
        valueLabel: Math.round(ExtrasState.wg_vol_rot) + "°"
        value: (ExtrasState.wg_vol_rot - -180) / (180 - -180)
        onMoved: v => ExtrasState.wg_vol_rot = -180 + v * (180 - -180)
    }

    SliderRow {
        visible: ExtrasState.wg_vol_on
        icon: "opacity"
        label: "Volume: opacity"
        valueLabel: Math.round(ExtrasState.wg_vol_opacity * 100) + "%"
        value: (ExtrasState.wg_vol_opacity - 0.1) / (1 - 0.1)
        onMoved: v => ExtrasState.wg_vol_opacity = 0.1 + v * (1 - 0.1)
    }

    SliderRow {
        visible: ExtrasState.wg_vol_on
        icon: "width"
        label: "Volume: width"
        valueLabel: Math.round(ExtrasState.wg_vol_w) + " px"
        value: (ExtrasState.wg_vol_w - 80) / (1400 - 80)
        onMoved: v => ExtrasState.wg_vol_w = 80 + v * (1400 - 80)
    }

    SliderRow {
        visible: ExtrasState.wg_vol_on
        icon: "height"
        label: "Volume: height"
        valueLabel: Math.round(ExtrasState.wg_vol_h) + " px"
        value: (ExtrasState.wg_vol_h - 40) / (1000 - 40)
        onMoved: v => ExtrasState.wg_vol_h = 40 + v * (1000 - 40)
    }

    SliderRow {
        visible: ExtrasState.wg_vol_on
        icon: "rounded_corner"
        label: "Volume: corner rounding"
        valueLabel: Math.round(ExtrasState.wg_vol_radius) + " px"
        value: (ExtrasState.wg_vol_radius - 0) / (60 - 0)
        onMoved: v => ExtrasState.wg_vol_radius = 0 + v * (60 - 0)
    }

    ToggleRow {
        visible: ExtrasState.wg_vol_on
        text: "Volume: card behind it"
        checked: ExtrasState.wg_vol_bg
        onToggled: ExtrasState.wg_vol_bg = checked
    }

    Rectangle {
        visible: ExtrasState.wg_vol_on && ExtrasState.wg_mode === 'free'
        Layout.fillWidth: true
        implicitHeight: 190
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Volume: placement"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        Grid {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 16
            columns: 3
            spacing: 6

            Repeater {
                model: 9

                Rectangle {
                    required property int index
                    readonly property real px: (index % 3) / 2
                    readonly property real py: Math.floor(index / 3) / 2
                    readonly property bool current: Math.abs(ExtrasState.wg_vol_x - px) < 0.01 && Math.abs(ExtrasState.wg_vol_y - py) < 0.01

                    objectName: "wgvol" + index
                    width: 64
                    height: 40
                    radius: 12
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            ExtrasState.wg_vol_x = parent.px;
                            ExtrasState.wg_vol_y = parent.py;
                        }
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.wg_vol_on && ExtrasState.wg_mode === 'free'
        icon: "swap_horiz"
        label: "Volume: horizontal position"
        valueLabel: Math.round(ExtrasState.wg_vol_x * 100) + "%"
        value: (ExtrasState.wg_vol_x - 0) / (1 - 0)
        onMoved: v => ExtrasState.wg_vol_x = 0 + v * (1 - 0)
    }

    SliderRow {
        visible: ExtrasState.wg_vol_on && ExtrasState.wg_mode === 'free'
        icon: "swap_vert"
        label: "Volume: vertical position"
        valueLabel: Math.round(ExtrasState.wg_vol_y * 100) + "%"
        value: (ExtrasState.wg_vol_y - 0) / (1 - 0)
        onMoved: v => ExtrasState.wg_vol_y = 0 + v * (1 - 0)
    }

    SliderRow {
        visible: ExtrasState.wg_vol_on && ExtrasState.wg_mode === 'tile'
        icon: "format_list_numbered"
        label: "Volume: tiling position (smaller goes first)"
        valueLabel: ExtrasState.wg_vol_order.toFixed(1)
        value: (ExtrasState.wg_vol_order - 1) / (20 - 1)
        onMoved: v => ExtrasState.wg_vol_order = 1 + v * (20 - 1)
    }

    SliderRow {
        visible: ExtrasState.wg_vol_on && ExtrasState.wg_mode === 'grid'
        icon: "swap_horiz"
        label: "Volume: grid column"
        valueLabel: ExtrasState.wg_vol_gx.toFixed(1)
        value: (ExtrasState.wg_vol_gx - 1) / (12 - 1)
        onMoved: v => ExtrasState.wg_vol_gx = 1 + v * (12 - 1)
    }

    SliderRow {
        visible: ExtrasState.wg_vol_on && ExtrasState.wg_mode === 'grid'
        icon: "swap_vert"
        label: "Volume: grid row"
        valueLabel: ExtrasState.wg_vol_gy.toFixed(1)
        value: (ExtrasState.wg_vol_gy - 1) / (12 - 1)
        onMoved: v => ExtrasState.wg_vol_gy = 1 + v * (12 - 1)
    }

    ToggleRow {
        visible: ExtrasState.wg_vol_on
        text: "Volume: show the output device"
        checked: ExtrasState.wg_vol_device
        onToggled: ExtrasState.wg_vol_device = checked
    }

    ToggleRow {
        visible: true
        text: "Media player"
        subtext: "Cover, title and play controls for the active player"
        checked: ExtrasState.wg_media_on
        onToggled: ExtrasState.wg_media_on = checked
    }

    SliderRow {
        visible: ExtrasState.wg_media_on
        icon: "layers"
        label: "Media player: layer (1 to 3 under your windows, above the wallpaper, 4 above windows, 5 above everything)"
        valueLabel: ExtrasState.wg_media_layer.toFixed(1)
        value: (ExtrasState.wg_media_layer - 1) / (5 - 1)
        onMoved: v => ExtrasState.wg_media_layer = 1 + v * (5 - 1)
    }

    SliderRow {
        visible: ExtrasState.wg_media_on
        icon: "zoom_in"
        label: "Media player: size"
        valueLabel: ExtrasState.wg_media_scale.toFixed(2) + "x"
        value: (ExtrasState.wg_media_scale - 0.5) / (3 - 0.5)
        onMoved: v => ExtrasState.wg_media_scale = 0.5 + v * (3 - 0.5)
    }

    SliderRow {
        visible: ExtrasState.wg_media_on
        icon: "rotate_right"
        label: "Media player: rotation"
        valueLabel: Math.round(ExtrasState.wg_media_rot) + "°"
        value: (ExtrasState.wg_media_rot - -180) / (180 - -180)
        onMoved: v => ExtrasState.wg_media_rot = -180 + v * (180 - -180)
    }

    SliderRow {
        visible: ExtrasState.wg_media_on
        icon: "opacity"
        label: "Media player: opacity"
        valueLabel: Math.round(ExtrasState.wg_media_opacity * 100) + "%"
        value: (ExtrasState.wg_media_opacity - 0.1) / (1 - 0.1)
        onMoved: v => ExtrasState.wg_media_opacity = 0.1 + v * (1 - 0.1)
    }

    SliderRow {
        visible: ExtrasState.wg_media_on
        icon: "width"
        label: "Media player: width"
        valueLabel: Math.round(ExtrasState.wg_media_w) + " px"
        value: (ExtrasState.wg_media_w - 80) / (1400 - 80)
        onMoved: v => ExtrasState.wg_media_w = 80 + v * (1400 - 80)
    }

    SliderRow {
        visible: ExtrasState.wg_media_on
        icon: "height"
        label: "Media player: height"
        valueLabel: Math.round(ExtrasState.wg_media_h) + " px"
        value: (ExtrasState.wg_media_h - 40) / (1000 - 40)
        onMoved: v => ExtrasState.wg_media_h = 40 + v * (1000 - 40)
    }

    SliderRow {
        visible: ExtrasState.wg_media_on
        icon: "rounded_corner"
        label: "Media player: corner rounding"
        valueLabel: Math.round(ExtrasState.wg_media_radius) + " px"
        value: (ExtrasState.wg_media_radius - 0) / (60 - 0)
        onMoved: v => ExtrasState.wg_media_radius = 0 + v * (60 - 0)
    }

    ToggleRow {
        visible: ExtrasState.wg_media_on
        text: "Media player: card behind it"
        checked: ExtrasState.wg_media_bg
        onToggled: ExtrasState.wg_media_bg = checked
    }

    Rectangle {
        visible: ExtrasState.wg_media_on && ExtrasState.wg_mode === 'free'
        Layout.fillWidth: true
        implicitHeight: 190
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Media player: placement"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        Grid {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 16
            columns: 3
            spacing: 6

            Repeater {
                model: 9

                Rectangle {
                    required property int index
                    readonly property real px: (index % 3) / 2
                    readonly property real py: Math.floor(index / 3) / 2
                    readonly property bool current: Math.abs(ExtrasState.wg_media_x - px) < 0.01 && Math.abs(ExtrasState.wg_media_y - py) < 0.01

                    objectName: "wgmedia" + index
                    width: 64
                    height: 40
                    radius: 12
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            ExtrasState.wg_media_x = parent.px;
                            ExtrasState.wg_media_y = parent.py;
                        }
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.wg_media_on && ExtrasState.wg_mode === 'free'
        icon: "swap_horiz"
        label: "Media player: horizontal position"
        valueLabel: Math.round(ExtrasState.wg_media_x * 100) + "%"
        value: (ExtrasState.wg_media_x - 0) / (1 - 0)
        onMoved: v => ExtrasState.wg_media_x = 0 + v * (1 - 0)
    }

    SliderRow {
        visible: ExtrasState.wg_media_on && ExtrasState.wg_mode === 'free'
        icon: "swap_vert"
        label: "Media player: vertical position"
        valueLabel: Math.round(ExtrasState.wg_media_y * 100) + "%"
        value: (ExtrasState.wg_media_y - 0) / (1 - 0)
        onMoved: v => ExtrasState.wg_media_y = 0 + v * (1 - 0)
    }

    SliderRow {
        visible: ExtrasState.wg_media_on && ExtrasState.wg_mode === 'tile'
        icon: "format_list_numbered"
        label: "Media player: tiling position (smaller goes first)"
        valueLabel: ExtrasState.wg_media_order.toFixed(1)
        value: (ExtrasState.wg_media_order - 1) / (20 - 1)
        onMoved: v => ExtrasState.wg_media_order = 1 + v * (20 - 1)
    }

    SliderRow {
        visible: ExtrasState.wg_media_on && ExtrasState.wg_mode === 'grid'
        icon: "swap_horiz"
        label: "Media player: grid column"
        valueLabel: ExtrasState.wg_media_gx.toFixed(1)
        value: (ExtrasState.wg_media_gx - 1) / (12 - 1)
        onMoved: v => ExtrasState.wg_media_gx = 1 + v * (12 - 1)
    }

    SliderRow {
        visible: ExtrasState.wg_media_on && ExtrasState.wg_mode === 'grid'
        icon: "swap_vert"
        label: "Media player: grid row"
        valueLabel: ExtrasState.wg_media_gy.toFixed(1)
        value: (ExtrasState.wg_media_gy - 1) / (12 - 1)
        onMoved: v => ExtrasState.wg_media_gy = 1 + v * (12 - 1)
    }

    ToggleRow {
        visible: ExtrasState.wg_media_on
        text: "Media: blurred cover backdrop"
        checked: ExtrasState.wg_media_blur
        onToggled: ExtrasState.wg_media_blur = checked
    }

    ToggleRow {
        visible: ExtrasState.wg_media_on
        text: "Media: spinning vinyl cover"
        subtext: "Turns while music plays"
        checked: ExtrasState.wg_media_spin
        onToggled: ExtrasState.wg_media_spin = checked
    }

    ToggleRow {
        visible: ExtrasState.wg_media_on
        text: "Media: live bars"
        subtext: "Reacts to the sound, a little extra work for the graphics"
        checked: ExtrasState.wg_media_bars
        onToggled: ExtrasState.wg_media_bars = checked
    }

    ToggleRow {
        visible: ExtrasState.wg_media_on
        text: "Media: pulsing glow ring"
        checked: ExtrasState.wg_media_glow
        onToggled: ExtrasState.wg_media_glow = checked
    }

    ToggleRow {
        visible: true
        text: "Visualiser widget"
        subtext: "Bars, wave or circle that dance to the sound"
        checked: ExtrasState.wg_viz_on
        onToggled: ExtrasState.wg_viz_on = checked
    }

    SliderRow {
        visible: ExtrasState.wg_viz_on
        icon: "layers"
        label: "Visualiser widget: layer (1 to 3 under your windows, above the wallpaper, 4 above windows, 5 above everything)"
        valueLabel: ExtrasState.wg_viz_layer.toFixed(1)
        value: (ExtrasState.wg_viz_layer - 1) / (5 - 1)
        onMoved: v => ExtrasState.wg_viz_layer = 1 + v * (5 - 1)
    }

    SliderRow {
        visible: ExtrasState.wg_viz_on
        icon: "zoom_in"
        label: "Visualiser widget: size"
        valueLabel: ExtrasState.wg_viz_scale.toFixed(2) + "x"
        value: (ExtrasState.wg_viz_scale - 0.5) / (3 - 0.5)
        onMoved: v => ExtrasState.wg_viz_scale = 0.5 + v * (3 - 0.5)
    }

    SliderRow {
        visible: ExtrasState.wg_viz_on
        icon: "rotate_right"
        label: "Visualiser widget: rotation"
        valueLabel: Math.round(ExtrasState.wg_viz_rot) + "°"
        value: (ExtrasState.wg_viz_rot - -180) / (180 - -180)
        onMoved: v => ExtrasState.wg_viz_rot = -180 + v * (180 - -180)
    }

    SliderRow {
        visible: ExtrasState.wg_viz_on
        icon: "opacity"
        label: "Visualiser widget: opacity"
        valueLabel: Math.round(ExtrasState.wg_viz_opacity * 100) + "%"
        value: (ExtrasState.wg_viz_opacity - 0.1) / (1 - 0.1)
        onMoved: v => ExtrasState.wg_viz_opacity = 0.1 + v * (1 - 0.1)
    }

    SliderRow {
        visible: ExtrasState.wg_viz_on
        icon: "width"
        label: "Visualiser widget: width"
        valueLabel: Math.round(ExtrasState.wg_viz_w) + " px"
        value: (ExtrasState.wg_viz_w - 80) / (1400 - 80)
        onMoved: v => ExtrasState.wg_viz_w = 80 + v * (1400 - 80)
    }

    SliderRow {
        visible: ExtrasState.wg_viz_on
        icon: "height"
        label: "Visualiser widget: height"
        valueLabel: Math.round(ExtrasState.wg_viz_h) + " px"
        value: (ExtrasState.wg_viz_h - 40) / (1000 - 40)
        onMoved: v => ExtrasState.wg_viz_h = 40 + v * (1000 - 40)
    }

    SliderRow {
        visible: ExtrasState.wg_viz_on
        icon: "rounded_corner"
        label: "Visualiser widget: corner rounding"
        valueLabel: Math.round(ExtrasState.wg_viz_radius) + " px"
        value: (ExtrasState.wg_viz_radius - 0) / (60 - 0)
        onMoved: v => ExtrasState.wg_viz_radius = 0 + v * (60 - 0)
    }

    ToggleRow {
        visible: ExtrasState.wg_viz_on
        text: "Visualiser widget: card behind it"
        checked: ExtrasState.wg_viz_bg
        onToggled: ExtrasState.wg_viz_bg = checked
    }

    Rectangle {
        visible: ExtrasState.wg_viz_on && ExtrasState.wg_mode === 'free'
        Layout.fillWidth: true
        implicitHeight: 190
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Visualiser widget: placement"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        Grid {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 16
            columns: 3
            spacing: 6

            Repeater {
                model: 9

                Rectangle {
                    required property int index
                    readonly property real px: (index % 3) / 2
                    readonly property real py: Math.floor(index / 3) / 2
                    readonly property bool current: Math.abs(ExtrasState.wg_viz_x - px) < 0.01 && Math.abs(ExtrasState.wg_viz_y - py) < 0.01

                    objectName: "wgviz" + index
                    width: 64
                    height: 40
                    radius: 12
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            ExtrasState.wg_viz_x = parent.px;
                            ExtrasState.wg_viz_y = parent.py;
                        }
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.wg_viz_on && ExtrasState.wg_mode === 'free'
        icon: "swap_horiz"
        label: "Visualiser widget: horizontal position"
        valueLabel: Math.round(ExtrasState.wg_viz_x * 100) + "%"
        value: (ExtrasState.wg_viz_x - 0) / (1 - 0)
        onMoved: v => ExtrasState.wg_viz_x = 0 + v * (1 - 0)
    }

    SliderRow {
        visible: ExtrasState.wg_viz_on && ExtrasState.wg_mode === 'free'
        icon: "swap_vert"
        label: "Visualiser widget: vertical position"
        valueLabel: Math.round(ExtrasState.wg_viz_y * 100) + "%"
        value: (ExtrasState.wg_viz_y - 0) / (1 - 0)
        onMoved: v => ExtrasState.wg_viz_y = 0 + v * (1 - 0)
    }

    SliderRow {
        visible: ExtrasState.wg_viz_on && ExtrasState.wg_mode === 'tile'
        icon: "format_list_numbered"
        label: "Visualiser widget: tiling position (smaller goes first)"
        valueLabel: ExtrasState.wg_viz_order.toFixed(1)
        value: (ExtrasState.wg_viz_order - 1) / (20 - 1)
        onMoved: v => ExtrasState.wg_viz_order = 1 + v * (20 - 1)
    }

    SliderRow {
        visible: ExtrasState.wg_viz_on && ExtrasState.wg_mode === 'grid'
        icon: "swap_horiz"
        label: "Visualiser widget: grid column"
        valueLabel: ExtrasState.wg_viz_gx.toFixed(1)
        value: (ExtrasState.wg_viz_gx - 1) / (12 - 1)
        onMoved: v => ExtrasState.wg_viz_gx = 1 + v * (12 - 1)
    }

    SliderRow {
        visible: ExtrasState.wg_viz_on && ExtrasState.wg_mode === 'grid'
        icon: "swap_vert"
        label: "Visualiser widget: grid row"
        valueLabel: ExtrasState.wg_viz_gy.toFixed(1)
        value: (ExtrasState.wg_viz_gy - 1) / (12 - 1)
        onMoved: v => ExtrasState.wg_viz_gy = 1 + v * (12 - 1)
    }

    Rectangle {
        visible: ExtrasState.wg_viz_on
        Layout.fillWidth: true
        implicitHeight: 46 + flow_wg_viz_type.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Visualiser: style"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_wg_viz_type

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["bars", "Bars"], ["wave", "Wave"], ["circle", "Circle"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.wg_viz_type === modelData[0]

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
                        onClicked: ExtrasState.wg_viz_type = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.wg_viz_on
        icon: "bar_chart"
        label: "Visualiser: bar count"
        valueLabel: ExtrasState.wg_viz_bars.toFixed(1)
        value: (ExtrasState.wg_viz_bars - 8) / (120 - 8)
        onMoved: v => ExtrasState.wg_viz_bars = 8 + v * (120 - 8)
    }

    SliderRow {
        visible: ExtrasState.wg_viz_on
        icon: "graphic_eq"
        label: "Visualiser: sensitivity"
        valueLabel: ExtrasState.wg_viz_sens.toFixed(2) + "x"
        value: (ExtrasState.wg_viz_sens - 0.3) / (4 - 0.3)
        onMoved: v => ExtrasState.wg_viz_sens = 0.3 + v * (4 - 0.3)
    }

    ToggleRow {
        last: true
        visible: ExtrasState.wg_viz_on
        text: "Visualiser: mirrored"
        checked: ExtrasState.wg_viz_mirror
        onToggled: ExtrasState.wg_viz_mirror = checked
    }

    ExtrasReset {
        what: "desktop widgets"
        onConfirmed: {
            ExtrasState.wg_mode = "free";
            ExtrasState.wg_edge = false;
            ExtrasState.wg_gap = 16;
            ExtrasState.wg_gridCols = 6;
            ExtrasState.wg_gridRows = 4;
            ExtrasState.wg_gridFill = false;
            ExtrasState.wg_fxBorder = "off";
            ExtrasState.wg_fxGlow = false;
            ExtrasState.wg_fxGloss = false;
            ExtrasState.wg_fxShine = false;
            ExtrasState.wg_fxFloat = false;
            ExtrasState.wg_fxHover = true;
            ExtrasState.wg_fxTilt = false;
            ExtrasState.wg_fxTiltDeg = 12;
            ExtrasState.wg_fxIn = false;
            ExtrasState.wg_glass = false;
            ExtrasState.wg_clock_on = false;
            ExtrasState.wg_clock_layer = 1;
            ExtrasState.wg_clock_scale = 1;
            ExtrasState.wg_clock_rot = 0;
            ExtrasState.wg_clock_opacity = 1;
            ExtrasState.wg_clock_w = 340;
            ExtrasState.wg_clock_h = 150;
            ExtrasState.wg_clock_radius = 24;
            ExtrasState.wg_clock_bg = false;
            ExtrasState.wg_clock_x = 0.5;
            ExtrasState.wg_clock_y = 0.05;
            ExtrasState.wg_clock_order = 1;
            ExtrasState.wg_clock_gx = 1;
            ExtrasState.wg_clock_gy = 1;
            ExtrasState.wg_clock_mode = "both";
            ExtrasState.wg_clock_24h = true;
            ExtrasState.wg_clock_secs = false;
            ExtrasState.wg_clock_glow = false;
            ExtrasState.wg_clock_line = false;
            ExtrasState.wg_clock_lineLen = 0.6;
            ExtrasState.wg_clock_lineThick = 2;
            ExtrasState.wg_clock_lineAcc = true;
            ExtrasState.hideBuiltinClock = false;
            ExtrasState.wg_cal_on = false;
            ExtrasState.wg_cal_layer = 2;
            ExtrasState.wg_cal_scale = 1;
            ExtrasState.wg_cal_rot = 0;
            ExtrasState.wg_cal_opacity = 1;
            ExtrasState.wg_cal_w = 340;
            ExtrasState.wg_cal_h = 360;
            ExtrasState.wg_cal_radius = 24;
            ExtrasState.wg_cal_bg = true;
            ExtrasState.wg_cal_x = 0.9;
            ExtrasState.wg_cal_y = 0.1;
            ExtrasState.wg_cal_order = 2;
            ExtrasState.wg_cal_gx = 5;
            ExtrasState.wg_cal_gy = 1;
            ExtrasState.wg_cal_monday = false;
            ExtrasState.wg_cal_weeks = false;
            ExtrasState.wg_cal_weekend = true;
            ExtrasState.wg_gif_on = false;
            ExtrasState.wg_gif_layer = 3;
            ExtrasState.wg_gif_scale = 1;
            ExtrasState.wg_gif_rot = 0;
            ExtrasState.wg_gif_opacity = 1;
            ExtrasState.wg_gif_w = 260;
            ExtrasState.wg_gif_h = 260;
            ExtrasState.wg_gif_bg = false;
            ExtrasState.wg_gif_x = 0.1;
            ExtrasState.wg_gif_y = 0.9;
            ExtrasState.wg_gif_order = 3;
            ExtrasState.wg_gif_gx = 1;
            ExtrasState.wg_gif_gy = 3;
            ExtrasState.wg_gif_radius = 24;
            ExtrasState.wg_gif_border = 0;
            ExtrasState.wg_gif_glow = false;
            ExtrasState.wg_gif_fit = "crop";
            ExtrasState.wg_gif_path = "";
            ExtrasState.wg_sys_on = false;
            ExtrasState.wg_sys_layer = 4;
            ExtrasState.wg_sys_scale = 1;
            ExtrasState.wg_sys_rot = 0;
            ExtrasState.wg_sys_opacity = 1;
            ExtrasState.wg_sys_w = 400;
            ExtrasState.wg_sys_h = 270;
            ExtrasState.wg_sys_radius = 24;
            ExtrasState.wg_sys_bg = true;
            ExtrasState.wg_sys_x = 0.1;
            ExtrasState.wg_sys_y = 0.1;
            ExtrasState.wg_sys_order = 4;
            ExtrasState.wg_sys_gx = 3;
            ExtrasState.wg_sys_gy = 1;
            ExtrasState.wg_sys_graph = true;
            ExtrasState.wg_sys_temp = true;
            ExtrasState.wg_sys_net = true;
            ExtrasState.wg_vol_on = false;
            ExtrasState.wg_vol_layer = 5;
            ExtrasState.wg_vol_scale = 1;
            ExtrasState.wg_vol_rot = 0;
            ExtrasState.wg_vol_opacity = 1;
            ExtrasState.wg_vol_w = 340;
            ExtrasState.wg_vol_h = 120;
            ExtrasState.wg_vol_radius = 24;
            ExtrasState.wg_vol_bg = true;
            ExtrasState.wg_vol_x = 0.5;
            ExtrasState.wg_vol_y = 0.5;
            ExtrasState.wg_vol_order = 5;
            ExtrasState.wg_vol_gx = 3;
            ExtrasState.wg_vol_gy = 4;
            ExtrasState.wg_vol_device = true;
            ExtrasState.wg_media_on = false;
            ExtrasState.wg_media_layer = 5;
            ExtrasState.wg_media_scale = 1;
            ExtrasState.wg_media_rot = 0;
            ExtrasState.wg_media_opacity = 1;
            ExtrasState.wg_media_w = 560;
            ExtrasState.wg_media_h = 230;
            ExtrasState.wg_media_radius = 24;
            ExtrasState.wg_media_bg = true;
            ExtrasState.wg_media_x = 0.5;
            ExtrasState.wg_media_y = 0.9;
            ExtrasState.wg_media_order = 6;
            ExtrasState.wg_media_gx = 4;
            ExtrasState.wg_media_gy = 4;
            ExtrasState.wg_media_blur = true;
            ExtrasState.wg_media_spin = true;
            ExtrasState.wg_media_bars = true;
            ExtrasState.wg_media_glow = true;
            ExtrasState.wg_viz_on = false;
            ExtrasState.wg_viz_layer = 3;
            ExtrasState.wg_viz_scale = 1;
            ExtrasState.wg_viz_rot = 0;
            ExtrasState.wg_viz_opacity = 1;
            ExtrasState.wg_viz_w = 420;
            ExtrasState.wg_viz_h = 160;
            ExtrasState.wg_viz_radius = 24;
            ExtrasState.wg_viz_bg = true;
            ExtrasState.wg_viz_x = 0.9;
            ExtrasState.wg_viz_y = 0.9;
            ExtrasState.wg_viz_order = 7;
            ExtrasState.wg_viz_gx = 1;
            ExtrasState.wg_viz_gy = 4;
            ExtrasState.wg_viz_type = "bars";
            ExtrasState.wg_viz_bars = 40;
            ExtrasState.wg_viz_sens = 1.3;
            ExtrasState.wg_viz_mirror = false;
        }
    }

    SectionHeader {
        text: "Widget font and colours"
    }

    Rectangle {
        visible: true
        Layout.fillWidth: true
        implicitHeight: 46 + flow_wgFont.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Widget font"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_wgFont

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["default", "Default"], ["rubik", "Rubik"], ["orbitron", "Orbitron (futuristic)"], ["pacifico", "Pacifico (handwritten)"], ["bebas", "Bebas Neue (tall caps)"], ["space", "Space Grotesk"], ["caveat", "Caveat (marker)"], ["mono", "JetBrains Mono"], ["google", "Another Google font"], ["custom", "My own font"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.wgFont === modelData[0]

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
                        onClicked: ExtrasState.wgFont = opt.modelData[0]
                    }
                }
            }
        }
    }

    ToggleRow {
        visible: true
        text: "ALL CAPS"
        subtext: "Every widget's text in capital letters"
        checked: ExtrasState.wgCaps
        onToggled: ExtrasState.wgCaps = checked
    }

    Rectangle {
        visible: true
        Layout.fillWidth: true
        implicitHeight: 46 + flow_wgText.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Text colour"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_wgText

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["theme", "Theme"], ["primary", "Primary"], ["secondary", "Secondary"], ["tertiary", "Tertiary"], ["white", "White"], ["black", "Black"], ["custom", "Custom hex"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.wgText === modelData[0]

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
                        onClicked: ExtrasState.wgText = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: true
        Layout.fillWidth: true
        implicitHeight: 46 + flow_wgAccent.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Accent colour (date, today, gauges, volume bar, play button)"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_wgAccent

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["primary", "Primary"], ["secondary", "Secondary"], ["tertiary", "Tertiary"], ["white", "White"], ["black", "Black"], ["custom", "Custom hex"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.wgAccent === modelData[0]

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
                        onClicked: ExtrasState.wgAccent = opt.modelData[0]
                    }
                }
            }
        }
    }

    TextFieldRow {
        visible: ExtrasState.wgFont === 'google'
        first: true
        label: "Google font name"
        subtext: "Any family from fonts.google.com, for example Pacifico or Space Grotesk. It downloads once, so it needs internet"
        value: ExtrasState.wgGoogle
        onEditingFinished: v => ExtrasState.wgGoogle = v
    }

    TextFieldRow {
        visible: ExtrasState.wgFont === 'custom'
        label: "Font file"
        subtext: "Full path to a .ttf or .otf file. Leave empty to use an installed font by its name below"
        value: ExtrasState.wgFontFile
        onEditingFinished: v => ExtrasState.wgFontFile = v
    }

    TextFieldRow {
        visible: ExtrasState.wgFont === 'custom' && ExtrasState.wgFontFile === ''
        label: "Installed font name"
        subtext: "The family name as fc-list shows it"
        value: ExtrasState.wgFontName
        onEditingFinished: v => ExtrasState.wgFontName = v
    }

    TextFieldRow {
        visible: ExtrasState.wgText === 'custom'
        label: "Text colour (hex)"
        subtext: "For example #ffffff"
        value: ExtrasState.wgTextHex
        onEditingFinished: v => ExtrasState.wgTextHex = v
    }

    TextFieldRow {
        visible: ExtrasState.wgAccent === 'custom'
        last: true
        label: "Accent colour (hex)"
        subtext: "For example #ff8800"
        value: ExtrasState.wgAccentHex
        onEditingFinished: v => ExtrasState.wgAccentHex = v
    }

    ExtrasReset {
        what: "widget font and colours"
        onConfirmed: {
            ExtrasState.wgCaps = false;
            ExtrasState.wgFont = "default";
            ExtrasState.wgGoogle = "";
            ExtrasState.wgFontFile = "";
            ExtrasState.wgFontName = "";
            ExtrasState.wgText = "theme";
            ExtrasState.wgTextHex = "#ffffff";
            ExtrasState.wgAccent = "primary";
            ExtrasState.wgAccentHex = "#ff8800";
        }
    }
    }
}
