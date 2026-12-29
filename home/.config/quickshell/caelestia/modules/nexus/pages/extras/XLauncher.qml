import QtQuick
import Quickshell
import Quickshell.Io
import QtQuick.Layouts
import Caelestia.Config
import qs.services
import qs.modules.nexus.common

PageBase {
    id: page

    title: "New launcher"
    isSubPage: true

    ColumnLayout {
        id: root

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: page.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

    SectionHeader {
        text: "Launcher"
    }

    PlacementRow {
        title: "Caelestia launcher placement (the original one, not launcher2)"
        options: [["left", "Left"], ["right", "Right"], ["top-left", "Top left"], ["top", "Top"], ["top-right", "Top right"], ["bottom-left", "Bottom left"], ["bottom", "Bottom"], ["bottom-right", "Bottom right"]]
        value: ExtrasState.caelPos
        onPicked: v => ExtrasState.caelPos = v
    }

    ToggleRow {
        visible: ExtrasState.launcherNew
        text: "List most used app at the top"
        subtext: "Every app you launch moves up the list, the more you launch it the higher it goes (new launcher)"
        checked: ExtrasState.launcherMostUsed
        onToggled: ExtrasState.launcherMostUsed = checked
    }

    RowButton {
        visible: ExtrasState.launcherNew && ExtrasState.launcherMostUsed
        icon: "restart_alt"
        text: "Forget how often I launched apps"
        onClicked: ExtrasState.appUses = "{}"
    }

    ToggleRow {
        text: "New launcher"
        subtext: "Search, filters, favourites, running windows and a command runner. Open it with: caelestia shell launcher2 toggle"
        checked: ExtrasState.launcherNew
        onToggled: ExtrasState.launcherNew = checked
    }

    ToggleRow {
        visible: ExtrasState.launcherNew
        text: "Keep Caelestia's original launcher"
        subtext: "Off: the usual launcher shortcut opens the new one instead"
        checked: ExtrasState.launcherOriginal
        onToggled: ExtrasState.launcherOriginal = checked
    }

    Rectangle {
        visible: ExtrasState.launcherNew
        Layout.fillWidth: true
        implicitHeight: 46 + flow_launcherPos.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "New launcher placement"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_launcherPos

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["center", "Center"], ["top", "Top"], ["bottom", "Bottom"], ["left", "Left"], ["right", "Right"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.launcherPos === modelData[0]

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
                        onClicked: ExtrasState.launcherPos = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.launcherNew
        Layout.fillWidth: true
        implicitHeight: 46 + flow_launcherStart.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Starts on"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_launcherStart

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["all", "All apps"], ["fav", "Favourites"], ["running", "Running windows"], ["run", "Run command"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.launcherStart === modelData[0]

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
                        onClicked: ExtrasState.launcherStart = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.launcherNew
        icon: "width"
        label: "Width"
        valueLabel: Math.round(ExtrasState.launcherWidth) + " px"
        value: (ExtrasState.launcherWidth - 420) / (900 - 420)
        onMoved: v => ExtrasState.launcherWidth = 420 + v * (900 - 420)
    }

    Rectangle {
        visible: ExtrasState.launcherNew
        Layout.fillWidth: true
        implicitHeight: 46 + flow_launcherView.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "App view"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_launcherView

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["list", "List"], ["grid", "Grid"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.launcherView === modelData[0]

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
                        onClicked: ExtrasState.launcherView = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.launcherNew
        icon: "apps"
        label: "Icon size"
        valueLabel: Math.round(ExtrasState.launcherIcon) + " px"
        value: (ExtrasState.launcherIcon - 24) / (80 - 24)
        onMoved: v => ExtrasState.launcherIcon = 24 + v * (80 - 24)
    }

    SliderRow {
        visible: ExtrasState.launcherNew
        icon: "zoom_in"
        label: "Icon magnify on hover"
        valueLabel: ExtrasState.launcherMagnify.toFixed(2) + "x"
        value: (ExtrasState.launcherMagnify - 1) / (2.4 - 1)
        onMoved: v => ExtrasState.launcherMagnify = 1 + v * (2.4 - 1)
    }

    ToggleRow {
        visible: ExtrasState.launcherNew
        text: "Filter bar"
        subtext: "The row of filters under the search bar"
        checked: ExtrasState.launcherChips
        onToggled: ExtrasState.launcherChips = checked
    }

    ToggleRow {
        visible: ExtrasState.launcherNew && ExtrasState.launcherChips
        text: "Category filters"
        subtext: "Internet, Media, Develop, Games and System next to All, Favourites, Running and Run"
        checked: ExtrasState.launcherCats
        onToggled: ExtrasState.launcherCats = checked
    }

    ToggleRow {
        visible: ExtrasState.launcherNew
        text: "Block root commands"
        subtext: "The command runner refuses sudo, su, doas, pkexec and anything with root in it"
        checked: ExtrasState.launcherBlockRoot
        onToggled: ExtrasState.launcherBlockRoot = checked
    }

    ExtrasReset {
        what: "launcher"
        onConfirmed: {
            ExtrasState.caelPos = "bottom";
            ExtrasState.appUses = "{}";
            ExtrasState.launcherMostUsed = false;
            ExtrasState.launcherNew = true;
            ExtrasState.launcherOriginal = true;
            ExtrasState.launcherPos = "center";
            ExtrasState.launcherStart = "all";
            ExtrasState.launcherWidth = 600;
            ExtrasState.launcherView = "list";
            ExtrasState.launcherIcon = 40;
            ExtrasState.launcherMagnify = 1.5;
            ExtrasState.launcherChips = true;
            ExtrasState.launcherCats = true;
            ExtrasState.launcherBlockRoot = true;
            ExtrasState.favApps = "[]";
        }
    }

    SectionHeader {
        text: "Launcher style"
    }

    Rectangle {
        visible: ExtrasState.launcherNew
        Layout.fillWidth: true
        implicitHeight: 46 + flow_launcherColor.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Accent colour"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_launcherColor

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["primary", "Primary"], ["secondary", "Secondary"], ["tertiary", "Tertiary"], ["rainbow", "Rainbow"], ["custom", "Custom"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.launcherColor === modelData[0]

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
                        onClicked: ExtrasState.launcherColor = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.launcherNew && ExtrasState.launcherColor === "custom"
        icon: "palette"
        label: "Custom colour"
        valueLabel: Math.round(ExtrasState.launcherHue * 100) + "%"
        value: (ExtrasState.launcherHue - 0) / (1 - 0)
        onMoved: v => ExtrasState.launcherHue = 0 + v * (1 - 0)
    }

    SliderRow {
        visible: ExtrasState.launcherNew
        icon: "opacity"
        label: "Card opacity"
        valueLabel: Math.round(ExtrasState.launcherOpacity * 100) + "%"
        value: (ExtrasState.launcherOpacity - 0.3) / (1 - 0.3)
        onMoved: v => ExtrasState.launcherOpacity = 0.3 + v * (1 - 0.3)
    }

    SliderRow {
        visible: ExtrasState.launcherNew
        icon: "rounded_corner"
        label: "Card rounding"
        valueLabel: Math.round(ExtrasState.launcherRadius) + " px"
        value: (ExtrasState.launcherRadius - 6) / (56 - 6)
        onMoved: v => ExtrasState.launcherRadius = 6 + v * (56 - 6)
    }

    Rectangle {
        visible: ExtrasState.launcherNew
        Layout.fillWidth: true
        implicitHeight: 46 + flow_launcherAnim.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Opening animation"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_launcherAnim

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["fluid", "Fluid"], ["popin", "Pop in"], ["glitch", "Glitch"], ["fade", "Fade"], ["collapse", "Collapse"], ["slide", "Slide"], ["explode", "Explode"], ["none", "None"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.launcherAnim === modelData[0]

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
                        onClicked: ExtrasState.launcherAnim = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.launcherNew && ExtrasState.launcherAnim !== "none"
        Layout.fillWidth: true
        implicitHeight: 46 + flow_launcherAnimOut.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Closing animation"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_launcherAnimOut

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["same", "Same as opening, backwards"], ["fluid", "Fluid"], ["popin", "Pop in"], ["glitch", "Glitch"], ["fade", "Fade"], ["collapse", "Collapse"], ["slide", "Slide"], ["explode", "Explode"], ["none", "None"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.launcherAnimOut === modelData[0]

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
                        onClicked: ExtrasState.launcherAnimOut = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.launcherNew && ExtrasState.launcherAnim !== "none"
        icon: "timer"
        label: "Animation length"
        valueLabel: Math.round(ExtrasState.launcherAnimMs) + " ms"
        value: (ExtrasState.launcherAnimMs - 80) / (1200 - 80)
        onMoved: v => ExtrasState.launcherAnimMs = 80 + v * (1200 - 80)
    }

    Rectangle {
        visible: ExtrasState.launcherNew
        Layout.fillWidth: true
        implicitHeight: 46 + flow_launcherOutline.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Outline"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_launcherOutline

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["off", "Off"], ["aurora", "Aurora"], ["glow", "Glow"], ["wave", "Wave"], ["bars", "Bars"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.launcherOutline === modelData[0]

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
                        onClicked: ExtrasState.launcherOutline = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.launcherNew && ExtrasState.launcherOutline !== "off"
        icon: "line_weight"
        label: "Outline thickness"
        valueLabel: Math.round(ExtrasState.launcherOutlineSize) + " px"
        value: (ExtrasState.launcherOutlineSize - 1) / (10 - 1)
        onMoved: v => ExtrasState.launcherOutlineSize = 1 + v * (10 - 1)
    }

    ToggleRow {
        visible: ExtrasState.launcherNew
        text: "3D mode"
        subtext: "The launcher tilts towards your cursor"
        checked: ExtrasState.launcher3d
        onToggled: ExtrasState.launcher3d = checked
    }

    SliderRow {
        visible: ExtrasState.launcherNew && ExtrasState.launcher3d
        icon: "3d_rotation"
        label: "Tilt"
        valueLabel: Math.round(ExtrasState.launcher3dTilt) + "°"
        value: (ExtrasState.launcher3dTilt - 3) / (30 - 3)
        onMoved: v => ExtrasState.launcher3dTilt = 3 + v * (30 - 3)
    }

    ToggleRow {
        visible: ExtrasState.launcherNew
        text: "Wallpaper background"
        subtext: "Your wallpaper fills the screen behind the launcher"
        checked: ExtrasState.launcherWall
        onToggled: ExtrasState.launcherWall = checked
    }

    SliderRow {
        visible: ExtrasState.launcherNew && ExtrasState.launcherWall
        icon: "blur_on"
        label: "Wallpaper blur"
        valueLabel: Math.round(ExtrasState.launcherWallBlur * 100) + "%"
        value: (ExtrasState.launcherWallBlur - 0) / (1 - 0)
        onMoved: v => ExtrasState.launcherWallBlur = 0 + v * (1 - 0)
    }

    SliderRow {
        visible: ExtrasState.launcherNew && ExtrasState.launcherWall
        icon: "contrast"
        label: "Wallpaper dimming"
        valueLabel: Math.round(ExtrasState.launcherWallDim * 100) + "%"
        value: (ExtrasState.launcherWallDim - 0) / (0.8 - 0)
        onMoved: v => ExtrasState.launcherWallDim = 0 + v * (0.8 - 0)
    }

    ToggleRow {
        visible: ExtrasState.launcherNew
        text: "Wallpaper glow with the music"
        subtext: "The background brightens and glows on every beat"
        checked: ExtrasState.launcherWallGlow
        onToggled: ExtrasState.launcherWallGlow = checked
    }

    ToggleRow {
        visible: ExtrasState.launcherNew
        text: "Text glow with the music"
        subtext: "The launcher's text and icons glow on every beat"
        checked: ExtrasState.launcherTextGlow
        onToggled: ExtrasState.launcherTextGlow = checked
    }

    ToggleRow {
        visible: ExtrasState.launcherNew
        text: "Screen zoom with the music"
        subtext: "The background zooms in on every beat"
        checked: ExtrasState.launcherZoom
        onToggled: ExtrasState.launcherZoom = checked
    }

    ToggleRow {
        visible: ExtrasState.launcherNew && ExtrasState.launcherZoom
        text: "Zoom only when there is a beat"
        subtext: "Off: follows the loudness. On: a quick punch on each beat"
        checked: ExtrasState.launcherZoomBeat
        onToggled: ExtrasState.launcherZoomBeat = checked
    }

    SliderRow {
        visible: ExtrasState.launcherNew
        icon: "opacity"
        label: "Search bar opacity"
        valueLabel: Math.round(ExtrasState.launcherSearchOp * 100) + "%"
        value: (ExtrasState.launcherSearchOp - 0) / (1 - 0)
        onMoved: v => ExtrasState.launcherSearchOp = 0 + v * (1 - 0)
    }

    ToggleRow {
        visible: ExtrasState.launcherNew
        text: "Animated selector"
        subtext: "The highlight glides from item to item"
        checked: ExtrasState.launcherSelAnim
        onToggled: ExtrasState.launcherSelAnim = checked
    }

    SliderRow {
        visible: ExtrasState.launcherNew && ExtrasState.launcherSelAnim
        icon: "timer"
        label: "Selector glide time"
        valueLabel: Math.round(ExtrasState.launcherSelMs) + " ms"
        value: (ExtrasState.launcherSelMs - 40) / (600 - 40)
        onMoved: v => ExtrasState.launcherSelMs = 40 + v * (600 - 40)
    }

    ToggleRow {
        visible: ExtrasState.launcherNew
        text: "Jump to the top after the last item"
        subtext: "Off: pressing Down on the last item stays there"
        checked: ExtrasState.launcherWrap
        onToggled: ExtrasState.launcherWrap = checked
    }

    SliderRow {
        visible: ExtrasState.launcherNew && ExtrasState.launcherZoom
        icon: "tune"
        label: "Beat sensitivity"
        valueLabel: ExtrasState.launcherZoomSens.toFixed(2) + "x"
        value: (ExtrasState.launcherZoomSens - 0.3) / (3 - 0.3)
        onMoved: v => ExtrasState.launcherZoomSens = 0.3 + v * (3 - 0.3)
    }

    SliderRow {
        visible: ExtrasState.launcherNew && ExtrasState.launcherZoom
        icon: "zoom_in_map"
        label: "Zoom amount"
        valueLabel: Math.round(ExtrasState.launcherZoomAmt * 100) + "%"
        value: (ExtrasState.launcherZoomAmt - 0.01) / (0.2 - 0.01)
        onMoved: v => ExtrasState.launcherZoomAmt = 0.01 + v * (0.2 - 0.01)
    }

    ToggleRow {
        visible: ExtrasState.launcherNew
        text: "Lyrics in the background"
        subtext: "The current lyric line shows faintly behind the apps"
        checked: ExtrasState.launcherLyrics
        onToggled: ExtrasState.launcherLyrics = checked
    }

    ToggleRow {
        visible: ExtrasState.launcherNew
        text: "Visualiser in the background"
        subtext: "A music visualiser behind the apps inside the card"
        checked: ExtrasState.launcherViz
        onToggled: ExtrasState.launcherViz = checked
    }

    Rectangle {
        visible: ExtrasState.launcherNew && ExtrasState.launcherViz
        Layout.fillWidth: true
        implicitHeight: 46 + flow_launcherVizType.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Visualiser type"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_launcherVizType

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["bars", "Bars"], ["wave", "Wave"], ["glow", "Glow"], ["aurora", "Aurora"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.launcherVizType === modelData[0]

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
                        onClicked: ExtrasState.launcherVizType = opt.modelData[0]
                    }
                }
            }
        }
    }

    ToggleRow {
        visible: ExtrasState.launcherNew && (ExtrasState.launcherOutline === "aurora" || (ExtrasState.launcherViz && ExtrasState.launcherVizType === "aurora"))
        text: "GPU real aurora"
        subtext: "A real aurora: moving curtains and rays drawn on the graphics card, for the aurora outline and the aurora visualiser"
        checked: ExtrasState.launcherAuroraGpu
        onToggled: ExtrasState.launcherAuroraGpu = checked
    }

    ToggleRow {
        visible: ExtrasState.launcherNew
        text: "Disable backdrop shadow"
        subtext: "No dark dimming of the screen behind the launcher"
        checked: ExtrasState.launcherNoShadow
        onToggled: ExtrasState.launcherNoShadow = checked
    }

    ToggleRow {
        visible: ExtrasState.launcherNew
        text: "Liquid glass"
        subtext: "The card becomes glass that bends and frosts whatever is behind it"
        checked: ExtrasState.launcherGlass
        onToggled: ExtrasState.launcherGlass = checked
    }

    Rectangle {
        visible: ExtrasState.launcherNew && ExtrasState.launcherGlass
        Layout.fillWidth: true
        implicitHeight: 46 + flow_launcherGlassSource.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Glass shows"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_launcherGlassSource

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["screen", "What is behind the launcher"], ["wallpaper", "Your wallpaper"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.launcherGlassSource === modelData[0]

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
                        onClicked: ExtrasState.launcherGlassSource = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.launcherNew && ExtrasState.launcherGlass
        icon: "lens_blur"
        label: "Glass refraction"
        valueLabel: Math.round(ExtrasState.launcherGlassRefract) + " px"
        value: (ExtrasState.launcherGlassRefract - 0) / (60 - 0)
        onMoved: v => ExtrasState.launcherGlassRefract = 0 + v * (60 - 0)
    }

    SliderRow {
        visible: ExtrasState.launcherNew && ExtrasState.launcherGlass
        icon: "blur_on"
        label: "Glass frost"
        valueLabel: Math.round(ExtrasState.launcherGlassFrost * 100) + "%"
        value: (ExtrasState.launcherGlassFrost - 0) / (1 - 0)
        onMoved: v => ExtrasState.launcherGlassFrost = 0 + v * (1 - 0)
    }

    SliderRow {
        visible: ExtrasState.launcherNew && ExtrasState.launcherGlass
        icon: "format_color_fill"
        label: "Glass tint"
        valueLabel: Math.round(ExtrasState.launcherGlassTint * 100) + "%"
        value: (ExtrasState.launcherGlassTint - 0) / (0.8 - 0)
        onMoved: v => ExtrasState.launcherGlassTint = 0 + v * (0.8 - 0)
    }

    ToggleRow {
        visible: ExtrasState.launcherNew
        text: "Add Wallpaper picker"
        subtext: "A Wallpapers filter in the new launcher with a thumbnail for every picture and video (videos get theirs from ffmpeg)"
        checked: ExtrasState.wpPicker
        onToggled: ExtrasState.wpPicker = checked
    }

    Rectangle {
        visible: ExtrasState.launcherNew && ExtrasState.wpPicker
        Layout.fillWidth: true
        implicitHeight: 46 + flow_wpMode.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Wallpaper mode"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_wpMode

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["static", "Static: a still picture"], ["live", "Live: the video keeps playing"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.wpMode === modelData[0]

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
                        onClicked: ExtrasState.wpMode = opt.modelData[0]
                    }
                }
            }
        }
    }

    ToggleRow {
        visible: ExtrasState.launcherNew && ExtrasState.wpPicker
        text: "Show wallpaper names"
        subtext: "The file name under every thumbnail. Off gives pictures only"
        checked: ExtrasState.wpNames
        onToggled: ExtrasState.wpNames = checked
    }

    SliderRow {
        visible: ExtrasState.launcherNew && ExtrasState.wpPicker
        icon: "photo_size_select_large"
        label: "Thumbnail size"
        valueLabel: Math.round(ExtrasState.wpThumb) + " px"
        value: (ExtrasState.wpThumb - 100) / (300 - 100)
        onMoved: v => ExtrasState.wpThumb = 100 + v * (300 - 100)
    }

    ToggleRow {
        visible: ExtrasState.launcherNew && ExtrasState.wpPicker
        text: "Bring it back on login"
        subtext: "Writes ~/startup.sh (replacing it) so the wallpaper you pick is restored when you log in"
        checked: ExtrasState.wpStartup
        onToggled: ExtrasState.wpStartup = checked
    }

    TextFieldRow {
        visible: ExtrasState.launcherNew && ExtrasState.wpPicker
        first: true
        last: true
        label: "Wallpaper folder"
        subtext: "Empty means ~/Pictures"
        value: ExtrasState.wpDir
        onEditingFinished: v => ExtrasState.wpDir = v
    }

    ExtrasReset {
        what: "launcher style"
        onConfirmed: {
            ExtrasState.launcherColor = "primary";
            ExtrasState.launcherHue = 0.75;
            ExtrasState.launcherOpacity = 0.92;
            ExtrasState.launcherRadius = 28;
            ExtrasState.launcherAnim = "popin";
            ExtrasState.launcherAnimOut = "same";
            ExtrasState.launcherAnimMs = 320;
            ExtrasState.launcherOutline = "off";
            ExtrasState.launcherOutlineSize = 3;
            ExtrasState.launcher3d = false;
            ExtrasState.launcher3dTilt = 12;
            ExtrasState.launcherWall = false;
            ExtrasState.launcherWallBlur = 0.3;
            ExtrasState.launcherWallDim = 0.15;
            ExtrasState.launcherWallGlow = false;
            ExtrasState.launcherTextGlow = false;
            ExtrasState.launcherZoom = false;
            ExtrasState.launcherZoomBeat = false;
            ExtrasState.launcherSearchOp = 1;
            ExtrasState.launcherSelAnim = true;
            ExtrasState.launcherSelMs = 180;
            ExtrasState.launcherWrap = false;
            ExtrasState.launcherZoomSens = 1;
            ExtrasState.launcherZoomAmt = 0.06;
            ExtrasState.launcherLyrics = false;
            ExtrasState.launcherViz = false;
            ExtrasState.launcherVizType = "bars";
            ExtrasState.launcherAuroraGpu = true;
            ExtrasState.launcherNoShadow = false;
            ExtrasState.launcherGlass = false;
            ExtrasState.launcherGlassSource = "screen";
            ExtrasState.launcherGlassRefract = 26;
            ExtrasState.launcherGlassFrost = 0.35;
            ExtrasState.launcherGlassTint = 0.22;
            ExtrasState.wpPicker = false;
            ExtrasState.wpMode = "live";
            ExtrasState.wpNames = true;
            ExtrasState.wpThumb = 170;
            ExtrasState.wpStartup = false;
            ExtrasState.wpDir = "";
        }
    }
    }
}
