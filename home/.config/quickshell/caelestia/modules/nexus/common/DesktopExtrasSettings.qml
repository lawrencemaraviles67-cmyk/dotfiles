import QtQuick
import Quickshell
import Quickshell.Io
import QtQuick.Layouts
import Caelestia.Config
import qs.services
import qs.modules.nexus.common

ColumnLayout {
    id: root

    Layout.fillWidth: true
    spacing: Tokens.spacing.extraSmall / 2

    SectionHeader {
        text: "Parallax"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.parallax
        text: "Parallax mode"
        subtext: "The video wallpaper slides as you switch workspaces"
        checked: ExtrasState.parallax
        onToggled: ExtrasState.parallax = checked
    }

    ToggleRow {
        visible: ExtrasState.parallax
        text: "Parallax on still wallpapers"
        subtext: "Pictures zoom, slide between workspaces and drift with the cursor, just like the video wallpaper"
        checked: ExtrasState.parallaxStatic
        onToggled: ExtrasState.parallaxStatic = checked
    }

    ToggleRow {
        visible: true
        text: "Wallpaper glow"
        subtext: "A soft bloom off the wallpaper picture (still wallpapers; videos play outside the shell)"
        checked: ExtrasState.wallGlow
        onToggled: ExtrasState.wallGlow = checked
    }

    SliderRow {
        visible: ExtrasState.wallGlow
        icon: "light_mode"
        label: "Glow strength"
        valueLabel: Math.round(ExtrasState.wallGlowAmt * 100) + "%"
        value: (ExtrasState.wallGlowAmt - 0.05) / (1 - 0.05)
        onMoved: v => ExtrasState.wallGlowAmt = 0.05 + v * (1 - 0.05)
    }

    SliderRow {
        visible: ExtrasState.wallGlow
        icon: "blur_on"
        label: "Glow softness"
        valueLabel: Math.round(ExtrasState.wallGlowSize * 100) + "%"
        value: (ExtrasState.wallGlowSize - 0.2) / (1 - 0.2)
        onMoved: v => ExtrasState.wallGlowSize = 0.2 + v * (1 - 0.2)
    }

    ToggleRow {
        visible: ExtrasState.wallGlow
        text: "Glow pulses with the music"
        checked: ExtrasState.wallGlowMusic
        onToggled: ExtrasState.wallGlowMusic = checked
    }

    ToggleRow {
        visible: ExtrasState.parallax
        text: "Follow cursor"
        subtext: "Submode: the wallpaper also drifts with your mouse"
        checked: ExtrasState.followCursor
        onToggled: ExtrasState.followCursor = checked
    }

    SliderRow {
        visible: ExtrasState.parallax && ExtrasState.followCursor
        icon: "arrow_selector_tool"
        label: "Cursor strength"
        valueLabel: Math.round(ExtrasState.cursorShare * 100) + "%"
        value: (ExtrasState.cursorShare - 0.05) / (0.9 - 0.05)
        onMoved: v => ExtrasState.cursorShare = 0.05 + v * (0.9 - 0.05)
    }

    SliderRow {
        visible: ExtrasState.parallax && ExtrasState.followCursor
        icon: "animation"
        label: "Cursor responsiveness"
        valueLabel: ExtrasState.cursorSmooth.toFixed(1)
        value: (ExtrasState.cursorSmooth - 0.5) / (15 - 0.5)
        onMoved: v => ExtrasState.cursorSmooth = 0.5 + v * (15 - 0.5)
    }

    SliderRow {
        visible: ExtrasState.parallax
        icon: "zoom_in"
        label: "Zoom"
        valueLabel: ExtrasState.zoom.toFixed(2) + "x"
        value: (ExtrasState.zoom - 1.02) / (1.6 - 1.02)
        onMoved: v => ExtrasState.zoom = 1.02 + v * (1.6 - 1.02)
    }

    ToggleRow {
        visible: true
        text: "Zoom visualiser"
        subtext: "The wallpaper and everything drawn on it zooms in and out with the bass of your music"
        checked: ExtrasState.zoomViz
        onToggled: ExtrasState.zoomViz = checked
    }

    SliderRow {
        visible: ExtrasState.zoomViz
        icon: "zoom_in_map"
        label: "Zoom visualiser: strength"
        valueLabel: Math.round(ExtrasState.zoomVizAmt * 100) + "%"
        value: (ExtrasState.zoomVizAmt - 0.01) / (0.3 - 0.01)
        onMoved: v => ExtrasState.zoomVizAmt = 0.01 + v * (0.3 - 0.01)
    }

    SliderRow {
        visible: ExtrasState.zoomViz
        icon: "graphic_eq"
        label: "Zoom visualiser: sensitivity"
        valueLabel: ExtrasState.zoomVizSens.toFixed(2) + "x"
        value: (ExtrasState.zoomVizSens - 0.3) / (3 - 0.3)
        onMoved: v => ExtrasState.zoomVizSens = 0.3 + v * (3 - 0.3)
    }

    ToggleRow {
        visible: true
        text: "Live wallpaper glow visualiser"
        subtext: "A video wallpaper brightens and its colours glow with the bass, like the parallax does (it works through the video wallpaper player)"
        checked: ExtrasState.vidGlow
        onToggled: ExtrasState.vidGlow = checked
    }

    Rectangle {
        visible: ExtrasState.vidGlow
        Layout.fillWidth: true
        implicitHeight: 46 + flow_vidGlowMode.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Glow style"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_vidGlowMode

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["both", "Brightness and colour"], ["bright", "Brightness"], ["sat", "Colour"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.vidGlowMode === modelData[0]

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
                        onClicked: ExtrasState.vidGlowMode = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.vidGlow
        icon: "light_mode"
        label: "Live wallpaper glow strength"
        valueLabel: Math.round(ExtrasState.vidGlowAmt * 100) + "%"
        value: (ExtrasState.vidGlowAmt - 0.1) / (1 - 0.1)
        onMoved: v => ExtrasState.vidGlowAmt = 0.1 + v * (1 - 0.1)
    }

    SliderRow {
        visible: ExtrasState.vidGlow
        icon: "graphic_eq"
        label: "Live wallpaper glow sensitivity"
        valueLabel: ExtrasState.vidGlowSens.toFixed(2) + "x"
        value: (ExtrasState.vidGlowSens - 0.3) / (3 - 0.3)
        onMoved: v => ExtrasState.vidGlowSens = 0.3 + v * (3 - 0.3)
    }

    SliderRow {
        visible: ExtrasState.zoomViz
        icon: "motion_blur"
        label: "Zoom visualiser: smoothness"
        valueLabel: ExtrasState.zoomVizDecay.toFixed(1)
        value: (ExtrasState.zoomVizDecay - 0.03) / (0.5 - 0.03)
        onMoved: v => ExtrasState.zoomVizDecay = 0.03 + v * (0.5 - 0.03)
    }

    ToggleRow {
        visible: ExtrasState.parallax
        text: "Slide between workspaces"
        subtext: "Submode: the wallpaper pans sideways when you change workspace"
        checked: ExtrasState.wsSlide
        onToggled: ExtrasState.wsSlide = checked
    }

    SliderRow {
        visible: ExtrasState.parallax && ExtrasState.wsSlide
        icon: "timer"
        label: "Slide duration"
        valueLabel: Math.round(ExtrasState.duration) + " ms"
        value: (ExtrasState.duration - 300) / (4000 - 300)
        onMoved: v => ExtrasState.duration = 300 + v * (4000 - 300)
    }

    Rectangle {
        visible: ExtrasState.parallax && ExtrasState.wsSlide
        Layout.fillWidth: true
        implicitHeight: 46 + flow_wsAxis.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Slide direction"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_wsAxis

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["horizontal", "Horizontal"], ["vertical", "Vertical"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.wsAxis === modelData[0]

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
                        onClicked: ExtrasState.wsAxis = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.parallax && ExtrasState.wsSlide
        icon: "workspaces"
        label: "Workspaces to slide across"
        valueLabel: ExtrasState.wsCount.toFixed(1)
        value: (ExtrasState.wsCount - 2) / (10 - 2)
        onMoved: v => ExtrasState.wsCount = 2 + v * (10 - 2)
    }

    ToggleRow {
        visible: ExtrasState.parallax && ExtrasState.wsSlide
        text: "Reverse direction"
        checked: ExtrasState.reverse
        onToggled: ExtrasState.reverse = checked
    }

    SliderRow {
        visible: true
        icon: "brightness_low"
        label: "Wallpaper dim"
        valueLabel: Math.round(ExtrasState.wallDim * 100) + "%"
        value: (ExtrasState.wallDim - 0) / (0.9 - 0)
        onMoved: v => ExtrasState.wallDim = 0 + v * (0.9 - 0)
    }

    ToggleRow {
        visible: true
        text: "Vignette visualiser"
        subtext: "Dark edges around the wallpaper that breathe with the music"
        checked: ExtrasState.wallVigViz
        onToggled: ExtrasState.wallVigViz = checked
    }

    SliderRow {
        visible: ExtrasState.wallVigViz
        icon: "vignette"
        label: "Vignette at rest"
        valueLabel: Math.round(ExtrasState.wallVigBase * 100) + "%"
        value: (ExtrasState.wallVigBase - 0) / (0.8 - 0)
        onMoved: v => ExtrasState.wallVigBase = 0 + v * (0.8 - 0)
    }

    SliderRow {
        visible: ExtrasState.wallVigViz
        icon: "graphic_eq"
        label: "Vignette reaction"
        valueLabel: Math.round(ExtrasState.wallVigAmt * 100) + "%"
        value: (ExtrasState.wallVigAmt - 0.1) / (1 - 0.1)
        onMoved: v => ExtrasState.wallVigAmt = 0.1 + v * (1 - 0.1)
    }

    ToggleRow {
        visible: true
        text: "Brightness visualiser"
        subtext: "The wallpaper flashes brighter, or darker, with the music"
        checked: ExtrasState.wallBrightViz
        onToggled: ExtrasState.wallBrightViz = checked
    }

    Rectangle {
        visible: ExtrasState.wallBrightViz
        Layout.fillWidth: true
        implicitHeight: 46 + flow_wallBrightMode.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Brightness reacts by"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_wallBrightMode

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["brighten", "Getting brighter"], ["darken", "Getting darker"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.wallBrightMode === modelData[0]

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
                        onClicked: ExtrasState.wallBrightMode = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.wallBrightViz
        icon: "brightness_6"
        label: "Brightness reaction"
        valueLabel: Math.round(ExtrasState.wallBrightAmt * 100) + "%"
        value: (ExtrasState.wallBrightAmt - 0.1) / (1 - 0.1)
        onMoved: v => ExtrasState.wallBrightAmt = 0.1 + v * (1 - 0.1)
    }

    SliderRow {
        last: true
        visible: ExtrasState.wallVigViz || ExtrasState.wallBrightViz
        icon: "tune"
        label: "Sensitivity"
        valueLabel: ExtrasState.wallReactSens.toFixed(2) + "x"
        value: (ExtrasState.wallReactSens - 0.3) / (3 - 0.3)
        onMoved: v => ExtrasState.wallReactSens = 0.3 + v * (3 - 0.3)
    }

    ExtrasReset {
        what: "parallax"
        onConfirmed: {
            ExtrasState.parallax = true;
            ExtrasState.parallaxStatic = true;
            ExtrasState.wallGlow = false;
            ExtrasState.wallGlowAmt = 0.5;
            ExtrasState.wallGlowSize = 0.8;
            ExtrasState.wallGlowMusic = true;
            ExtrasState.followCursor = true;
            ExtrasState.cursorShare = 0.35;
            ExtrasState.cursorSmooth = 2.5;
            ExtrasState.zoom = 1.15;
            ExtrasState.zoomViz = false;
            ExtrasState.zoomVizAmt = 0.06;
            ExtrasState.zoomVizSens = 1;
            ExtrasState.vidGlow = false;
            ExtrasState.vidGlowMode = "both";
            ExtrasState.vidGlowAmt = 0.6;
            ExtrasState.vidGlowSens = 1;
            ExtrasState.zoomVizDecay = 0.12;
            ExtrasState.wsSlide = true;
            ExtrasState.duration = 1800;
            ExtrasState.wsAxis = "horizontal";
            ExtrasState.wsCount = 10;
            ExtrasState.reverse = false;
            ExtrasState.wallDim = 0;
            ExtrasState.wallVigViz = false;
            ExtrasState.wallVigBase = 0.25;
            ExtrasState.wallVigAmt = 0.6;
            ExtrasState.wallBrightViz = false;
            ExtrasState.wallBrightMode = "brighten";
            ExtrasState.wallBrightAmt = 0.5;
            ExtrasState.wallReactSens = 1.2;
        }
    }

    SectionHeader {
        text: "Lyrics"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.lyrics
        text: "Desktop lyrics"
        checked: ExtrasState.lyrics
        onToggled: ExtrasState.lyrics = checked
    }

    Rectangle {
        visible: ExtrasState.lyrics || ExtrasState.listener
        Layout.fillWidth: true
        implicitHeight: 46 + flow_lyricsBackend.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Lyrics backend"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_lyricsBackend

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["lrclib", "LRCLIB"], ["caelestia", "Caelestia"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.lyricsBackend === modelData[0]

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
                        onClicked: ExtrasState.lyricsBackend = opt.modelData[0]
                    }
                }
            }
        }
    }

    ToggleRow {
        visible: ExtrasState.lyrics
        text: "Show words as they're spoken"
        subtext: "Words in the current line stay gray and light up one by one"
        checked: ExtrasState.lyricsWords
        onToggled: ExtrasState.lyricsWords = checked
    }

    ToggleRow {
        visible: ExtrasState.lyrics
        text: "Hide grayed out lines"
        subtext: "Only the line being sung shows. The lines before and after it disappear"
        checked: ExtrasState.lyricsHideGray
        onToggled: ExtrasState.lyricsHideGray = checked
    }

    TextFieldRow {
        visible: ExtrasState.lyrics
        label: "Lyrics font"
        subtext: "Any installed font, like JetBrains Mono or Rubik. Empty means Rubik. fc-list shows what you have"
        value: ExtrasState.lyricsFont
        onEditingFinished: v => ExtrasState.lyricsFont = v
    }

    ToggleRow {
        visible: ExtrasState.lyrics
        text: "Hide unspoken lines"
        subtext: "Grayed out lyrics stay invisible until they're spoken"
        checked: ExtrasState.lyricsHide
        onToggled: ExtrasState.lyricsHide = checked
    }

    Rectangle {
        visible: ExtrasState.lyrics
        Layout.fillWidth: true
        implicitHeight: 46 + flow_lyricsAnim.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Line switch animation"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_lyricsAnim

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["slide", "Slide"], ["fade", "Fade"], ["glitch", "Glitch"], ["collapse", "Collapse"], ["fall", "Fall (gravity)"], ["drop", "Drop (no gravity, uses the graph)"], ["shapes", "Material You shapes"], ["none", "None"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.lyricsAnim === modelData[0]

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
                        onClicked: ExtrasState.lyricsAnim = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.lyrics && (ExtrasState.lyricsAnim === "fall" || ExtrasState.lyricsAnim === "drop")
        Layout.fillWidth: true
        implicitHeight: 46 + flow_lyricsFallUnit.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "What falls"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_lyricsFallUnit

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["words", "Whole words"], ["letters", "Single letters"], ["mix", "A random mix"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.lyricsFallUnit === modelData[0]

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
                        onClicked: ExtrasState.lyricsFallUnit = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.lyrics && (ExtrasState.lyricsAnim === "fall" || ExtrasState.lyricsAnim === "drop")
        Layout.fillWidth: true
        implicitHeight: 46 + flow_lyricsFallOrder.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Falling order"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_lyricsFallOrder

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["seq", "One by one, in order"], ["random", "Picked at random"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.lyricsFallOrder === modelData[0]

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
                        onClicked: ExtrasState.lyricsFallOrder = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.lyrics && (ExtrasState.lyricsAnim === "fall" || ExtrasState.lyricsAnim === "drop")
        icon: "timer"
        label: "Time between pieces"
        valueLabel: Math.round(ExtrasState.lyricsFallStagger) + " ms"
        value: (ExtrasState.lyricsFallStagger - 30) / (500 - 30)
        onMoved: v => ExtrasState.lyricsFallStagger = 30 + v * (500 - 30)
    }

    SliderRow {
        visible: ExtrasState.lyrics && ExtrasState.lyricsAnim === "drop"
        icon: "vertical_align_bottom"
        label: "How far the pieces drop"
        valueLabel: Math.round(ExtrasState.lyricsDropDist) + " px"
        value: (ExtrasState.lyricsDropDist - 80) / (900 - 80)
        onMoved: v => ExtrasState.lyricsDropDist = 80 + v * (900 - 80)
    }

    SliderRow {
        visible: ExtrasState.lyrics && ["fade", "collapse", "shapes", "drop"].includes(ExtrasState.lyricsAnim)
        icon: "timer"
        label: "Line animation length"
        valueLabel: Math.round(ExtrasState.lyricsLineMs) + " ms"
        value: (ExtrasState.lyricsLineMs - 100) / (3000 - 100)
        onMoved: v => ExtrasState.lyricsLineMs = 100 + v * (3000 - 100)
    }

    Rectangle {
        visible: ExtrasState.lyrics && ["fade", "collapse", "shapes", "drop"].includes(ExtrasState.lyricsAnim)
        Layout.fillWidth: true
        implicitHeight: 46 + flow_lyricsLineEase.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Line animation style"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_lyricsLineEase

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["linear", "Linear"], ["sine", "Sine"], ["ease", "Ease (cubic)"], ["expo", "Exponential"], ["elastic", "Elastic"], ["bounce", "Bounce"], ["back", "Overshoot"], ["custom", "Custom graph"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.lyricsLineEase === modelData[0]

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
                        onClicked: ExtrasState.lyricsLineEase = opt.modelData[0]
                    }
                }
            }
        }
    }

    CurveEditor {
        visible: ExtrasState.lyrics && ["fade", "collapse", "shapes", "drop"].includes(ExtrasState.lyricsAnim)
        title: "Line animation graph"
        style: ExtrasState.lyricsLineEase
        curve: ExtrasState.lyricsLineCurve
        onEdited: v => ExtrasState.lyricsLineCurve = v
    }

    ToggleRow {
        visible: ExtrasState.lyrics && (ExtrasState.lyricsAnim === "fall" || ExtrasState.lyricsAnim === "drop")
        text: "Hit the ground"
        subtext: "Off: the words fall straight through the bottom of the screen"
        checked: ExtrasState.lyricsFallGround
        onToggled: ExtrasState.lyricsFallGround = checked
    }

    ToggleRow {
        visible: ExtrasState.lyrics && (ExtrasState.lyricsAnim === "fall" || ExtrasState.lyricsAnim === "drop")
        text: "Rotate while falling"
        subtext: "Off: the words stay upright"
        checked: ExtrasState.lyricsFallSpin
        onToggled: ExtrasState.lyricsFallSpin = checked
    }

    SliderRow {
        visible: ExtrasState.lyrics && ExtrasState.lyricsAnim === "fall"
        icon: "arrow_downward"
        label: "Gravity"
        valueLabel: ExtrasState.lyricsFallGravity.toFixed(2) + "x"
        value: (ExtrasState.lyricsFallGravity - 0.3) / (3 - 0.3)
        onMoved: v => ExtrasState.lyricsFallGravity = 0.3 + v * (3 - 0.3)
    }

    SliderRow {
        visible: ExtrasState.lyrics && ExtrasState.lyricsAnim === "shapes"
        icon: "category"
        label: "Shapes per line"
        valueLabel: ExtrasState.lyricsPopCount.toFixed(1)
        value: (ExtrasState.lyricsPopCount - 3) / (16 - 3)
        onMoved: v => ExtrasState.lyricsPopCount = 3 + v * (16 - 3)
    }

    SliderRow {
        visible: ExtrasState.lyrics && ExtrasState.lyricsAnim === "shapes"
        icon: "crop_square"
        label: "Shape size"
        valueLabel: Math.round(ExtrasState.lyricsPopSize) + " px"
        value: (ExtrasState.lyricsPopSize - 24) / (140 - 24)
        onMoved: v => ExtrasState.lyricsPopSize = 24 + v * (140 - 24)
    }

    Rectangle {
        visible: ExtrasState.lyrics && ExtrasState.lyricsWords
        Layout.fillWidth: true
        implicitHeight: 46 + flow_lyricsWordAnim.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Spoken word animation"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_lyricsWordAnim

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["fade", "Fade"], ["slide", "Slide in"], ["fall", "Fall into place"], ["glitch", "Glitch"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.lyricsWordAnim === modelData[0]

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
                        onClicked: ExtrasState.lyricsWordAnim = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.lyrics && ExtrasState.lyricsWords
        icon: "zoom_in"
        label: "Spoken word magnify"
        valueLabel: ExtrasState.lyricsWordMag.toFixed(2) + "x"
        value: (ExtrasState.lyricsWordMag - 0) / (1.5 - 0)
        onMoved: v => ExtrasState.lyricsWordMag = 0 + v * (1.5 - 0)
    }

    ToggleRow {
        visible: ExtrasState.lyrics && ExtrasState.lyricsWords && ExtrasState.lyricsWordMag > 0
        text: "Magnified word stays big until the next word"
        subtext: "Off: the word pops big as it is spoken and settles back"
        checked: ExtrasState.lyricsWordMagHold
        onToggled: ExtrasState.lyricsWordMagHold = checked
    }

    SliderRow {
        visible: ExtrasState.lyrics && ExtrasState.lyricsWords
        icon: "timer"
        label: "Spoken word animation length"
        valueLabel: Math.round(ExtrasState.lyricsWordMs) + " ms"
        value: (ExtrasState.lyricsWordMs - 60) / (2000 - 60)
        onMoved: v => ExtrasState.lyricsWordMs = 60 + v * (2000 - 60)
    }

    Rectangle {
        visible: ExtrasState.lyrics && ExtrasState.lyricsWords
        Layout.fillWidth: true
        implicitHeight: 46 + flow_lyricsWordEase.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Spoken word animation style"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_lyricsWordEase

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["linear", "Linear"], ["sine", "Sine"], ["ease", "Ease (cubic)"], ["expo", "Exponential"], ["elastic", "Elastic"], ["bounce", "Bounce"], ["back", "Overshoot"], ["custom", "Custom graph"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.lyricsWordEase === modelData[0]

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
                        onClicked: ExtrasState.lyricsWordEase = opt.modelData[0]
                    }
                }
            }
        }
    }

    CurveEditor {
        visible: ExtrasState.lyrics && ExtrasState.lyricsWords
        title: "Spoken word graph"
        style: ExtrasState.lyricsWordEase
        curve: ExtrasState.lyricsWordCurve
        onEdited: v => ExtrasState.lyricsWordCurve = v
    }

    ToggleRow {
        visible: false
        text: "3D mode"
        subtext: "The lyrics tilt towards your cursor"
        checked: ExtrasState.lyrics3d
        onToggled: ExtrasState.lyrics3d = checked
    }

    SliderRow {
        visible: false
        icon: "3d_rotation"
        label: "3D tilt"
        valueLabel: Math.round(ExtrasState.lyrics3dTilt) + "°"
        value: (ExtrasState.lyrics3dTilt - 3) / (35 - 3)
        onMoved: v => ExtrasState.lyrics3dTilt = 3 + v * (35 - 3)
    }

    SliderRow {
        visible: ExtrasState.lyrics
        icon: "opacity"
        label: "Lyrics opacity"
        valueLabel: Math.round(ExtrasState.lyricsOpacity * 100) + "%"
        value: (ExtrasState.lyricsOpacity - 0.1) / (1 - 0.1)
        onMoved: v => ExtrasState.lyricsOpacity = 0.1 + v * (1 - 0.1)
    }

    ToggleRow {
        visible: ExtrasState.lyrics
        text: "Lyrics background"
        subtext: "A card behind the lyrics"
        checked: ExtrasState.lyricsBg
        onToggled: ExtrasState.lyricsBg = checked
    }

    SliderRow {
        visible: ExtrasState.lyrics && ExtrasState.lyricsBg
        icon: "opacity"
        label: "Background opacity"
        valueLabel: Math.round(ExtrasState.lyricsBgOpacity * 100) + "%"
        value: (ExtrasState.lyricsBgOpacity - 0.05) / (1 - 0.05)
        onMoved: v => ExtrasState.lyricsBgOpacity = 0.05 + v * (1 - 0.05)
    }

    Rectangle {
        visible: ExtrasState.lyrics && ExtrasState.lyricsBg
        Layout.fillWidth: true
        implicitHeight: 46 + flow_lyricsBgImage.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Background picture"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_lyricsBgImage

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["none", "None"], ["wallpaper", "Current wallpaper"], ["custom", "Your own picture"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.lyricsBgImage === modelData[0]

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
                        onClicked: ExtrasState.lyricsBgImage = opt.modelData[0]
                    }
                }
            }
        }
    }

    PictureRow {
        visible: ExtrasState.lyrics && ExtrasState.lyricsBg && ExtrasState.lyricsBgImage === "custom"
    }

    SliderRow {
        visible: ExtrasState.lyrics && ExtrasState.lyricsBg && ExtrasState.lyricsBgImage !== "none"
        icon: "contrast"
        label: "Picture dimming"
        valueLabel: Math.round(ExtrasState.lyricsBgDim * 100) + "%"
        value: (ExtrasState.lyricsBgDim - 0) / (0.9 - 0)
        onMoved: v => ExtrasState.lyricsBgDim = 0 + v * (0.9 - 0)
    }

    SliderRow {
        visible: ExtrasState.lyrics && ExtrasState.lyricsBg
        icon: "rounded_corner"
        label: "Background rounding"
        valueLabel: Math.round(ExtrasState.lyricsBgRadius) + " px"
        value: (ExtrasState.lyricsBgRadius - 0) / (80 - 0)
        onMoved: v => ExtrasState.lyricsBgRadius = 0 + v * (80 - 0)
    }

    Rectangle {
        visible: ExtrasState.lyrics
        Layout.fillWidth: true
        implicitHeight: 190
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Placement"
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
                    readonly property bool current: Math.abs(ExtrasState.posX - px) < 0.01 && Math.abs(ExtrasState.posY - py) < 0.01

                    objectName: "place" + index
                    width: 64
                    height: 40
                    radius: 12
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            ExtrasState.posX = parent.px;
                            ExtrasState.posY = parent.py;
                        }
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.lyrics
        icon: "swap_horiz"
        label: "Horizontal position"
        valueLabel: Math.round(ExtrasState.posX * 100) + "%"
        value: (ExtrasState.posX - 0) / (1 - 0)
        onMoved: v => ExtrasState.posX = 0 + v * (1 - 0)
    }

    SliderRow {
        visible: ExtrasState.lyrics
        icon: "swap_vert"
        label: "Vertical position"
        valueLabel: Math.round(ExtrasState.posY * 100) + "%"
        value: (ExtrasState.posY - 0) / (1 - 0)
        onMoved: v => ExtrasState.posY = 0 + v * (1 - 0)
    }

    SliderRow {
        visible: ExtrasState.lyrics
        icon: "width"
        label: "Width"
        valueLabel: Math.round(ExtrasState.areaWidth * 100) + "%"
        value: (ExtrasState.areaWidth - 0.2) / (0.9 - 0.2)
        onMoved: v => ExtrasState.areaWidth = 0.2 + v * (0.9 - 0.2)
    }

    SliderRow {
        last: true
        visible: ExtrasState.lyrics
        icon: "format_size"
        label: "Text size"
        valueLabel: ExtrasState.fontSize.toFixed(1)
        value: (ExtrasState.fontSize - 12) / (56 - 12)
        onMoved: v => ExtrasState.fontSize = 12 + v * (56 - 12)
    }

    ExtrasReset {
        what: "lyrics"
        onConfirmed: {
            ExtrasState.lyrics = true;
            ExtrasState.lyricsBackend = "lrclib";
            ExtrasState.lyricsWords = false;
            ExtrasState.lyricsHideGray = false;
            ExtrasState.lyricsFont = "";
            ExtrasState.lyricsHide = false;
            ExtrasState.lyricsAnim = "slide";
            ExtrasState.lyricsFallUnit = "words";
            ExtrasState.lyricsFallOrder = "seq";
            ExtrasState.lyricsFallStagger = 120;
            ExtrasState.lyricsDropDist = 320;
            ExtrasState.lyricsLineMs = 600;
            ExtrasState.lyricsLineEase = "ease";
            ExtrasState.lyricsLineCurve = "0.25,0.1,0.25,1";
            ExtrasState.lyricsFallGround = true;
            ExtrasState.lyricsFallSpin = true;
            ExtrasState.lyricsFallGravity = 1;
            ExtrasState.lyricsPopCount = 7;
            ExtrasState.lyricsPopSize = 56;
            ExtrasState.lyricsWordMag = 0.0;
            ExtrasState.lyricsWordMagHold = false;
            ExtrasState.lyricsWordMs = 260;
            ExtrasState.lyricsWordEase = "sine";
            ExtrasState.lyricsWordCurve = "0.25,0.1,0.25,1";
            ExtrasState.lyricsWordAnim = "fade";
            ExtrasState.lyrics3d = false;
            ExtrasState.lyrics3dTilt = 14;
            ExtrasState.lyricsOpacity = 1;
            ExtrasState.lyricsBg = false;
            ExtrasState.lyricsBgOpacity = 0.55;
            ExtrasState.lyricsBgImage = "none";
            ExtrasState.lyricsBgPath = "";
            ExtrasState.lyricsBgDim = 0.45;
            ExtrasState.lyricsBgRadius = 28;
            ExtrasState.posX = 0.5;
            ExtrasState.posY = 1.0;
            ExtrasState.areaWidth = 0.55;
            ExtrasState.fontSize = 26;
        }
    }

    SectionHeader {
        text: "Lyrics effects"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.lyricsGlow
        visible: ExtrasState.lyrics
        text: "Text glow"
        subtext: "The lyrics glow and pulse with the music"
        checked: ExtrasState.lyricsGlow
        onToggled: ExtrasState.lyricsGlow = checked
    }

    Rectangle {
        visible: ExtrasState.lyrics && ExtrasState.lyricsGlow
        Layout.fillWidth: true
        implicitHeight: 46 + flow_glowColor.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Glow colour"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_glowColor

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["primary", "Primary"], ["secondary", "Secondary"], ["tertiary", "Tertiary"], ["rainbow", "Rainbow"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.glowColor === modelData[0]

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
                        onClicked: ExtrasState.glowColor = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.lyrics && ExtrasState.lyricsGlow
        icon: "light_mode"
        label: "Glow strength"
        valueLabel: Math.round(ExtrasState.glowStrength * 100) + "%"
        value: (ExtrasState.glowStrength - 0.1) / (1.5 - 0.1)
        onMoved: v => ExtrasState.glowStrength = 0.1 + v * (1.5 - 0.1)
    }

    SliderRow {
        visible: ExtrasState.lyrics && ExtrasState.lyricsGlow
        icon: "blur_on"
        label: "Glow size"
        valueLabel: ExtrasState.glowSize.toFixed(2) + "x"
        value: (ExtrasState.glowSize - 0.3) / (3 - 0.3)
        onMoved: v => ExtrasState.glowSize = 0.3 + v * (3 - 0.3)
    }

    ToggleRow {
        visible: ExtrasState.lyrics && ExtrasState.lyricsGlow
        text: "Glow on every line"
        subtext: "Not only the line being sung: all the visible lines glow too, dimmer the further they are"
        checked: ExtrasState.glowAll
        onToggled: ExtrasState.glowAll = checked
    }

    SliderRow {
        visible: ExtrasState.lyrics && ExtrasState.lyricsGlow
        icon: "graphic_eq"
        label: "Beat reaction"
        valueLabel: Math.round(ExtrasState.glowReact * 100) + "%"
        value: (ExtrasState.glowReact - 0) / (1 - 0)
        onMoved: v => ExtrasState.glowReact = 0 + v * (1 - 0)
    }

    Rectangle {
        visible: ExtrasState.lyrics
        Layout.fillWidth: true
        implicitHeight: 46 + flow_shapeMode.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Shape"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_shapeMode

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["off", "Off"], ["words", "Switches to words"], ["sweep", "Moves across the line"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.shapeMode === modelData[0]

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
                        onClicked: ExtrasState.shapeMode = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.lyrics && ExtrasState.shapeMode !== "off"
        Layout.fillWidth: true
        implicitHeight: 46 + flow_shapeKind.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Shape style"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_shapeKind

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["random", "Random"], ["square", "Square"], ["circle", "Circle"], ["cookie", "Cookie"], ["flower", "Flower"], ["clover", "Clover"], ["burst", "Burst"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.shapeKind === modelData[0]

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
                        onClicked: ExtrasState.shapeKind = opt.modelData[0]
                    }
                }
            }
        }
    }

    ToggleRow {
        visible: ExtrasState.lyrics && ExtrasState.shapeMode === "words"
        text: "Random Material You colours"
        subtext: "A new colour from your palette for each word"
        checked: ExtrasState.shapeRandomColour
        onToggled: ExtrasState.shapeRandomColour = checked
    }

    ToggleRow {
        visible: ExtrasState.lyrics && ExtrasState.shapeMode !== "off"
        text: "Spinning"
        checked: ExtrasState.shapeSpin
        onToggled: ExtrasState.shapeSpin = checked
    }

    SliderRow {
        visible: ExtrasState.lyrics && ExtrasState.shapeMode !== "off" && ExtrasState.shapeSpin
        icon: "360"
        label: "Spin speed"
        valueLabel: ExtrasState.shapeSpeed.toFixed(2) + "x"
        value: (ExtrasState.shapeSpeed - 0.2) / (4 - 0.2)
        onMoved: v => ExtrasState.shapeSpeed = 0.2 + v * (4 - 0.2)
    }

    SliderRow {
        visible: ExtrasState.lyrics && ExtrasState.shapeMode !== "off"
        icon: "crop_square"
        label: "Shape size"
        valueLabel: Math.round(ExtrasState.shapeSize) + " px"
        value: (ExtrasState.shapeSize - 40) / (160 - 40)
        onMoved: v => ExtrasState.shapeSize = 40 + v * (160 - 40)
    }

    Rectangle {
        visible: ExtrasState.lyrics && ExtrasState.shapeMode !== "off"
        Layout.fillWidth: true
        implicitHeight: 46 + flow_shapePlace.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Shape sits"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_shapePlace

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["bottom", "Below the lyrics"], ["top", "On top of the lyrics"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.shapePlace === modelData[0]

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
                        onClicked: ExtrasState.shapePlace = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.lyrics && ExtrasState.shapeMode === "words"
        Layout.fillWidth: true
        implicitHeight: 46 + flow_shapeWordAnim.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Word switch"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_shapeWordAnim

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["slide", "Slide"], ["fade", "Fade"], ["glitch", "Glitch"], ["collapse", "Collapse"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.shapeWordAnim === modelData[0]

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
                        onClicked: ExtrasState.shapeWordAnim = opt.modelData[0]
                    }
                }
            }
        }
    }

    ToggleRow {
        visible: ExtrasState.lyrics
        text: "Caelestia visualiser"
        subtext: "Caelestia's own audio visualiser behind the lyrics"
        checked: ExtrasState.lyricsViz
        onToggled: ExtrasState.lyricsViz = checked
    }

    Rectangle {
        visible: ExtrasState.lyrics && ExtrasState.lyricsViz
        Layout.fillWidth: true
        implicitHeight: 46 + flow_lyricsVizType.implicitHeight + 16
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
            id: flow_lyricsVizType

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["bars", "Bars"], ["wave", "Wave"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.lyricsVizType === modelData[0]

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
                        onClicked: ExtrasState.lyricsVizType = opt.modelData[0]
                    }
                }
            }
        }
    }

    ExtrasReset {
        what: "lyrics effects"
        onConfirmed: {
            ExtrasState.lyricsGlow = false;
            ExtrasState.glowColor = "primary";
            ExtrasState.glowStrength = 0.9;
            ExtrasState.glowSize = 1.0;
            ExtrasState.glowAll = false;
            ExtrasState.glowReact = 0.6;
            ExtrasState.shapeMode = "off";
            ExtrasState.shapeKind = "random";
            ExtrasState.shapeRandomColour = true;
            ExtrasState.shapeSpin = true;
            ExtrasState.shapeSpeed = 1.0;
            ExtrasState.shapeSize = 72;
            ExtrasState.shapePlace = "bottom";
            ExtrasState.shapeWordAnim = "slide";
            ExtrasState.lyricsViz = false;
            ExtrasState.lyricsVizType = "bars";
        }
    }

    SectionHeader {
        text: "Palette from the wallpaper"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.palOn
        text: "Palette from the wallpaper"
        subtext: "Every few seconds the frame that is showing (mpvpaper, the video wallpaper or the picture) is read and the shell's colours follow it. Only the shell's own colours change this way; the cava colours are left alone"
        checked: ExtrasState.palOn
        onToggled: ExtrasState.palOn = checked
    }

    SliderRow {
        visible: ExtrasState.palOn
        icon: "timer"
        label: "Shortest wait in seconds"
        valueLabel: ExtrasState.palMin.toFixed(1)
        value: (ExtrasState.palMin - 2) / (60 - 2)
        onMoved: v => ExtrasState.palMin = 2 + v * (60 - 2)
    }

    SliderRow {
        visible: ExtrasState.palOn
        icon: "timer"
        label: "Longest wait in seconds"
        valueLabel: ExtrasState.palMax.toFixed(1)
        value: (ExtrasState.palMax - 2) / (120 - 2)
        onMoved: v => ExtrasState.palMax = 2 + v * (120 - 2)
    }

    SliderRow {
        visible: ExtrasState.palOn
        icon: "blur_on"
        label: "Colour fade"
        valueLabel: Math.round(ExtrasState.palFade) + " ms"
        value: (ExtrasState.palFade - 0) / (4000 - 0)
        onMoved: v => ExtrasState.palFade = 0 + v * (4000 - 0)
    }

    Rectangle {
        visible: ExtrasState.palOn
        Layout.fillWidth: true
        implicitHeight: 46 + flow_palSource.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Where the frame comes from"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_palSource

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["auto", "Video player or wallpaper file"], ["screen", "A screenshot of the screen"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.palSource === modelData[0]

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
                        onClicked: ExtrasState.palSource = opt.modelData[0]
                    }
                }
            }
        }
    }

    ToggleRow {
        visible: ExtrasState.palOn
        text: "Skip when nothing changed"
        subtext: "Do not recolour when the new frame gives almost the same colours"
        checked: ExtrasState.palSkip
        onToggled: ExtrasState.palSkip = checked
    }

    ToggleRow {
        visible: ExtrasState.palOn
        text: "Recolour the shell"
        subtext: "Writes the new colours to Caelestia's scheme"
        checked: ExtrasState.palShell
        onToggled: ExtrasState.palShell = checked
    }

    ToggleRow {
        visible: true
        text: "Update my custom palettes"
        subtext: "Fills in the templates of the Palette tab again each time the colours change, writes their files and runs their scripts"
        checked: ExtrasState.palCustom
        onToggled: ExtrasState.palCustom = checked
    }

    SliderRow {
        last: true
        visible: ExtrasState.palCustom
        icon: "timer"
        label: "Update custom palettes at most every (seconds)"
        valueLabel: ExtrasState.palRenderGap.toFixed(1)
        value: (ExtrasState.palRenderGap - 3) / (300 - 3)
        onMoved: v => ExtrasState.palRenderGap = 3 + v * (300 - 3)
    }

    ExtrasReset {
        what: "palette from the wallpaper"
        onConfirmed: {
            ExtrasState.palOn = false;
            ExtrasState.palMin = 5;
            ExtrasState.palMax = 10;
            ExtrasState.palFade = 1200;
            ExtrasState.palSource = "auto";
            ExtrasState.palSkip = true;
            ExtrasState.palShell = true;
            ExtrasState.palCustom = true;
            ExtrasState.palRenderGap = 15;
        }
    }

    SectionHeader {
        text: "Pixelation"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.pixOn
        text: "Pixelate the wallpaper"
        subtext: "Blocky pixels over a still wallpaper. A video playing outside the shell is not affected"
        checked: ExtrasState.pixOn
        onToggled: ExtrasState.pixOn = checked
    }

    SliderRow {
        visible: ExtrasState.pixOn
        icon: "grid_on"
        label: "Pixel size"
        valueLabel: Math.round(ExtrasState.pixSize) + " px"
        value: (ExtrasState.pixSize - 2) / (96 - 2)
        onMoved: v => ExtrasState.pixSize = 2 + v * (96 - 2)
    }

    SliderRow {
        visible: ExtrasState.pixOn
        icon: "opacity"
        label: "Amount"
        valueLabel: Math.round(ExtrasState.pixMix * 100) + "%"
        value: (ExtrasState.pixMix - 0) / (1 - 0)
        onMoved: v => ExtrasState.pixMix = 0 + v * (1 - 0)
    }

    SliderRow {
        visible: ExtrasState.pixOn
        icon: "palette"
        label: "Fewer colours (0 is off)"
        valueLabel: ExtrasState.pixLevels.toFixed(1)
        value: (ExtrasState.pixLevels - 0) / (32 - 0)
        onMoved: v => ExtrasState.pixLevels = 0 + v * (32 - 0)
    }

    ToggleRow {
        visible: true
        text: "Pixelate on every palette change"
        subtext: "The picture breaks into big pixels for a moment each time the colours change"
        checked: ExtrasState.pixPulse
        onToggled: ExtrasState.pixPulse = checked
    }

    SliderRow {
        visible: ExtrasState.pixPulse
        icon: "grid_view"
        label: "Pulse pixel size"
        valueLabel: Math.round(ExtrasState.pixPulseSize) + " px"
        value: (ExtrasState.pixPulseSize - 4) / (160 - 4)
        onMoved: v => ExtrasState.pixPulseSize = 4 + v * (160 - 4)
    }

    SliderRow {
        last: true
        visible: ExtrasState.pixPulse
        icon: "timer"
        label: "Pulse length"
        valueLabel: Math.round(ExtrasState.pixPulseMs) + " ms"
        value: (ExtrasState.pixPulseMs - 150) / (4000 - 150)
        onMoved: v => ExtrasState.pixPulseMs = 150 + v * (4000 - 150)
    }

    ExtrasReset {
        what: "pixelation"
        onConfirmed: {
            ExtrasState.pixOn = false;
            ExtrasState.pixSize = 12;
            ExtrasState.pixMix = 1;
            ExtrasState.pixLevels = 0;
            ExtrasState.pixPulse = false;
            ExtrasState.pixPulseSize = 40;
            ExtrasState.pixPulseMs = 900;
        }
    }

    SectionHeader {
        text: "Wallpaper transition"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.wtOn
        visible: true
        text: "Shell wallpaper transition"
        subtext: "When the wallpaper changes, the new picture arrives with an effect drawn by the shell itself (this replaces awww). A video wallpaper changes to its first frame with the effect, and the old video (mpvpaper) is stopped when it is over. Switch it off for Caelestia's plain fade"
        checked: ExtrasState.wtOn
        onToggled: ExtrasState.wtOn = checked
    }

    Rectangle {
        visible: ExtrasState.wtOn
        Layout.fillWidth: true
        implicitHeight: 46 + flow_wtStyle.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Effect"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_wtStyle

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["random", "A different one each time"], ["fade", "Fade"], ["iris", "Iris (a circle opens in the middle)"], ["center", "Center (a square grows from the middle)"], ["any", "Any (a circle grows from a random point)"], ["wave", "Wave"], ["wipe", "Wipe"], ["oldtv", "Old TV"], ["glitch", "Glitch"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.wtStyle === modelData[0]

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
                        onClicked: ExtrasState.wtStyle = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.wtOn
        icon: "timer"
        label: "Duration"
        valueLabel: Math.round(ExtrasState.wtMs) + " ms"
        value: (ExtrasState.wtMs - 200) / (6000 - 200)
        onMoved: v => ExtrasState.wtMs = 200 + v * (6000 - 200)
    }

    Rectangle {
        visible: ExtrasState.wtOn
        Layout.fillWidth: true
        implicitHeight: 46 + flow_wtCurve.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Timing curve (bezier)"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_wtCurve

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["ease", "Ease"], ["easeinout", "Ease in and out"], ["expo", "Fast start, soft landing"], ["linear", "Linear"], ["overshoot", "Overshoot"], ["custom", "Your own (the four numbers below)"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.wtCurve === modelData[0]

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
                        onClicked: ExtrasState.wtCurve = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.wtOn && ExtrasState.wtCurve === 'custom'
        icon: "adjust"
        label: "Curve point 1, x"
        valueLabel: ExtrasState.wtX1.toFixed(2) + "x"
        value: (ExtrasState.wtX1 - 0) / (1 - 0)
        onMoved: v => ExtrasState.wtX1 = 0 + v * (1 - 0)
    }

    SliderRow {
        visible: ExtrasState.wtOn && ExtrasState.wtCurve === 'custom'
        icon: "adjust"
        label: "Curve point 1, y"
        valueLabel: ExtrasState.wtY1.toFixed(2) + "x"
        value: (ExtrasState.wtY1 - -0.5) / (1.8 - -0.5)
        onMoved: v => ExtrasState.wtY1 = -0.5 + v * (1.8 - -0.5)
    }

    SliderRow {
        visible: ExtrasState.wtOn && ExtrasState.wtCurve === 'custom'
        icon: "adjust"
        label: "Curve point 2, x"
        valueLabel: ExtrasState.wtX2.toFixed(2) + "x"
        value: (ExtrasState.wtX2 - 0) / (1 - 0)
        onMoved: v => ExtrasState.wtX2 = 0 + v * (1 - 0)
    }

    SliderRow {
        visible: ExtrasState.wtOn && ExtrasState.wtCurve === 'custom'
        icon: "adjust"
        label: "Curve point 2, y"
        valueLabel: ExtrasState.wtY2.toFixed(2) + "x"
        value: (ExtrasState.wtY2 - -0.5) / (1.8 - -0.5)
        onMoved: v => ExtrasState.wtY2 = -0.5 + v * (1.8 - -0.5)
    }

    SliderRow {
        last: true
        visible: ExtrasState.wtOn
        icon: "blur_linear"
        label: "Edge softness"
        valueLabel: Math.round(ExtrasState.wtSoft * 100) + "%"
        value: (ExtrasState.wtSoft - 0.01) / (0.4 - 0.01)
        onMoved: v => ExtrasState.wtSoft = 0.01 + v * (0.4 - 0.01)
    }

    ExtrasReset {
        what: "wallpaper transition"
        onConfirmed: {
            ExtrasState.wtOn = true;
            ExtrasState.wtStyle = "random";
            ExtrasState.wtMs = 1200;
            ExtrasState.wtCurve = "ease";
            ExtrasState.wtX1 = 0.25;
            ExtrasState.wtY1 = 0.1;
            ExtrasState.wtX2 = 0.25;
            ExtrasState.wtY2 = 1;
            ExtrasState.wtSoft = 0.08;
        }
    }
}
