import QtQuick
import Quickshell
import Quickshell.Io
import QtQuick.Layouts
import Caelestia.Config
import qs.services
import qs.modules.nexus.common

PageBase {
    id: page

    title: "Screen effects"
    isSubPage: true

    ColumnLayout {
        id: root

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: page.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

    SectionHeader {
        text: "Screenshake"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.shake
        text: "Screenshake"
        subtext: "The wallpaper and desktop widgets kick on every beat"
        checked: ExtrasState.shake
        onToggled: ExtrasState.shake = checked
    }

    SliderRow {
        visible: ExtrasState.shake
        icon: "vibration"
        label: "Strength"
        valueLabel: Math.round(ExtrasState.shakeStrength) + " px"
        value: (ExtrasState.shakeStrength - 4) / (60 - 4)
        onMoved: v => ExtrasState.shakeStrength = 4 + v * (60 - 4)
    }

    SliderRow {
        last: true
        visible: ExtrasState.shake
        icon: "graphic_eq"
        label: "Beat sensitivity"
        valueLabel: Math.round(ExtrasState.shakeSensitivity * 100) + "%"
        value: (ExtrasState.shakeSensitivity - 0) / (1 - 0)
        onMoved: v => ExtrasState.shakeSensitivity = 0 + v * (1 - 0)
    }

    ExtrasReset {
        what: "screenshake"
        onConfirmed: {
            ExtrasState.shake = false;
            ExtrasState.shakeStrength = 18;
            ExtrasState.shakeSensitivity = 0.6;
        }
    }

    SectionHeader {
        text: "Window snapping"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.snap
        text: "Window snapping"
        subtext: "Drag a floating window to the left or right edge for a half, a corner for a quarter, the top edge for the whole screen, then hold still a moment. It is a guess from outside Hyprland (there is no drag event), so it can misfire"
        checked: ExtrasState.snap
        onToggled: ExtrasState.snap = checked
    }

    SliderRow {
        visible: ExtrasState.snap
        icon: "border_outer"
        label: "Edge size"
        valueLabel: Math.round(ExtrasState.snapEdge) + " px"
        value: (ExtrasState.snapEdge - 2) / (80 - 2)
        onMoved: v => ExtrasState.snapEdge = 2 + v * (80 - 2)
    }

    ToggleRow {
        visible: ExtrasState.snap
        text: "Show where it will land"
        subtext: "A soft outline over the area while you drag"
        checked: ExtrasState.snapPreview
        onToggled: ExtrasState.snapPreview = checked
    }

    ToggleRow {
        last: true
        visible: ExtrasState.snap
        text: "Back to the old size when dragged out"
        checked: ExtrasState.snapRestore
        onToggled: ExtrasState.snapRestore = checked
    }

    ExtrasReset {
        what: "window snapping"
        onConfirmed: {
            ExtrasState.snap = false;
            ExtrasState.snapEdge = 12;
            ExtrasState.snapPreview = true;
            ExtrasState.snapRestore = true;
        }
    }

    SectionHeader {
        text: "Workspace switching"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.wsStep
        text: "Step through workspaces"
        subtext: "Going from workspace 1 to 10 passes through 2, 3, 4 and so on, each one a fixed time apart, so the slide plays for every workspace. Works for the bar, the mouse wheel on the bar and the shell's own buttons. A key bound in Hyprland goes straight to Hyprland: bind it to  qs -c caelestia ipc call wsstep go 10  instead"
        checked: ExtrasState.wsStep
        onToggled: ExtrasState.wsStep = checked
    }

    SliderRow {
        visible: ExtrasState.wsStep
        icon: "timer"
        label: "Time on each workspace"
        valueLabel: Math.round(ExtrasState.wsStepMs) + " ms"
        value: (ExtrasState.wsStepMs - 40) / (600 - 40)
        onMoved: v => ExtrasState.wsStepMs = 40 + v * (600 - 40)
    }

    ToggleRow {
        visible: ExtrasState.wsStep
        text: "Apply to keybinds"
        subtext: "Your workspace keybinds (Super+1 to 0, Super+Alt+1 to 8) step too. They run a small script straight from Hyprland, not the shell, so they still work when Quickshell is slow or frozen. Needs the installer to have changed your keybinds.lua"
        checked: ExtrasState.wsStepKeys
        onToggled: ExtrasState.wsStepKeys = checked
    }

    ToggleRow {
        last: true
        visible: ExtrasState.wsStep
        text: "Skip empty workspaces"
        subtext: "Only pass through the workspaces that have windows, and the one you are going to"
        checked: ExtrasState.wsStepOccupied
        onToggled: ExtrasState.wsStepOccupied = checked
    }

    ExtrasReset {
        what: "workspace switching"
        onConfirmed: {
            ExtrasState.wsStep = false;
            ExtrasState.wsStepMs = 120;
            ExtrasState.wsStepKeys = true;
            ExtrasState.wsStepOccupied = false;
        }
    }

    SectionHeader {
        text: "Media wallpaper"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.mwOn
        text: "Wallpaper from what is playing"
        subtext: "While a video or song plays, its thumbnail becomes the wallpaper, and your own wallpaper comes back when it stops"
        checked: ExtrasState.mwOn
        onToggled: ExtrasState.mwOn = checked
    }

    ToggleRow {
        visible: ExtrasState.mwOn
        text: "Only for video players"
        subtext: "Browsers, mpv, VLC and the like. Off means songs and their covers too"
        checked: ExtrasState.mwVideoOnly
        onToggled: ExtrasState.mwVideoOnly = checked
    }

    ToggleRow {
        last: true
        visible: ExtrasState.mwOn
        text: "Video mode"
        subtext: "When mpv, VLC or the like plays a video file from your disk, that video itself becomes the live wallpaper instead of a still thumbnail"
        checked: ExtrasState.mwVideoMode
        onToggled: ExtrasState.mwVideoMode = checked
    }

    ExtrasReset {
        what: "media wallpaper"
        onConfirmed: {
            ExtrasState.mwOn = false;
            ExtrasState.mwVideoOnly = true;
            ExtrasState.mwVideoMode = false;
        }
    }

    SectionHeader {
        text: "Screen rounding"
    }

    SliderRow {
        first: true
        last: true
        icon: "rounded_corner"
        label: "Screen corner rounding"
        valueLabel: Math.round(GlobalConfig.border.rounding) + " px"
        value: GlobalConfig.border.rounding / 60
        onMoved: v => GlobalConfig.border.rounding = Math.round(v * 60)
    }

    ExtrasReset {
        what: "screen rounding"
        onConfirmed: {
        }
    }

    SectionHeader {
        text: "Screen effects"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.screenZoom
        visible: true
        text: "Screen zoom with the music"
        subtext: "The whole screen zooms in and out on every beat, towards your cursor"
        checked: ExtrasState.screenZoom
        onToggled: ExtrasState.screenZoom = checked
    }

    SliderRow {
        visible: ExtrasState.screenZoom
        icon: "zoom_in_map"
        label: "Zoom amount"
        valueLabel: Math.round(ExtrasState.screenZoomAmt * 100) + "%"
        value: (ExtrasState.screenZoomAmt - 0.01) / (0.4 - 0.01)
        onMoved: v => ExtrasState.screenZoomAmt = 0.01 + v * (0.4 - 0.01)
    }

    ToggleRow {
        visible: ExtrasState.screenZoom
        text: "Zoom only when there is a beat"
        subtext: "Off: follows the loudness. On: a quick punch on each beat"
        checked: ExtrasState.screenZoomBeat
        onToggled: ExtrasState.screenZoomBeat = checked
    }

    SliderRow {
        visible: ExtrasState.screenZoom
        icon: "tune"
        label: "Zoom sensitivity (beat and loudness)"
        valueLabel: ExtrasState.screenZoomSens.toFixed(2) + "x"
        value: (ExtrasState.screenZoomSens - 0.1) / (6 - 0.1)
        onMoved: v => ExtrasState.screenZoomSens = 0.1 + v * (6 - 0.1)
    }

    Rectangle {
        visible: true
        Layout.fillWidth: true
        implicitHeight: 46 + flow_screenPack.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Shader pack"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_screenPack

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["none", "None"], ["horror", "Horror"], ["soldier", "Soldier"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.screenPack === modelData[0]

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
                        onClicked: ExtrasState.screenPack = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.screenPack !== 'none'
        icon: "tune"
        label: "Shader pack strength"
        valueLabel: Math.round(ExtrasState.screenPackAmt * 100) + "%"
        value: (ExtrasState.screenPackAmt - 0.2) / (1.5 - 0.2)
        onMoved: v => ExtrasState.screenPackAmt = 0.2 + v * (1.5 - 0.2)
    }

    ToggleRow {
        visible: true
        text: "Night light"
        subtext: "Warms the colours of the whole screen"
        checked: ExtrasState.nightLight
        onToggled: ExtrasState.nightLight = checked
    }

    SliderRow {
        visible: ExtrasState.nightLight
        icon: "thermostat"
        label: "Warmth (lower is warmer, in kelvin)"
        valueLabel: ExtrasState.nightTemp.toFixed(1)
        value: (ExtrasState.nightTemp - 1500) / (6500 - 1500)
        onMoved: v => ExtrasState.nightTemp = 1500 + v * (6500 - 1500)
    }

    SliderRow {
        visible: true
        icon: "brightness_low"
        label: "Dim the screen"
        valueLabel: Math.round(ExtrasState.screenDim * 100) + "%"
        value: (ExtrasState.screenDim - 0) / (0.85 - 0)
        onMoved: v => ExtrasState.screenDim = 0 + v * (0.85 - 0)
    }

    ToggleRow {
        visible: true
        text: "Invert colours"
        subtext: "A negative of the whole screen"
        checked: ExtrasState.screenInvert
        onToggled: ExtrasState.screenInvert = checked
    }

    ToggleRow {
        visible: true
        text: "Wavy screen"
        subtext: "The whole screen ripples"
        checked: ExtrasState.screenWave
        onToggled: ExtrasState.screenWave = checked
    }

    SliderRow {
        visible: ExtrasState.screenWave
        icon: "waves"
        label: "Wave size"
        valueLabel: Math.round(ExtrasState.screenWaveAmt * 100) + "%"
        value: (ExtrasState.screenWaveAmt - 0.05) / (1 - 0.05)
        onMoved: v => ExtrasState.screenWaveAmt = 0.05 + v * (1 - 0.05)
    }

    SliderRow {
        visible: ExtrasState.screenWave
        icon: "speed"
        label: "Wave speed"
        valueLabel: ExtrasState.screenWaveSpeed.toFixed(2) + "x"
        value: (ExtrasState.screenWaveSpeed - 0.1) / (4 - 0.1)
        onMoved: v => ExtrasState.screenWaveSpeed = 0.1 + v * (4 - 0.1)
    }

    ToggleRow {
        visible: true
        text: "Bulge"
        subtext: "A lens that swells the middle of the screen"
        checked: ExtrasState.screenBulge
        onToggled: ExtrasState.screenBulge = checked
    }

    SliderRow {
        visible: ExtrasState.screenBulge
        icon: "lens_blur"
        label: "Bulge strength"
        valueLabel: Math.round(ExtrasState.screenBulgeAmt * 100) + "%"
        value: (ExtrasState.screenBulgeAmt - 0.05) / (0.7 - 0.05)
        onMoved: v => ExtrasState.screenBulgeAmt = 0.05 + v * (0.7 - 0.05)
    }

    SliderRow {
        visible: ExtrasState.screenBulge
        icon: "circle"
        label: "Bulge size"
        valueLabel: Math.round(ExtrasState.screenBulgeSize * 100) + "%"
        value: (ExtrasState.screenBulgeSize - 0.1) / (0.9 - 0.1)
        onMoved: v => ExtrasState.screenBulgeSize = 0.1 + v * (0.9 - 0.1)
    }

    ToggleRow {
        visible: true
        text: "Vignette"
        subtext: "The corners of the screen fade to dark"
        checked: ExtrasState.screenVignette
        onToggled: ExtrasState.screenVignette = checked
    }

    SliderRow {
        visible: ExtrasState.screenVignette
        icon: "vignette"
        label: "Vignette strength"
        valueLabel: Math.round(ExtrasState.screenVignetteAmt * 100) + "%"
        value: (ExtrasState.screenVignetteAmt - 0.1) / (1 - 0.1)
        onMoved: v => ExtrasState.screenVignetteAmt = 0.1 + v * (1 - 0.1)
    }

    ToggleRow {
        visible: true
        text: "Bloom"
        subtext: "Bright parts of the screen glow"
        checked: ExtrasState.screenBloom
        onToggled: ExtrasState.screenBloom = checked
    }

    SliderRow {
        visible: ExtrasState.screenBloom
        icon: "flare"
        label: "Bloom strength"
        valueLabel: Math.round(ExtrasState.screenBloomAmt * 100) + "%"
        value: (ExtrasState.screenBloomAmt - 0.1) / (1 - 0.1)
        onMoved: v => ExtrasState.screenBloomAmt = 0.1 + v * (1 - 0.1)
    }

    ToggleRow {
        visible: true
        text: "Pixelation"
        subtext: "The whole screen turns into big square pixels"
        checked: ExtrasState.screenPixel
        onToggled: ExtrasState.screenPixel = checked
    }

    SliderRow {
        visible: ExtrasState.screenPixel
        icon: "grid_on"
        label: "Pixel size"
        valueLabel: Math.round(ExtrasState.screenPixelSize) + " px"
        value: (ExtrasState.screenPixelSize - 2) / (64 - 2)
        onMoved: v => ExtrasState.screenPixelSize = 2 + v * (64 - 2)
    }

    SliderRow {
        visible: ExtrasState.screenPixel
        icon: "palette"
        label: "Fewer colours (0 is off)"
        valueLabel: ExtrasState.screenPixelLevels.toFixed(1)
        value: (ExtrasState.screenPixelLevels - 0) / (32 - 0)
        onMoved: v => ExtrasState.screenPixelLevels = 0 + v * (32 - 0)
    }

    ToggleRow {
        visible: true
        text: "Night vision"
        subtext: "Green night-vision goggles look, with a little grain"
        checked: ExtrasState.screenNightVision
        onToggled: ExtrasState.screenNightVision = checked
    }

    SliderRow {
        visible: ExtrasState.screenNightVision
        icon: "visibility"
        label: "Night vision brightness"
        valueLabel: ExtrasState.screenNightVisionBoost.toFixed(2) + "x"
        value: (ExtrasState.screenNightVisionBoost - 1) / (3 - 1)
        onMoved: v => ExtrasState.screenNightVisionBoost = 1 + v * (3 - 1)
    }

    SliderRow {
        last: true
        visible: true
        icon: "visibility_off"
        label: "Blue light protection"
        valueLabel: Math.round(ExtrasState.blueCut * 100) + "%"
        value: (ExtrasState.blueCut - 0) / (1 - 0)
        onMoved: v => ExtrasState.blueCut = 0 + v * (1 - 0)
    }

    ExtrasReset {
        what: "screen effects"
        onConfirmed: {
            ExtrasState.screenZoom = false;
            ExtrasState.screenZoomAmt = 0.08;
            ExtrasState.screenZoomBeat = false;
            ExtrasState.screenZoomSens = 1;
            ExtrasState.screenPack = "none";
            ExtrasState.screenPackAmt = 1;
            ExtrasState.nightLight = false;
            ExtrasState.nightTemp = 3800;
            ExtrasState.screenDim = 0;
            ExtrasState.screenInvert = false;
            ExtrasState.screenWave = false;
            ExtrasState.screenWaveAmt = 0.5;
            ExtrasState.screenWaveSpeed = 1;
            ExtrasState.screenBulge = false;
            ExtrasState.screenBulgeAmt = 0.3;
            ExtrasState.screenBulgeSize = 0.45;
            ExtrasState.screenVignette = false;
            ExtrasState.screenVignetteAmt = 0.5;
            ExtrasState.screenBloom = false;
            ExtrasState.screenBloomAmt = 0.5;
            ExtrasState.screenPixel = false;
            ExtrasState.screenPixelSize = 6;
            ExtrasState.screenPixelLevels = 0;
            ExtrasState.screenNightVision = false;
            ExtrasState.screenNightVisionBoost = 1.6;
            ExtrasState.blueCut = 0;
        }
    }

    SectionHeader {
        text: "Fake brightness"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.fakeDim
        visible: true
        text: "Fake brightness slider"
        subtext: "A black sheet over the screen that you can make thicker or thinner. Works on monitors that have no brightness control"
        checked: ExtrasState.fakeDim
        onToggled: ExtrasState.fakeDim = checked
    }

    SliderRow {
        last: true
        visible: ExtrasState.fakeDim
        icon: "brightness_medium"
        label: "Brightness"
        valueLabel: Math.round(ExtrasState.fakeBrightness * 100) + "%"
        value: (ExtrasState.fakeBrightness - 0.05) / (1 - 0.05)
        onMoved: v => ExtrasState.fakeBrightness = 0.05 + v * (1 - 0.05)
    }

    ExtrasReset {
        what: "fake brightness"
        onConfirmed: {
            ExtrasState.fakeDim = false;
            ExtrasState.fakeBrightness = 0.8;
        }
    }

    SectionHeader {
        text: "Shadows"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.shadowOff
        visible: true
        text: "Disable the panel backdrop shadow"
        subtext: "No soft shadow behind the bar, dashboard and the other panels"
        checked: ExtrasState.shadowOff
        onToggled: ExtrasState.shadowOff = checked
    }

    ToggleRow {
        last: true
        visible: true
        text: "Disable window shadows"
        subtext: "Hyprland draws no shadow under your windows"
        checked: ExtrasState.windowShadowOff
        onToggled: ExtrasState.windowShadowOff = checked
    }

    ExtrasReset {
        what: "shadows"
        onConfirmed: {
            ExtrasState.shadowOff = false;
            ExtrasState.windowShadowOff = false;
        }
    }

    SectionHeader {
        text: "Spinning border"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.bdr
        visible: true
        text: "Spinning border"
        subtext: "A gradient border that turns around every window you focus, like borders3.lua, but it speeds up with the music, can pulse thicker and can glow. It sets Hyprland's own border, so turning it off puts your border back. Do not use it together with a borderangle loop animation in your Hyprland config"
        checked: ExtrasState.bdr
        onToggled: ExtrasState.bdr = checked
    }

    Rectangle {
        visible: ExtrasState.bdr
        Layout.fillWidth: true
        implicitHeight: 46 + flow_bdrSource.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Reacts to"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_bdrSource

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["bass", "Bass"], ["beat", "Beats"], ["all", "Everything"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.bdrSource === modelData[0]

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
                        onClicked: ExtrasState.bdrSource = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.bdr
        Layout.fillWidth: true
        implicitHeight: 46 + flow_bdrColour.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Colours"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_bdrColour

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["scheme", "Shell colours"], ["primary", "Primary"], ["tertiary", "Tertiary"], ["rainbow", "Rainbow"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.bdrColour === modelData[0]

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
                        onClicked: ExtrasState.bdrColour = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.bdr
        icon: "speed"
        label: "Speed when quiet"
        valueLabel: Math.round(ExtrasState.bdrSpeed) + "°"
        value: (ExtrasState.bdrSpeed - 10) / (1080 - 10)
        onMoved: v => ExtrasState.bdrSpeed = 10 + v * (1080 - 10)
    }

    SliderRow {
        visible: ExtrasState.bdr
        icon: "graphic_eq"
        label: "Extra speed with the music"
        valueLabel: ExtrasState.bdrReact.toFixed(2) + "x"
        value: (ExtrasState.bdrReact - 0) / (10 - 0)
        onMoved: v => ExtrasState.bdrReact = 0 + v * (10 - 0)
    }

    SliderRow {
        visible: ExtrasState.bdr
        icon: "line_weight"
        label: "Thickness"
        valueLabel: Math.round(ExtrasState.bdrThick) + " px"
        value: (ExtrasState.bdrThick - 1) / (14 - 1)
        onMoved: v => ExtrasState.bdrThick = 1 + v * (14 - 1)
    }

    SliderRow {
        visible: ExtrasState.bdr
        icon: "expand"
        label: "Extra thickness at full volume"
        valueLabel: Math.round(ExtrasState.bdrPulse) + " px"
        value: (ExtrasState.bdrPulse - 0) / (10 - 0)
        onMoved: v => ExtrasState.bdrPulse = 0 + v * (10 - 0)
    }

    ToggleRow {
        visible: ExtrasState.bdr
        text: "Glow"
        subtext: "A soft glow around the focused window in the border colour (Hyprland's decoration glow)"
        checked: ExtrasState.bdrGlow
        onToggled: ExtrasState.bdrGlow = checked
    }

    SliderRow {
        visible: ExtrasState.bdr && ExtrasState.bdrGlow
        icon: "blur_on"
        label: "Glow size"
        valueLabel: Math.round(ExtrasState.bdrGlowRange) + " px"
        value: (ExtrasState.bdrGlowRange - 4) / (120 - 4)
        onMoved: v => ExtrasState.bdrGlowRange = 4 + v * (120 - 4)
    }

    SliderRow {
        last: true
        visible: ExtrasState.bdr
        icon: "timer"
        label: "Time between updates"
        valueLabel: Math.round(ExtrasState.bdrRate) + " ms"
        value: (ExtrasState.bdrRate - 16) / (120 - 16)
        onMoved: v => ExtrasState.bdrRate = 16 + v * (120 - 16)
    }

    ExtrasReset {
        what: "spinning border"
        onConfirmed: {
            ExtrasState.bdr = false;
            ExtrasState.bdrSource = "bass";
            ExtrasState.bdrColour = "scheme";
            ExtrasState.bdrSpeed = 120;
            ExtrasState.bdrReact = 3;
            ExtrasState.bdrThick = 3;
            ExtrasState.bdrPulse = 0;
            ExtrasState.bdrGlow = false;
            ExtrasState.bdrGlowRange = 30;
            ExtrasState.bdrRate = 33;
        }
    }

    SectionHeader {
        text: "Window shadow visualiser"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.wsv
        visible: true
        text: "Window shadow visualiser"
        subtext: "The shadow under every window grows and glows with the music, in colours from the shell. It drives Hyprland's own window shadow settings, so it covers all windows. Many redraws a second: lower the update rate if it stutters. Turning it off puts your shadow settings back"
        checked: ExtrasState.wsv
        onToggled: ExtrasState.wsv = checked
    }

    Rectangle {
        visible: ExtrasState.wsv
        Layout.fillWidth: true
        implicitHeight: 46 + flow_wsvSource.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Follows"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_wsvSource

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["bass", "Bass"], ["beat", "Beats"], ["all", "Everything"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.wsvSource === modelData[0]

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
                        onClicked: ExtrasState.wsvSource = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.wsv
        Layout.fillWidth: true
        implicitHeight: 46 + flow_wsvColour.implicitHeight + 16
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
            id: flow_wsvColour

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["primary", "Primary"], ["secondary", "Secondary"], ["tertiary", "Tertiary"], ["mix", "Primary to tertiary"], ["rainbow", "Rainbow"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.wsvColour === modelData[0]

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
                        onClicked: ExtrasState.wsvColour = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.wsv
        icon: "blur_on"
        label: "Shadow size when quiet"
        valueLabel: Math.round(ExtrasState.wsvRange) + " px"
        value: (ExtrasState.wsvRange - 0) / (60 - 0)
        onMoved: v => ExtrasState.wsvRange = 0 + v * (60 - 0)
    }

    SliderRow {
        visible: ExtrasState.wsv
        icon: "expand"
        label: "Extra size at full volume"
        valueLabel: Math.round(ExtrasState.wsvBoost) + " px"
        value: (ExtrasState.wsvBoost - 0) / (150 - 0)
        onMoved: v => ExtrasState.wsvBoost = 0 + v * (150 - 0)
    }

    SliderRow {
        visible: ExtrasState.wsv
        icon: "graphic_eq"
        label: "Sensitivity"
        valueLabel: ExtrasState.wsvSens.toFixed(2) + "x"
        value: (ExtrasState.wsvSens - 0.3) / (4 - 0.3)
        onMoved: v => ExtrasState.wsvSens = 0.3 + v * (4 - 0.3)
    }

    SliderRow {
        visible: ExtrasState.wsv
        icon: "opacity"
        label: "Strength"
        valueLabel: Math.round(ExtrasState.wsvAlpha * 100) + "%"
        value: (ExtrasState.wsvAlpha - 0.1) / (1 - 0.1)
        onMoved: v => ExtrasState.wsvAlpha = 0.1 + v * (1 - 0.1)
    }

    SliderRow {
        visible: ExtrasState.wsv
        icon: "tune"
        label: "Softness (render power, 1 hard to 4 soft)"
        valueLabel: ExtrasState.wsvPower.toFixed(1)
        value: (ExtrasState.wsvPower - 1) / (4 - 1)
        onMoved: v => ExtrasState.wsvPower = 1 + v * (4 - 1)
    }

    SliderRow {
        visible: ExtrasState.wsv
        icon: "timer"
        label: "Time between updates"
        valueLabel: Math.round(ExtrasState.wsvRate) + " ms"
        value: (ExtrasState.wsvRate - 30) / (200 - 30)
        onMoved: v => ExtrasState.wsvRate = 30 + v * (200 - 30)
    }

    ToggleRow {
        last: true
        visible: ExtrasState.wsv
        text: "Dim glow on windows that are not focused"
        subtext: "The shadow of unfocused windows takes the same colour, fainter"
        checked: ExtrasState.wsvInactive
        onToggled: ExtrasState.wsvInactive = checked
    }

    ExtrasReset {
        what: "window shadow visualiser"
        onConfirmed: {
            ExtrasState.wsv = false;
            ExtrasState.wsvSource = "bass";
            ExtrasState.wsvColour = "mix";
            ExtrasState.wsvRange = 12;
            ExtrasState.wsvBoost = 40;
            ExtrasState.wsvSens = 1.5;
            ExtrasState.wsvAlpha = 0.9;
            ExtrasState.wsvPower = 2;
            ExtrasState.wsvRate = 60;
            ExtrasState.wsvInactive = false;
        }
    }
    }
}
