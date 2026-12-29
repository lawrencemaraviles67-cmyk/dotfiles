import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Sends a critical notification when the laptop gets too hot.
Scope {
    id: root

    property real temp: 0
    property real lastSent: 0
    readonly property real limit: ExtrasState.overheatTemp

    function alert(t: real): void {
        const body = "The laptop is overheating: " + Math.round(t) + "°C";
        Quickshell.execDetached(["sh", "-c", 'notify-send -u critical -t 0 -a Overheating -i dialog-error "POWER OFF THE LAPTOP IMMEDIATELY" "$1" || gdbus call --session --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications --method org.freedesktop.Notifications.Notify Overheating 0 dialog-error "POWER OFF THE LAPTOP IMMEDIATELY" "$1" "[]" "{\'urgency\': <byte 2>}" 0', "sh", body]);
    }

    function check(t: real): void {
        if (isNaN(t) || t <= 0)
            return;
        temp = t;
        if (t >= limit) {
            // keeps shouting once a minute for as long as it stays hot
            if (Date.now() - lastSent > 60000) {
                lastSent = Date.now();
                alert(t);
            }
        } else if (t < limit - 5) {
            lastSent = 0;
        }
    }

    // from the settings page: send one now to see what it looks like
    readonly property bool testNow: ExtrasState.overheatTest
    onTestNowChanged: {
        if (testNow) {
            alert(Math.max(temp, limit));
            ExtrasState.overheatTest = false;
        }
    }

    Timer {
        interval: 5000
        running: ExtrasState.overheatWarn
        repeat: true
        triggeredOnStart: true
        onTriggered: reader.running = true
    }

    Process {
        id: reader

        command: ["sh", "-c", "cat /sys/class/hwmon/hwmon*/temp*_input /sys/class/thermal/thermal_zone*/temp 2>/dev/null | awk '$1 > 0 && $1 < 150000' | sort -n | tail -1"]
        stdout: StdioCollector {
            onStreamFinished: root.check(parseInt(text) / 1000)
        }
    }
}
