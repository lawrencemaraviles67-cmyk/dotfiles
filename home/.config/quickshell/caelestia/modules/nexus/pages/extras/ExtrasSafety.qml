import QtQuick
import Quickshell
import Quickshell.Io
import QtQuick.Layouts
import Caelestia.Config
import qs.services
import qs.modules.nexus.common

PageBase {
    id: page

    title: "Privacy and power"
    isSubPage: true

    ColumnLayout {
        id: root

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: page.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

    SectionHeader {
        text: "Privacy"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.privacy
        text: "Privacy mode"
        subtext: "Your screen records as black and recording audio is muted"
        checked: ExtrasState.privacy
        onToggled: ExtrasState.privacy = checked
    }

    Rectangle {
        visible: ExtrasState.privacyStatus !== ""
        Layout.fillWidth: true
        implicitHeight: statusText.implicitHeight + 28
        radius: 6
        color: ExtrasState.privacyStatus.includes("NOT") || ExtrasState.privacyStatus.includes("didn't") ? Colours.palette.m3errorContainer : Colours.tPalette.m3surfaceContainer

        Text {
            id: statusText

            x: 20
            y: 14
            width: parent.width - 40
            text: ExtrasState.privacyStatus
            wrapMode: Text.WordWrap
            color: ExtrasState.privacyStatus.includes("NOT") || ExtrasState.privacyStatus.includes("didn't") ? Colours.palette.m3onErrorContainer : Colours.palette.m3onSurfaceVariant
            font.pixelSize: 13
        }
    }

    ExtrasReset {
        what: "privacy"
        onConfirmed: {
            ExtrasState.privacy = false;
        }
    }

    SectionHeader {
        text: "Power buttons"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.sessionConfirm
        visible: true
        text: "Ask before a session button"
        subtext: "Shut down, restart, log out and the others ask Are you sure? first"
        checked: ExtrasState.sessionConfirm
        onToggled: ExtrasState.sessionConfirm = checked
    }

    ToggleRow {
        visible: true
        text: "Screen animation before shutting down"
        subtext: "The screen plays an animation before the power button, restart or log out runs"
        checked: ExtrasState.shutdownAnim
        onToggled: ExtrasState.shutdownAnim = checked
    }

    Rectangle {
        visible: ExtrasState.shutdownAnim
        Layout.fillWidth: true
        implicitHeight: 46 + flow_shutdownAnimStyle.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Animation"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_shutdownAnimStyle

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["fade", "Fade"], ["circle", "Iris circle"], ["slide", "Slide"], ["blinds", "Blinds"], ["glitch", "Glitch"], ["zoom", "Zoom"], ["dissolve", "Dissolve"], ["crt", "Old TV"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.shutdownAnimStyle === modelData[0]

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
                        onClicked: ExtrasState.shutdownAnimStyle = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.shutdownAnim && ExtrasState.shutdownAnimStyle === 'slide'
        Layout.fillWidth: true
        implicitHeight: 46 + flow_shutdownDir.implicitHeight + 16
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
            id: flow_shutdownDir

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["up", "Up"], ["down", "Down"], ["left", "Left"], ["right", "Right"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.shutdownDir === modelData[0]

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
                        onClicked: ExtrasState.shutdownDir = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.shutdownAnim
        Layout.fillWidth: true
        implicitHeight: 46 + flow_shutdownColor.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Colour it closes with"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_shutdownColor

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["black", "Black"], ["primary", "Accent colour"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.shutdownColor === modelData[0]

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
                        onClicked: ExtrasState.shutdownColor = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        last: true
        visible: ExtrasState.shutdownAnim
        icon: "timer"
        label: "Animation length"
        valueLabel: Math.round(ExtrasState.shutdownAnimMs) + " ms"
        value: (ExtrasState.shutdownAnimMs - 300) / (3000 - 300)
        onMoved: v => ExtrasState.shutdownAnimMs = 300 + v * (3000 - 300)
    }

    ExtrasReset {
        what: "power buttons"
        onConfirmed: {
            ExtrasState.sessionConfirm = false;
            ExtrasState.sessionRequest = "";
            ExtrasState.shutdownAnim = false;
            ExtrasState.shutdownDir = "up";
            ExtrasState.shutdownColor = "black";
            ExtrasState.shutdownAnimStyle = "crt";
            ExtrasState.shutdownAnimMs = 900;
        }
    }

    SectionHeader {
        text: "Overheat alert"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.overheatWarn
        visible: true
        text: "Overheat alert"
        subtext: "A critical notification that says POWER OFF THE LAPTOP IMMEDIATELY when it gets too hot"
        checked: ExtrasState.overheatWarn
        onToggled: ExtrasState.overheatWarn = checked
    }

    SliderRow {
        visible: ExtrasState.overheatWarn
        icon: "device_thermostat"
        label: "Alert at"
        valueLabel: ExtrasState.overheatTemp.toFixed(1)
        value: (ExtrasState.overheatTemp - 60) / (110 - 60)
        onMoved: v => ExtrasState.overheatTemp = 60 + v * (110 - 60)
    }

    RowButton {
        visible: ExtrasState.overheatWarn
        icon: "notifications_active"
        text: "Send a test alert"
        onClicked: ExtrasState.overheatTest = true
    }

    ExtrasReset {
        what: "overheat alert"
        onConfirmed: {
            ExtrasState.overheatWarn = false;
            ExtrasState.overheatTemp = 90;
        }
    }

    SectionHeader {
        text: "Screenshot"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.ssCard
        visible: true
        text: "Screenshot card in the utilities panel"
        subtext: "Region square, region lasso, fullscreen and focused window"
        checked: ExtrasState.ssCard
        onToggled: ExtrasState.ssCard = checked
    }

    Rectangle {
        visible: ExtrasState.ssCard
        Layout.fillWidth: true
        implicitHeight: 46 + flow_ssMethod.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Method"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_ssMethod

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["grim", "grim"], ["hyprshot", "hyprshot (Hyprland only)"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.ssMethod === modelData[0]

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
                        onClicked: ExtrasState.ssMethod = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.ssCard
        Layout.fillWidth: true
        implicitHeight: 46 + flow_ssOcrLang.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Text recognition language"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_ssOcrLang

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["eng", "English"], ["eng+jpn", "English and Japanese"], ["eng+kor", "English and Korean"], ["eng+jpn+kor", "English, Japanese, Korean"], ["eng+chi_sim", "English and Chinese"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.ssOcrLang === modelData[0]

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
                        onClicked: ExtrasState.ssOcrLang = opt.modelData[0]
                    }
                }
            }
        }
    }

    TextFieldRow {
        visible: ExtrasState.ssCard
        label: "Save screenshots in"
        value: ExtrasState.ssDir
        onEditingFinished: v => ExtrasState.ssDir = v
    }

    ToggleRow {
        visible: ExtrasState.ssCard
        text: "grim / hyprshot chips"
        subtext: "The two small buttons at the top that pick the screenshot method"
        checked: ExtrasState.ssShowMethod
        onToggled: ExtrasState.ssShowMethod = checked
    }

    ToggleRow {
        visible: ExtrasState.ssCard
        text: "Region square button"
        checked: ExtrasState.ssBtnSquare
        onToggled: ExtrasState.ssBtnSquare = checked
    }

    ToggleRow {
        visible: ExtrasState.ssCard
        text: "Region lasso button"
        checked: ExtrasState.ssBtnLasso
        onToggled: ExtrasState.ssBtnLasso = checked
    }

    ToggleRow {
        visible: ExtrasState.ssCard
        text: "Fullscreen button"
        checked: ExtrasState.ssBtnFull
        onToggled: ExtrasState.ssBtnFull = checked
    }

    ToggleRow {
        visible: ExtrasState.ssCard
        text: "Focused window button"
        checked: ExtrasState.ssBtnWindow
        onToggled: ExtrasState.ssBtnWindow = checked
    }

    ToggleRow {
        visible: ExtrasState.ssCard
        text: "Text from region button"
        checked: ExtrasState.ssBtnOcr
        onToggled: ExtrasState.ssBtnOcr = checked
    }

    ToggleRow {
        visible: ExtrasState.ssCard
        text: "Text from screen button"
        checked: ExtrasState.ssBtnOcrfull
        onToggled: ExtrasState.ssBtnOcrfull = checked
    }

    ToggleRow {
        visible: ExtrasState.ssCard
        text: "Copy to the clipboard"
        subtext: "hyprshot always copies"
        checked: ExtrasState.ssCopy
        onToggled: ExtrasState.ssCopy = checked
    }

    ToggleRow {
        last: true
        visible: ExtrasState.ssCard
        text: "Show a notification"
        checked: ExtrasState.ssNotify
        onToggled: ExtrasState.ssNotify = checked
    }

    ExtrasReset {
        what: "screenshot"
        onConfirmed: {
            ExtrasState.ssCard = true;
            ExtrasState.ssMethod = "grim";
            ExtrasState.ssOcrLang = "eng";
            ExtrasState.ssDir = "~/Pictures/Screenshots";
            ExtrasState.ssShowMethod = true;
            ExtrasState.ssBtnSquare = true;
            ExtrasState.ssBtnLasso = true;
            ExtrasState.ssBtnFull = true;
            ExtrasState.ssBtnWindow = true;
            ExtrasState.ssBtnOcr = true;
            ExtrasState.ssBtnOcrfull = true;
            ExtrasState.ssCopy = true;
            ExtrasState.ssNotify = true;
        }
    }

    SectionHeader {
        text: "Utilities tools"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.utilTools
        visible: true
        text: "Tools card in the utilities panel"
        subtext: "Colour picker, What's this? and Kill a window"
        checked: ExtrasState.utilTools
        onToggled: ExtrasState.utilTools = checked
    }

    ToggleRow {
        visible: ExtrasState.utilTools
        text: "Colour picker button"
        subtext: "Uses hyprpicker: click anywhere on the screen, the colour is copied"
        checked: ExtrasState.utilPicker
        onToggled: ExtrasState.utilPicker = checked
    }

    ToggleRow {
        visible: ExtrasState.utilTools
        text: "What's this? buttons"
        subtext: "Takes a screenshot of a region or the whole screen and asks the AI what it is. Uses the key and model from the AI chat settings (the model has to read pictures)"
        checked: ExtrasState.utilWhat
        onToggled: ExtrasState.utilWhat = checked
    }

    ToggleRow {
        visible: ExtrasState.utilTools && ExtrasState.utilWhat
        text: "What's this? Region button"
        checked: ExtrasState.utilWhatRegion
        onToggled: ExtrasState.utilWhatRegion = checked
    }

    ToggleRow {
        visible: ExtrasState.utilTools && ExtrasState.utilWhat
        text: "What's this? Screen button"
        checked: ExtrasState.utilWhatFull
        onToggled: ExtrasState.utilWhatFull = checked
    }

    ToggleRow {
        visible: ExtrasState.utilTools && ExtrasState.utilPicker
        text: "hex chip"
        subtext: "The small chips next to Tools that pick how a picked colour is copied"
        checked: ExtrasState.utilFmtHex
        onToggled: ExtrasState.utilFmtHex = checked
    }

    ToggleRow {
        visible: ExtrasState.utilTools && ExtrasState.utilPicker
        text: "rgb chip"
        checked: ExtrasState.utilFmtRgb
        onToggled: ExtrasState.utilFmtRgb = checked
    }

    ToggleRow {
        visible: ExtrasState.utilTools && ExtrasState.utilPicker
        text: "hsl chip"
        checked: ExtrasState.utilFmtHsl
        onToggled: ExtrasState.utilFmtHsl = checked
    }

    TextFieldRow {
        visible: ExtrasState.utilTools && ExtrasState.utilWhat
        label: "What's this? question"
        subtext: "Empty means: what is this, briefly and clearly"
        value: ExtrasState.utilWhatPrompt
        onEditingFinished: v => ExtrasState.utilWhatPrompt = v
    }

    ToggleRow {
        last: true
        visible: ExtrasState.utilTools
        text: "Kill a window button"
        subtext: "Click it, confirm, then click any window to close it at once, like xkill (hyprctl kill)"
        checked: ExtrasState.utilKill
        onToggled: ExtrasState.utilKill = checked
    }

    ExtrasReset {
        what: "utilities tools"
        onConfirmed: {
            ExtrasState.utilTools = true;
            ExtrasState.utilPicker = true;
            ExtrasState.utilWhat = true;
            ExtrasState.utilWhatRegion = true;
            ExtrasState.utilWhatFull = true;
            ExtrasState.utilFmtHex = true;
            ExtrasState.utilFmtRgb = true;
            ExtrasState.utilFmtHsl = true;
            ExtrasState.utilWhatPrompt = "";
            ExtrasState.utilKill = true;
        }
    }

    SectionHeader {
        text: "Login transition"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.loginAnim
        visible: true
        text: "Transition on login"
        subtext: "The screen is covered when the shell starts after you log in, then reveals your desktop"
        checked: ExtrasState.loginAnim
        onToggled: ExtrasState.loginAnim = checked
    }

    Rectangle {
        visible: ExtrasState.loginAnim
        Layout.fillWidth: true
        implicitHeight: 46 + flow_loginType.implicitHeight + 16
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
            id: flow_loginType

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["fade", "Fade"], ["circle", "Iris circle"], ["slide", "Slide"], ["blinds", "Blinds"], ["glitch", "Glitch"], ["zoom", "Zoom"], ["dissolve", "Dissolve"], ["crt", "Old TV"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.loginType === modelData[0]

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
                        onClicked: ExtrasState.loginType = opt.modelData[0]
                    }
                }
            }
        }
    }

    Rectangle {
        visible: ExtrasState.loginAnim && ExtrasState.loginType === 'slide'
        Layout.fillWidth: true
        implicitHeight: 46 + flow_loginDir.implicitHeight + 16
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
            id: flow_loginDir

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["up", "Up"], ["down", "Down"], ["left", "Left"], ["right", "Right"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.loginDir === modelData[0]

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
                        onClicked: ExtrasState.loginDir = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.loginAnim
        icon: "timer"
        label: "Duration"
        valueLabel: Math.round(ExtrasState.loginMs) + " ms"
        value: (ExtrasState.loginMs - 300) / (5000 - 300)
        onMoved: v => ExtrasState.loginMs = 300 + v * (5000 - 300)
    }

    SliderRow {
        visible: ExtrasState.loginAnim
        icon: "hourglass_bottom"
        label: "Hold the cover before revealing"
        valueLabel: Math.round(ExtrasState.loginHold) + " ms"
        value: (ExtrasState.loginHold - 0) / (4000 - 0)
        onMoved: v => ExtrasState.loginHold = 0 + v * (4000 - 0)
    }

    Rectangle {
        visible: ExtrasState.loginAnim
        Layout.fillWidth: true
        implicitHeight: 46 + flow_loginColor.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Cover colour"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_loginColor

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["black", "Black"], ["surface", "Your theme"], ["primary", "Accent colour"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.loginColor === modelData[0]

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
                        onClicked: ExtrasState.loginColor = opt.modelData[0]
                    }
                }
            }
        }
    }

    ToggleRow {
        visible: true
        text: "Unlock blends into the desktop"
        subtext: "On unlock the blurred lock screen sharpens into your desktop instead of fading to black"
        checked: ExtrasState.lockBlend
        onToggled: ExtrasState.lockBlend = checked
    }

    ToggleRow {
        visible: ExtrasState.loginAnim
        text: "Clock and welcome while it is covered"
        checked: ExtrasState.loginWelcome
        onToggled: ExtrasState.loginWelcome = checked
    }

    ToggleRow {
        visible: ExtrasState.loginAnim
        text: "Only once per login"
        subtext: "Restarting the shell does not play it again"
        checked: ExtrasState.loginOnce
        onToggled: ExtrasState.loginOnce = checked
    }

    RowButton {
        visible: ExtrasState.loginAnim
        icon: "play_arrow"
        text: "Preview the login transition"
        onClicked: Quickshell.execDetached(["qs", "-c", "caelestia", "ipc", "call", "loginfx", "play"])
    }

    ExtrasReset {
        what: "login transition"
        onConfirmed: {
            ExtrasState.loginAnim = false;
            ExtrasState.loginType = "circle";
            ExtrasState.loginDir = "up";
            ExtrasState.loginMs = 1200;
            ExtrasState.loginHold = 500;
            ExtrasState.loginColor = "black";
            ExtrasState.lockBlend = true;
            ExtrasState.loginWelcome = true;
            ExtrasState.loginOnce = true;
        }
    }

    SectionHeader {
        text: "Earbang protection"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.earbang
        text: "Earbang protection"
        subtext: "Never lets the volume go above the limit"
        checked: ExtrasState.earbang
        onToggled: ExtrasState.earbang = checked
    }

    SliderRow {
        visible: ExtrasState.earbang
        icon: "volume_up"
        label: "Volume limit"
        valueLabel: Math.round(ExtrasState.maxVolume * 100) + "%"
        value: (ExtrasState.maxVolume - 0.1) / (1 - 0.1)
        onMoved: v => ExtrasState.maxVolume = 0.1 + v * (1 - 0.1)
    }

    ToggleRow {
        visible: ExtrasState.earbang
        text: "Safe volume on device switch"
        subtext: "Turns it down when headphones or a speaker take over"
        checked: ExtrasState.dropOnSwitch
        onToggled: ExtrasState.dropOnSwitch = checked
    }

    SliderRow {
        last: true
        visible: ExtrasState.earbang && ExtrasState.dropOnSwitch
        icon: "headphones"
        label: "Safe volume"
        valueLabel: Math.round(ExtrasState.safeVolume * 100) + "%"
        value: (ExtrasState.safeVolume - 0.05) / (1 - 0.05)
        onMoved: v => ExtrasState.safeVolume = 0.05 + v * (1 - 0.05)
    }

    ExtrasReset {
        what: "earbang protection"
        onConfirmed: {
            ExtrasState.earbang = false;
            ExtrasState.maxVolume = 0.7;
            ExtrasState.dropOnSwitch = true;
            ExtrasState.safeVolume = 0.3;
        }
    }
    }
}
