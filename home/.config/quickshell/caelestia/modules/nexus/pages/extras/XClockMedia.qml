import QtQuick
import Quickshell
import Quickshell.Io
import QtQuick.Layouts
import Caelestia.Config
import qs.services
import qs.modules.nexus.common

PageBase {
    id: page

    title: "Clock, media and notes"
    isSubPage: true

    ColumnLayout {
        id: root

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: page.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

    SectionHeader {
        text: "Equalizer"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.eqTab
        visible: true
        text: "Equalizer in the Media tab"
        subtext: "A ten band equalizer under the player buttons. It makes a new sound output called Caelestia Equalizer, which PipeWire needs a quick restart for the first time. Double click a band to reset it"
        checked: ExtrasState.eqTab
        onToggled: ExtrasState.eqTab = checked
    }

    ToggleRow {
        visible: false
        text: "Equalizer on"
        checked: ExtrasState.eqOn
        onToggled: ExtrasState.eqOn = checked
    }

    SliderRow {
        visible: false
        icon: "equalizer"
        label: "Band 1"
        valueLabel: ExtrasState.eq1.toFixed(1)
        value: (ExtrasState.eq1 - -12) / (12 - -12)
        onMoved: v => ExtrasState.eq1 = -12 + v * (12 - -12)
    }

    SliderRow {
        visible: false
        icon: "equalizer"
        label: "Band 2"
        valueLabel: ExtrasState.eq2.toFixed(1)
        value: (ExtrasState.eq2 - -12) / (12 - -12)
        onMoved: v => ExtrasState.eq2 = -12 + v * (12 - -12)
    }

    SliderRow {
        visible: false
        icon: "equalizer"
        label: "Band 3"
        valueLabel: ExtrasState.eq3.toFixed(1)
        value: (ExtrasState.eq3 - -12) / (12 - -12)
        onMoved: v => ExtrasState.eq3 = -12 + v * (12 - -12)
    }

    SliderRow {
        visible: false
        icon: "equalizer"
        label: "Band 4"
        valueLabel: ExtrasState.eq4.toFixed(1)
        value: (ExtrasState.eq4 - -12) / (12 - -12)
        onMoved: v => ExtrasState.eq4 = -12 + v * (12 - -12)
    }

    SliderRow {
        visible: false
        icon: "equalizer"
        label: "Band 5"
        valueLabel: ExtrasState.eq5.toFixed(1)
        value: (ExtrasState.eq5 - -12) / (12 - -12)
        onMoved: v => ExtrasState.eq5 = -12 + v * (12 - -12)
    }

    SliderRow {
        visible: false
        icon: "equalizer"
        label: "Band 6"
        valueLabel: ExtrasState.eq6.toFixed(1)
        value: (ExtrasState.eq6 - -12) / (12 - -12)
        onMoved: v => ExtrasState.eq6 = -12 + v * (12 - -12)
    }

    SliderRow {
        visible: false
        icon: "equalizer"
        label: "Band 7"
        valueLabel: ExtrasState.eq7.toFixed(1)
        value: (ExtrasState.eq7 - -12) / (12 - -12)
        onMoved: v => ExtrasState.eq7 = -12 + v * (12 - -12)
    }

    SliderRow {
        visible: false
        icon: "equalizer"
        label: "Band 8"
        valueLabel: ExtrasState.eq8.toFixed(1)
        value: (ExtrasState.eq8 - -12) / (12 - -12)
        onMoved: v => ExtrasState.eq8 = -12 + v * (12 - -12)
    }

    SliderRow {
        visible: false
        icon: "equalizer"
        label: "Band 9"
        valueLabel: ExtrasState.eq9.toFixed(1)
        value: (ExtrasState.eq9 - -12) / (12 - -12)
        onMoved: v => ExtrasState.eq9 = -12 + v * (12 - -12)
    }

    SliderRow {
        last: true
        visible: false
        icon: "equalizer"
        label: "Band 10"
        valueLabel: ExtrasState.eq10.toFixed(1)
        value: (ExtrasState.eq10 - -12) / (12 - -12)
        onMoved: v => ExtrasState.eq10 = -12 + v * (12 - -12)
    }

    ExtrasReset {
        what: "equalizer"
        onConfirmed: {
            ExtrasState.eqTab = false;
            ExtrasState.eqOn = false;
            ExtrasState.eq1 = 0;
            ExtrasState.eq2 = 0;
            ExtrasState.eq3 = 0;
            ExtrasState.eq4 = 0;
            ExtrasState.eq5 = 0;
            ExtrasState.eq6 = 0;
            ExtrasState.eq7 = 0;
            ExtrasState.eq8 = 0;
            ExtrasState.eq9 = 0;
            ExtrasState.eq10 = 0;
        }
    }

    SectionHeader {
        text: "Alarm ringtone"
    }

    Rectangle {
        visible: ExtrasState.clockTab
        Layout.fillWidth: true
        implicitHeight: 46 + flow_ringStyle.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Alarm ringtone"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_ringStyle

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["default", "Default"], ["samsung", "Samsung style chime"], ["custom", "My own file (mp3, ogg, flac)"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.ringStyle === modelData[0]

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
                        onClicked: ExtrasState.ringStyle = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.clockTab
        icon: "volume_up"
        label: "Ringtone volume"
        valueLabel: Math.round(ExtrasState.ringVolume * 100) + "%"
        value: (ExtrasState.ringVolume - 0.1) / (1 - 0.1)
        onMoved: v => ExtrasState.ringVolume = 0.1 + v * (1 - 0.1)
    }

    SliderRow {
        visible: ExtrasState.clockTab
        icon: "timer"
        label: "Stop ringing after (seconds)"
        valueLabel: ExtrasState.ringSeconds.toFixed(1)
        value: (ExtrasState.ringSeconds - 10) / (300 - 10)
        onMoved: v => ExtrasState.ringSeconds = 10 + v * (300 - 10)
    }

    TextFieldRow {
        visible: ExtrasState.clockTab && ExtrasState.ringStyle === 'custom'
        label: "Ringtone file"
        subtext: "Full path to an mp3, ogg, flac, wav or m4a file, for example /home/you/Music/ring.flac"
        value: ExtrasState.ringFile
        onEditingFinished: v => ExtrasState.ringFile = v
    }

    RowButton {
        visible: ExtrasState.clockTab
        icon: "play_arrow"
        text: "Play the ringtone"
        onClicked: {
            ExtrasState.alarmRing = "";
            ExtrasState.alarmRing = "Ringtone test";
        }
    }

    ExtrasReset {
        what: "alarm ringtone"
        onConfirmed: {
            ExtrasState.ringStyle = "default";
            ExtrasState.ringFile = "";
            ExtrasState.ringVolume = 1;
            ExtrasState.ringSeconds = 60;
        }
    }

    SectionHeader {
        text: "Weather theming"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.wxTheme
        visible: true
        text: "Weather theming"
        subtext: "The weather tab gets a sky behind it: sunshine when it is hot, snow in winter, cumulus clouds when it is cloudy, and stars on a clear night"
        checked: ExtrasState.wxTheme
        onToggled: ExtrasState.wxTheme = checked
    }

    ToggleRow {
        visible: true
        text: "Weather theming 2: rain"
        subtext: "Rain when it rains, and storms with lightning"
        checked: ExtrasState.wxRain
        onToggled: ExtrasState.wxRain = checked
    }

    Rectangle {
        visible: (ExtrasState.wxTheme || ExtrasState.wxRain)
        Layout.fillWidth: true
        implicitHeight: 46 + flow_wxForce.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Show this sky"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_wxForce

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["auto", "The real weather"], ["sun", "Sunny"], ["snow", "Snow"], ["cloud", "Cumulus clouds"], ["rain", "Rain"], ["storm", "Storm"], ["night", "Clear night"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.wxForce === modelData[0]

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
                        onClicked: ExtrasState.wxForce = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: (ExtrasState.wxTheme || ExtrasState.wxRain)
        icon: "tune"
        label: "Amount of snow, rain and size of the sun"
        valueLabel: ExtrasState.wxIntensity.toFixed(2) + "x"
        value: (ExtrasState.wxIntensity - 0.3) / (2 - 0.3)
        onMoved: v => ExtrasState.wxIntensity = 0.3 + v * (2 - 0.3)
    }

    SliderRow {
        visible: ExtrasState.wxTheme
        icon: "thermostat"
        label: "Counts as hot from (degrees C)"
        valueLabel: ExtrasState.wxHot.toFixed(1)
        value: (ExtrasState.wxHot - 15) / (40 - 15)
        onMoved: v => ExtrasState.wxHot = 15 + v * (40 - 15)
    }

    ToggleRow {
        visible: ExtrasState.wxTheme
        text: "Snow in winter"
        subtext: "From December to February (June to August in the southern half of the world) a sky that is not raining and not hot shows snow"
        checked: ExtrasState.wxSeason
        onToggled: ExtrasState.wxSeason = checked
    }

    ToggleRow {
        last: true
        visible: (ExtrasState.wxTheme || ExtrasState.wxRain)
        text: "Tint the tab with the sky colour"
        checked: ExtrasState.wxTint
        onToggled: ExtrasState.wxTint = checked
    }

    ExtrasReset {
        what: "weather theming"
        onConfirmed: {
            ExtrasState.wxTheme = true;
            ExtrasState.wxRain = true;
            ExtrasState.wxForce = "auto";
            ExtrasState.wxIntensity = 1;
            ExtrasState.wxHot = 30;
            ExtrasState.wxSeason = true;
            ExtrasState.wxTint = true;
        }
    }

    SectionHeader {
        text: "Dashboard tabs"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.perfProfiles
        visible: true
        text: "Power profiles in the Performance tab"
        subtext: "Power saver, balanced and performance buttons (needs power-profiles-daemon)"
        checked: ExtrasState.perfProfiles
        onToggled: ExtrasState.perfProfiles = checked
    }

    ToggleRow {
        visible: true
        text: "Clock tab in the dashboard"
        subtext: "As many alarms as you want, each with a time, a name and days, plus a stopwatch with laps"
        checked: ExtrasState.clockTab
        onToggled: ExtrasState.clockTab = checked
    }

    ToggleRow {
        visible: true
        text: "Notes tab in the dashboard"
        subtext: "Write notes with a name and a description. They are saved in ~/.config/quickshell/caelestia/caelestia-notes/ and also show in Settings"
        checked: ExtrasState.notesTab
        onToggled: ExtrasState.notesTab = checked
    }

    ToggleRow {
        last: true
        visible: false
        text: "Stopwatch running"
        checked: ExtrasState.swRunning
        onToggled: ExtrasState.swRunning = checked
    }

    ExtrasReset {
        what: "dashboard tabs"
        onConfirmed: {
            ExtrasState.perfProfiles = true;
            ExtrasState.clockTab = false;
            ExtrasState.notesTab = false;
            ExtrasState.alarms = "[]";
            ExtrasState.alarmRing = "";
            ExtrasState.alarmSnooze = "0";
            ExtrasState.swBase = "0";
            ExtrasState.swStamp = "0";
            ExtrasState.swLaps = "[]";
            ExtrasState.swRunning = false;
        }
    }

    SectionHeader {
        text: "Calendar events"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.calEvents
        visible: true
        text: "Show events in the dashboard calendar"
        subtext: "Holidays and fun days get a dot on their day and a list under the month"
        checked: ExtrasState.calEvents
        onToggled: ExtrasState.calEvents = checked
    }

    Rectangle {
        visible: ExtrasState.calEvents
        Layout.fillWidth: true
        implicitHeight: 46 + flow_calRegion.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Holidays of"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_calRegion

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["ph", "Philippines"], ["us", "United States"], ["uk", "United Kingdom"], ["ca", "Canada"], ["au", "Australia"], ["none", "Only the worldwide ones"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.calRegion === modelData[0]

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
                        onClicked: ExtrasState.calRegion = opt.modelData[0]
                    }
                }
            }
        }
    }

    ToggleRow {
        visible: ExtrasState.calEvents
        text: "Fun days"
        subtext: "Halloween, Valentine's Day, Easter, Mother's Day, Earth Day and more"
        checked: ExtrasState.calFun
        onToggled: ExtrasState.calFun = checked
    }

    TextFieldRow {
        visible: ExtrasState.calEvents
        first: true
        last: true
        label: "Your own days"
        subtext: "Separate with ; like  03-14 Pi day; 2027-05-20 Anna's birthday  (no year means every year)"
        value: ExtrasState.calCustom
        onEditingFinished: v => ExtrasState.calCustom = v
    }

    ExtrasReset {
        what: "calendar events"
        onConfirmed: {
            ExtrasState.calEvents = false;
            ExtrasState.calRegion = "ph";
            ExtrasState.calFun = true;
            ExtrasState.calCustom = "";
        }
    }
    }
}
