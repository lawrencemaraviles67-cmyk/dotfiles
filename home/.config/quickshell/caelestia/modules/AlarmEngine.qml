import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Fires the alarms from the dashboard's Clock tab, even while the dashboard is closed.
Scope {
    id: root

    property var fired: ({})

    function list(): var {
        try {
            const a = JSON.parse(ExtrasState.alarms);
            return Array.isArray(a) ? a : [];
        } catch (e) {
            return [];
        }
    }

    function pad(n: int): string {
        return (n < 10 ? "0" : "") + n;
    }

    function ring(label: string): void {
        ExtrasState.alarmRing = label || "Alarm";
    }

    function check(): void {
        const now = new Date();
        const hm = pad(now.getHours()) + ":" + pad(now.getMinutes());
        const stamp = now.toDateString() + hm;
        const all = list();
        let changed = false;
        for (const a of all) {
            if (!a.on || a.time !== hm)
                continue;
            if (a.days && a.days.length && !a.days.includes(now.getDay()))
                continue;
            if (fired[a.id] === stamp)
                continue;
            fired[a.id] = stamp;
            ring(a.label || ("Alarm " + hm));
            if (!a.days || !a.days.length) {
                a.on = false;
                changed = true;
            }
        }
        if (changed)
            ExtrasState.alarms = JSON.stringify(all);
        const snooze = Number(ExtrasState.alarmSnooze);
        if (snooze > 0 && Date.now() >= snooze) {
            ExtrasState.alarmSnooze = "0";
            ring("Snoozed alarm");
        }
    }

    Component.onCompleted: ExtrasState.alarmRing = ""

    Timer {
        interval: 1000
        repeat: true
        running: ExtrasState.clockTab
        onTriggered: root.check()
    }

    Connections {
        function onAlarmRingChanged(): void {
            if (ExtrasState.alarmRing) {
                Quickshell.execDetached(["notify-send", "-u", "critical", "-a", "Alarm", "-i", "alarm-clock", ExtrasState.alarmRing, "Open the dashboard Clock tab to stop or snooze"]);
                sound.running = false;
                sound.running = true;
            } else {
                sound.running = false;
            }
        }

        target: ExtrasState
    }

    Process {
        id: sound

        command: ["python3", Quickshell.shellPath("modules/ringtone.py"), ExtrasState.ringStyle, ExtrasState.ringFile, String(ExtrasState.ringVolume), String(ExtrasState.ringSeconds)]
    }
}
