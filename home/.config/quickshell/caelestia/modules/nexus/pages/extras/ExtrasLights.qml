import QtQuick
import Quickshell
import Quickshell.Io
import QtQuick.Layouts
import Caelestia.Config
import qs.services
import qs.modules.nexus.common

PageBase {
    id: page

    title: "Lights and sound"
    isSubPage: true

    ColumnLayout {
        id: root

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: page.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

    SectionHeader {
        text: "Listener"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.listener
        text: "Listener"
        subtext: "A spinning cube that turns into each word as it's sung"
        checked: ExtrasState.listener
        onToggled: ExtrasState.listener = checked
    }

    Rectangle {
        visible: ExtrasState.listener
        Layout.fillWidth: true
        implicitHeight: 190
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Cube placement"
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
                    readonly property bool current: Math.abs(ExtrasState.listenerX - px) < 0.01 && Math.abs(ExtrasState.listenerY - py) < 0.01

                    objectName: "cube" + index
                    width: 64
                    height: 40
                    radius: 12
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            ExtrasState.listenerX = parent.px;
                            ExtrasState.listenerY = parent.py;
                        }
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.listener
        icon: "deployed_code"
        label: "Size"
        valueLabel: Math.round(ExtrasState.listenerSize) + " px"
        value: (ExtrasState.listenerSize - 60) / (240 - 60)
        onMoved: v => ExtrasState.listenerSize = 60 + v * (240 - 60)
    }

    SliderRow {
        visible: ExtrasState.listener
        icon: "swap_horiz"
        label: "Horizontal position"
        valueLabel: Math.round(ExtrasState.listenerX * 100) + "%"
        value: (ExtrasState.listenerX - 0) / (1 - 0)
        onMoved: v => ExtrasState.listenerX = 0 + v * (1 - 0)
    }

    SliderRow {
        last: true
        visible: ExtrasState.listener
        icon: "swap_vert"
        label: "Vertical position"
        valueLabel: Math.round(ExtrasState.listenerY * 100) + "%"
        value: (ExtrasState.listenerY - 0) / (1 - 0)
        onMoved: v => ExtrasState.listenerY = 0 + v * (1 - 0)
    }

    ExtrasReset {
        what: "listener"
        onConfirmed: {
            ExtrasState.listener = false;
            ExtrasState.listenerSize = 120;
            ExtrasState.listenerX = 0.5;
            ExtrasState.listenerY = 0.22;
        }
    }

    SectionHeader {
        text: "Keyboard and mouse sounds"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.sfxKeys
        text: "Keyboard sounds"
        subtext: "A click for every key press. Needs your user in the input group: sudo usermod -aG input $USER, then log out and in"
        checked: ExtrasState.sfxKeys
        onToggled: ExtrasState.sfxKeys = checked
    }

    ToggleRow {
        text: "Mouse click sounds"
        subtext: "Left, right and middle button"
        checked: ExtrasState.sfxMouse
        onToggled: ExtrasState.sfxMouse = checked
    }

    Rectangle {
        visible: ExtrasState.sfxKeys
        Layout.fillWidth: true
        implicitHeight: 46 + flow_sfxMethod.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Keyboard method"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_sfxMethod

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["builtin", "Built in (uses the sounds below)"], ["mechsim", "MechSim (the mechsim program)"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.sfxMethod === modelData[0]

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
                        onClicked: ExtrasState.sfxMethod = opt.modelData[0]
                    }
                }
            }
        }
    }

    TextFieldRow {
        visible: (ExtrasState.sfxKeys && ExtrasState.sfxMethod === "mechsim") || (ExtrasState.sfxUi && ExtrasState.sfxUiStyle === "mechsim")
        label: "MechSim pack (run: mechsim packs, to see the names. Needs: yay -S mechsim)"
        value: ExtrasState.sfxMsPack
        onEditingFinished: v => ExtrasState.sfxMsPack = v
    }

    Rectangle {
        visible: (ExtrasState.sfxKeys && ExtrasState.sfxMethod !== 'mechsim') || ExtrasState.sfxMouse
        Layout.fillWidth: true
        implicitHeight: 46 + flow_sfxProfile.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Switch sound"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_sfxProfile

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["reaper", "Leobog Reaper"], ["creamy", "Creamy"], ["deepfried", "Deepfried"], ["membrane", "Membrane"], ["mechvibes", "Mechvibes pack"], ["custom", "My own sounds"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.sfxProfile === modelData[0]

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
                        onClicked: ExtrasState.sfxProfile = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.sfxKeys || ExtrasState.sfxMouse
        icon: "volume_up"
        label: "Volume"
        valueLabel: Math.round(ExtrasState.sfxKeyVol * 100) + "%"
        value: (ExtrasState.sfxKeyVol - 0) / (1 - 0)
        onMoved: v => ExtrasState.sfxKeyVol = 0 + v * (1 - 0)
    }

    ToggleRow {
        visible: ExtrasState.sfxKeys
        text: "Sound when the key comes back up"
        checked: ExtrasState.sfxRelease
        onToggled: ExtrasState.sfxRelease = checked
    }

    TextFieldRow {
        visible: (ExtrasState.sfxKeys || ExtrasState.sfxMouse) && ExtrasState.sfxProfile === "mechvibes"
        label: "Mechvibes pack folder (the one that holds config.json)"
        value: ExtrasState.sfxMvDir
        onEditingFinished: v => ExtrasState.sfxMvDir = v
    }

    TextFieldRow {
        visible: (ExtrasState.sfxKeys || ExtrasState.sfxMouse) && ExtrasState.sfxProfile === "custom"
        label: "Folder with your sounds (wav, ogg, flac, mp3: down*, up*, bigdown*, bigup*, mdown*, mup*)"
        value: ExtrasState.sfxCustomDir
        onEditingFinished: v => ExtrasState.sfxCustomDir = v
    }

    ExtrasReset {
        what: "keyboard and mouse sounds"
        onConfirmed: {
            ExtrasState.sfxKeys = false;
            ExtrasState.sfxMouse = false;
            ExtrasState.sfxMethod = "builtin";
            ExtrasState.sfxMsPack = "leobog-reaper";
            ExtrasState.sfxProfile = "creamy";
            ExtrasState.sfxKeyVol = 0.6;
            ExtrasState.sfxRelease = true;
            ExtrasState.sfxCustomDir = "~/Music/switch-sounds";
            ExtrasState.sfxMvDir = "~/.mechvibes/custom";
        }
    }

    SectionHeader {
        text: "Notification and button sounds"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.sfxNotif
        text: "Notification sound"
        subtext: "Plays when a notification arrives"
        checked: ExtrasState.sfxNotif
        onToggled: ExtrasState.sfxNotif = checked
    }

    Rectangle {
        visible: ExtrasState.sfxNotif
        Layout.fillWidth: true
        implicitHeight: 46 + flow_sfxNotifMode.implicitHeight + 16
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
            id: flow_sfxNotifMode

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["default", "Default chime"], ["custom", "My own file"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.sfxNotifMode === modelData[0]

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
                        onClicked: ExtrasState.sfxNotifMode = opt.modelData[0]
                    }
                }
            }
        }
    }

    TextFieldRow {
        visible: ExtrasState.sfxNotif && ExtrasState.sfxNotifMode === "custom"
        label: "File (ogg, flac, mp3 or wav)"
        value: ExtrasState.sfxNotifFile
        onEditingFinished: v => ExtrasState.sfxNotifFile = v
    }

    SliderRow {
        visible: ExtrasState.sfxNotif
        icon: "volume_up"
        label: "Volume"
        valueLabel: Math.round(ExtrasState.sfxNotifVol * 100) + "%"
        value: (ExtrasState.sfxNotifVol - 0) / (1 - 0)
        onMoved: v => ExtrasState.sfxNotifVol = 0 + v * (1 - 0)
    }

    ToggleRow {
        text: "Button sounds"
        subtext: "A click whenever you press a button in the shell"
        checked: ExtrasState.sfxUi
        onToggled: ExtrasState.sfxUi = checked
    }

    Rectangle {
        visible: ExtrasState.sfxUi
        Layout.fillWidth: true
        implicitHeight: 46 + flow_sfxUiStyle.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Button sound"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_sfxUiStyle

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["creamy", "Creamy"], ["mechanical", "Mechanical"], ["membrane", "Membrane"], ["mechsim", "MechSim pack"], ["custom", "My own file"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.sfxUiStyle === modelData[0]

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
                        onClicked: ExtrasState.sfxUiStyle = opt.modelData[0]
                    }
                }
            }
        }
    }

    TextFieldRow {
        visible: ExtrasState.sfxUi && ExtrasState.sfxUiStyle === "custom"
        label: "Button sound file (mp3, ogg, flac or wav, a short one works best)"
        value: ExtrasState.sfxUiFile
        onEditingFinished: v => ExtrasState.sfxUiFile = v
    }

    SliderRow {
        last: true
        visible: ExtrasState.sfxUi
        icon: "volume_up"
        label: "Button sound volume"
        valueLabel: Math.round(ExtrasState.sfxUiVol * 100) + "%"
        value: (ExtrasState.sfxUiVol - 0) / (1 - 0)
        onMoved: v => ExtrasState.sfxUiVol = 0 + v * (1 - 0)
    }

    ExtrasReset {
        what: "notification and button sounds"
        onConfirmed: {
            ExtrasState.sfxNotif = false;
            ExtrasState.sfxNotifMode = "default";
            ExtrasState.sfxNotifFile = "~/Music/notify.mp3";
            ExtrasState.sfxNotifVol = 0.8;
            ExtrasState.sfxUi = false;
            ExtrasState.sfxUiStyle = "creamy";
            ExtrasState.sfxUiFile = "~/Music/click.mp3";
            ExtrasState.sfxUiVol = 0.6;
        }
    }

    SectionHeader {
        text: "Startup and shutdown sounds"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.sfxStart
        text: "Startup sound"
        subtext: "Once per login, when the shell comes up"
        checked: ExtrasState.sfxStart
        onToggled: ExtrasState.sfxStart = checked
    }

    Rectangle {
        visible: ExtrasState.sfxStart
        Layout.fillWidth: true
        implicitHeight: 46 + flow_sfxStartMode.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Startup sound"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_sfxStartMode

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["default", "Default"], ["custom", "My own file"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.sfxStartMode === modelData[0]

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
                        onClicked: ExtrasState.sfxStartMode = opt.modelData[0]
                    }
                }
            }
        }
    }

    TextFieldRow {
        visible: ExtrasState.sfxStart && ExtrasState.sfxStartMode === "custom"
        label: "Startup file (ogg, flac, mp3 or wav)"
        value: ExtrasState.sfxStartFile
        onEditingFinished: v => ExtrasState.sfxStartFile = v
    }

    ToggleRow {
        text: "Shutdown sound"
        subtext: "Plays when you shut down or restart. The system waits for it, up to about 5 seconds. Logging out of Hyprland on its own cannot play it"
        checked: ExtrasState.sfxStop
        onToggled: ExtrasState.sfxStop = checked
    }

    Rectangle {
        visible: ExtrasState.sfxStop
        Layout.fillWidth: true
        implicitHeight: 46 + flow_sfxStopMode.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Shutdown sound"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_sfxStopMode

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["default", "Default"], ["custom", "My own file"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.sfxStopMode === modelData[0]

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
                        onClicked: ExtrasState.sfxStopMode = opt.modelData[0]
                    }
                }
            }
        }
    }

    TextFieldRow {
        visible: ExtrasState.sfxStop && ExtrasState.sfxStopMode === "custom"
        label: "Shutdown file (ogg, flac, mp3 or wav)"
        value: ExtrasState.sfxStopFile
        onEditingFinished: v => ExtrasState.sfxStopFile = v
    }

    SliderRow {
        last: true
        visible: ExtrasState.sfxStart || ExtrasState.sfxStop
        icon: "volume_up"
        label: "Startup and shutdown volume"
        valueLabel: Math.round(ExtrasState.sfxSysVol * 100) + "%"
        value: (ExtrasState.sfxSysVol - 0) / (1 - 0)
        onMoved: v => ExtrasState.sfxSysVol = 0 + v * (1 - 0)
    }

    ExtrasReset {
        what: "startup and shutdown sounds"
        onConfirmed: {
            ExtrasState.sfxStart = false;
            ExtrasState.sfxStartMode = "default";
            ExtrasState.sfxStartFile = "~/Music/startup.mp3";
            ExtrasState.sfxStop = false;
            ExtrasState.sfxStopMode = "default";
            ExtrasState.sfxStopFile = "~/Music/shutdown.mp3";
            ExtrasState.sfxSysVol = 0.8;
        }
    }

    SectionHeader {
        text: "Scroll Lock pulse"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.numlock
        text: "Scroll Lock visualiser"
        subtext: "Blinks the Scroll Lock light with your music"
        checked: ExtrasState.numlock
        onToggled: ExtrasState.numlock = checked
    }

    LedPicker {
        visible: ExtrasState.numlock
    }

    ToggleRow {
        visible: ExtrasState.numlock
        text: "Audio reactive"
        subtext: "On: the light stays lit while the music is loud. Off: it flashes on each beat"
        checked: ExtrasState.numAudio
        onToggled: ExtrasState.numAudio = checked
    }

    SliderRow {
        visible: ExtrasState.numlock && ExtrasState.numAudio
        icon: "volume_up"
        label: "Loudness needed"
        valueLabel: Math.round(ExtrasState.numThreshold * 100) + "%"
        value: (ExtrasState.numThreshold - 0.05) / (0.9 - 0.05)
        onMoved: v => ExtrasState.numThreshold = 0.05 + v * (0.9 - 0.05)
    }

    SliderRow {
        visible: ExtrasState.numlock && !ExtrasState.numAudio
        icon: "graphic_eq"
        label: "Beat sensitivity"
        valueLabel: Math.round(ExtrasState.numSensitivity * 100) + "%"
        value: (ExtrasState.numSensitivity - 0) / (1 - 0)
        onMoved: v => ExtrasState.numSensitivity = 0 + v * (1 - 0)
    }

    SliderRow {
        visible: ExtrasState.numlock && !ExtrasState.numAudio
        icon: "timer"
        label: "Pulse length"
        valueLabel: Math.round(ExtrasState.pulseMs) + " ms"
        value: (ExtrasState.pulseMs - 40) / (400 - 40)
        onMoved: v => ExtrasState.pulseMs = 40 + v * (400 - 40)
    }

    ToggleRow {
        visible: ExtrasState.numlock && !ExtrasState.numlockReal
        text: "Fade"
        subtext: "Blinks the light very fast so it looks like it dims in and out"
        checked: ExtrasState.numFade
        onToggled: ExtrasState.numFade = checked
    }

    SliderRow {
        visible: ExtrasState.numlock && ExtrasState.numFade && !ExtrasState.numlockReal
        icon: "gradient"
        label: "Fade length"
        valueLabel: Math.round(ExtrasState.fadeMs) + " ms"
        value: (ExtrasState.fadeMs - 100) / (1200 - 100)
        onMoved: v => ExtrasState.fadeMs = 100 + v * (1200 - 100)
    }

    SliderRow {
        visible: ExtrasState.numlock && ExtrasState.numFade && !ExtrasState.numlockReal
        icon: "speed"
        label: "Flicker step (lower = smoother)"
        valueLabel: Math.round(ExtrasState.fadeStep) + " ms"
        value: (ExtrasState.fadeStep - 10) / (40 - 10)
        onMoved: v => ExtrasState.fadeStep = 10 + v * (40 - 10)
    }

    ToggleRow {
        last: true
        visible: ExtrasState.numlock && !ExtrasState.numAudio
        text: "Toggle Scroll Lock itself"
        subtext: "Presses the real key on every beat instead of only lighting the LED"
        checked: ExtrasState.numlockReal
        onToggled: ExtrasState.numlockReal = checked
    }

    ExtrasReset {
        what: "scroll lock pulse"
        onConfirmed: {
            ExtrasState.numlock = false;
            ExtrasState.ledDevice = "";
            ExtrasState.ledLabel = "";
            ExtrasState.numAudio = false;
            ExtrasState.numThreshold = 0.35;
            ExtrasState.numSensitivity = 0.6;
            ExtrasState.pulseMs = 110;
            ExtrasState.numFade = true;
            ExtrasState.fadeMs = 400;
            ExtrasState.fadeStep = 20;
            ExtrasState.numlockReal = false;
        }
    }
    }
}
