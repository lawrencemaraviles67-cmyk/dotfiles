pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services

// Dashboard Clock tab: as many alarms as you like (time, name, days), and a stopwatch with laps.
Item {
    id: root

    property bool isCurrent: false

    // the dashboard only takes keyboard input while this is set
    Binding {
        target: ExtrasState
        property: "chatOpen"
        value: true
        when: root.isCurrent
    }

    Component.onDestruction: if (root.isCurrent)
        ExtrasState.chatOpen = false

    onIsCurrentChanged: if (!isCurrent)
        ExtrasState.chatOpen = false
    property real now: Date.now()
    readonly property var days: ["S", "M", "T", "W", "T", "F", "S"]
    property int ah: 7
    property int am: 30
    property var adays: []
    property var alarmList: {
        try {
            const a = JSON.parse(ExtrasState.alarms);
            return Array.isArray(a) ? a : [];
        } catch (e) {
            return [];
        }
    }
    readonly property real elapsed: Number(ExtrasState.swBase) + (ExtrasState.swRunning ? now - Number(ExtrasState.swStamp) : 0)
    readonly property var laps: {
        try {
            return JSON.parse(ExtrasState.swLaps);
        } catch (e) {
            return [];
        }
    }

    implicitWidth: 840
    implicitHeight: 470

    function pad(n: int): string {
        return (n < 10 ? "0" : "") + n;
    }

    function fmt(ms: real): string {
        const t = Math.floor(ms / 10);
        return pad(Math.floor(t / 6000)) + ":" + pad(Math.floor(t / 100) % 60) + "." + pad(t % 100);
    }

    function saveAlarms(a: var): void {
        ExtrasState.alarms = JSON.stringify(a);
    }

    function addAlarm(): void {
        const a = alarmList.slice();
        a.push({id: String(Date.now()), time: pad(ah) + ":" + pad(am), label: nameField.text.trim(), days: adays.slice().sort(), on: true});
        a.sort((x, y) => x.time < y.time ? -1 : 1);
        saveAlarms(a);
        nameField.text = "";
    }

    function swToggle(): void {
        if (ExtrasState.swRunning) {
            ExtrasState.swBase = String(elapsed);
            ExtrasState.swRunning = false;
        } else {
            ExtrasState.swStamp = String(Date.now());
            ExtrasState.swRunning = true;
        }
    }

    function swLap(): void {
        if (!ExtrasState.swRunning)
            return;
        const l = laps.slice();
        l.unshift(elapsed);
        ExtrasState.swLaps = JSON.stringify(l.slice(0, 40));
    }

    function swReset(): void {
        ExtrasState.swRunning = false;
        ExtrasState.swBase = "0";
        ExtrasState.swLaps = "[]";
    }

    // a small round Material You button
    component Chip: Rectangle {
        id: chip

        property string icon
        property string label
        property bool active
        property color fill: Colours.palette.m3secondaryContainer
        property color ink: Colours.palette.m3onSecondaryContainer
        signal clicked

        implicitWidth: Math.max(40, row.implicitWidth + 24)
        implicitHeight: 40
        radius: ma.pressed ? 8 : active ? 14 : height / 2
        color: active ? Colours.palette.m3primary : fill
        scale: ma.pressed ? 0.94 : 1

        Behavior on radius {
            NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 2 }
        }
        Behavior on scale {
            NumberAnimation { duration: 180; easing.type: Easing.OutBack; easing.overshoot: 2 }
        }
        Behavior on color {
            ColorAnimation { duration: 180 }
        }

        Row {
            id: row

            anchors.centerIn: parent
            spacing: 6

            MaterialIcon {
                visible: chip.icon !== ""
                anchors.verticalCenter: parent.verticalCenter
                text: chip.icon
                color: chip.active ? Colours.palette.m3onPrimary : chip.ink
                fontStyle: Tokens.font.icon.size(20).build()
            }
            Text {
                visible: chip.label !== ""
                anchors.verticalCenter: parent.verticalCenter
                text: chip.label
                color: chip.active ? Colours.palette.m3onPrimary : chip.ink
                font.pixelSize: 14
                font.weight: Font.Medium
            }
        }

        MouseArea {
            id: ma

            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.clicked()
        }
    }

    FrameAnimation {
        running: root.visible && ExtrasState.swRunning
        onTriggered: root.now = Date.now()
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.large

        // ---------------- alarms
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            spacing: Tokens.spacing.medium

            Text {
                text: "Alarms"
                color: Colours.palette.m3primary
                font.pixelSize: 20
                font.weight: Font.Bold
            }

            // ringing
            Rectangle {
                Layout.fillWidth: true
                visible: ExtrasState.alarmRing !== ""
                implicitHeight: 56
                radius: 28
                color: Colours.palette.m3tertiaryContainer

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 20
                    anchors.verticalCenter: parent.verticalCenter
                    text: "⏰  " + ExtrasState.alarmRing
                    color: Colours.palette.m3onTertiaryContainer
                    font.pixelSize: 16
                    font.weight: Font.Bold
                }

                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    Chip {
                        label: "Snooze 5 min"
                        onClicked: {
                            ExtrasState.alarmSnooze = String(Date.now() + 5 * 60000);
                            ExtrasState.alarmRing = "";
                        }
                    }
                    Chip {
                        label: "Stop"
                        active: true
                        onClicked: ExtrasState.alarmRing = ""
                    }
                }
            }

            ListView {
                id: alarms

                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 8
                model: root.alarmList

                add: Transition {
                    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 220 }
                    NumberAnimation { property: "scale"; from: 0.85; to: 1; duration: 300; easing.type: Easing.OutBack }
                }
                remove: Transition {
                    NumberAnimation { property: "opacity"; to: 0; duration: 160 }
                }
                displaced: Transition {
                    NumberAnimation { properties: "y"; duration: 240; easing.type: Easing.OutCubic }
                }

                Text {
                    anchors.centerIn: parent
                    visible: root.alarmList.length === 0
                    text: "No alarms yet"
                    color: Colours.palette.m3outline
                    font.pixelSize: 14
                }

                delegate: Rectangle {
                    id: al

                    required property var modelData
                    required property int index

                    width: alarms.width
                    height: 66
                    radius: 22
                    color: al.modelData.on ? Colours.palette.m3secondaryContainer : Colours.palette.m3surfaceContainer

                    Behavior on color {
                        ColorAnimation { duration: 180 }
                    }

                    Text {
                        id: tm

                        x: 18
                        anchors.verticalCenter: parent.verticalCenter
                        text: al.modelData.time
                        color: al.modelData.on ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurfaceVariant
                        font.pixelSize: 30
                        font.weight: Font.Bold
                    }

                    Column {
                        anchors.left: tm.right
                        anchors.leftMargin: 16
                        anchors.right: sw.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter

                        Text {
                            width: parent.width
                            text: al.modelData.label || "Alarm"
                            elide: Text.ElideRight
                            color: al.modelData.on ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurfaceVariant
                            font.pixelSize: 14
                            font.weight: Font.Medium
                        }
                        Text {
                            width: parent.width
                            text: (al.modelData.days ?? []).length === 0 ? "Once" : (al.modelData.days.length === 7 ? "Every day" : al.modelData.days.map(d => ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"][d]).join(" "))
                            elide: Text.ElideRight
                            color: Colours.palette.m3outline
                            font.pixelSize: 12
                        }
                    }

                    // switch
                    Rectangle {
                        id: sw

                        anchors.right: del.left
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        width: 52
                        height: 30
                        radius: 15
                        color: al.modelData.on ? Colours.palette.m3primary : Colours.palette.m3surfaceVariant

                        Rectangle {
                            width: al.modelData.on ? 22 : 16
                            height: width
                            radius: width / 2
                            anchors.verticalCenter: parent.verticalCenter
                            x: al.modelData.on ? parent.width - width - 4 : 7
                            color: al.modelData.on ? Colours.palette.m3onPrimary : Colours.palette.m3outline

                            Behavior on x {
                                NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 1.8 }
                            }
                            Behavior on width {
                                NumberAnimation { duration: 200 }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const a = root.alarmList.slice();
                                a[al.index] = Object.assign({}, a[al.index], {on: !a[al.index].on});
                                root.saveAlarms(a);
                            }
                        }
                    }

                    MaterialIcon {
                        id: del

                        anchors.right: parent.right
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        text: "delete"
                        color: Colours.palette.m3error
                        fontStyle: Tokens.font.icon.size(22).build()

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.saveAlarms(root.alarmList.filter((_, i) => i !== al.index))
                        }
                    }
                }
            }

            // new alarm
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: setter.implicitHeight + 24
                radius: 24
                color: Colours.palette.m3surfaceContainerHigh

                ColumnLayout {
                    id: setter

                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 8

                    RowLayout {
                        spacing: 6

                        Chip { icon: "remove"; onClicked: root.ah = (root.ah + 23) % 24 }
                        Text {
                            text: root.pad(root.ah)
                            color: Colours.palette.m3onSurface
                            font.pixelSize: 28
                            font.weight: Font.Bold
                        }
                        Chip { icon: "add"; onClicked: root.ah = (root.ah + 1) % 24 }
                        Text {
                            text: ":"
                            color: Colours.palette.m3onSurface
                            font.pixelSize: 28
                            font.weight: Font.Bold
                        }
                        Chip { icon: "remove"; onClicked: root.am = (root.am + 59) % 60 }
                        Text {
                            text: root.pad(root.am)
                            color: Colours.palette.m3onSurface
                            font.pixelSize: 28
                            font.weight: Font.Bold
                        }
                        Chip { icon: "add"; onClicked: root.am = (root.am + 1) % 60 }
                        Item {
                            Layout.fillWidth: true
                        }
                        Chip {
                            icon: "alarm_add"
                            label: "Add"
                            active: true
                            onClicked: root.addAlarm()
                        }
                    }

                    RowLayout {
                        spacing: 6

                        Repeater {
                            model: 7

                            Rectangle {
                                id: dayDot

                                required property int index
                                readonly property bool on: root.adays.includes(index)

                                implicitWidth: 34
                                implicitHeight: 34
                                radius: on ? 10 : 17
                                color: on ? Colours.palette.m3primary : Colours.palette.m3surfaceVariant

                                Behavior on radius {
                                    NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 2 }
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: root.days[dayDot.index]
                                    color: dayDot.on ? Colours.palette.m3onPrimary : Colours.palette.m3onSurfaceVariant
                                    font.pixelSize: 13
                                    font.weight: Font.Medium
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.adays = dayDot.on ? root.adays.filter(d => d !== dayDot.index) : [...root.adays, dayDot.index]
                                }
                            }
                        }

                        StyledTextField {
                            id: nameField

                            Component.onCompleted: text = ExtrasState.alarmDraft
                            onTextChanged: ExtrasState.alarmDraft = text

                            Layout.fillWidth: true
                            placeholderText: "Name (optional)"
                        }
                    }
                }
            }
        }

        // ---------------- stopwatch
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            spacing: Tokens.spacing.medium

            Text {
                text: "Stopwatch"
                color: Colours.palette.m3primary
                font.pixelSize: 20
                font.weight: Font.Bold
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 150
                radius: 36
                color: ExtrasState.swRunning ? Colours.palette.m3primaryContainer : Colours.palette.m3surfaceContainer

                Behavior on color {
                    ColorAnimation { duration: 240 }
                }

                Text {
                    anchors.centerIn: parent
                    text: root.fmt(root.elapsed)
                    color: ExtrasState.swRunning ? Colours.palette.m3onPrimaryContainer : Colours.palette.m3onSurface
                    font.pixelSize: 52
                    font.weight: Font.Bold
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 10

                Chip {
                    icon: ExtrasState.swRunning ? "pause" : "play_arrow"
                    label: ExtrasState.swRunning ? "Pause" : "Start"
                    active: ExtrasState.swRunning
                    onClicked: root.swToggle()
                }
                Chip {
                    icon: "flag"
                    label: "Lap"
                    onClicked: root.swLap()
                }
                Chip {
                    icon: "restart_alt"
                    label: "Reset"
                    onClicked: root.swReset()
                }
            }

            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 4
                model: root.laps

                delegate: Rectangle {
                    id: lap

                    required property var modelData
                    required property int index

                    width: ListView.view.width
                    height: 34
                    radius: 17
                    color: Colours.palette.m3surfaceContainer

                    Text {
                        x: 16
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Lap " + (root.laps.length - lap.index)
                        color: Colours.palette.m3onSurfaceVariant
                        font.pixelSize: 13
                    }
                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.fmt(lap.modelData)
                        color: Colours.palette.m3onSurface
                        font.pixelSize: 14
                        font.weight: Font.Medium
                    }
                }
            }
        }
    }
}
