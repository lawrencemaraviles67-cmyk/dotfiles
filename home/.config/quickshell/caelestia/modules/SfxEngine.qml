import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Runs the sound engine (sfx.py) while any sound is switched on, and tells it about button presses.
Scope {
    id: root

    readonly property string py: decodeURIComponent(Qt.resolvedUrl("sfx.py").toString().replace("file://", ""))
    readonly property string sh: decodeURIComponent(Qt.resolvedUrl("mechsim.sh").toString().replace("file://", ""))
    readonly property bool ms: ExtrasState.sfxKeys && ExtrasState.sfxMethod === "mechsim" && !ExtrasState.ultraPerf
    readonly property bool ownKeys: ExtrasState.sfxKeys && ExtrasState.sfxMethod !== "mechsim"
    property bool msRunning: false
    readonly property bool wanted: ownKeys || ExtrasState.sfxMouse || ExtrasState.sfxNotif || ExtrasState.sfxUi || ExtrasState.sfxStart || ExtrasState.sfxStop
    property bool ready: false
    readonly property string cfg: JSON.stringify({
        "keys": root.ownKeys,
        "mouse": ExtrasState.sfxMouse,
        "profile": ExtrasState.sfxProfile,
        "keyVol": Number(ExtrasState.sfxKeyVol),
        "release": ExtrasState.sfxRelease,
        "customDir": ExtrasState.sfxCustomDir,
        "mvDir": ExtrasState.sfxMvDir,
        "msPack": ExtrasState.sfxMsPack,
        "notif": ExtrasState.sfxNotif,
        "notifCustom": ExtrasState.sfxNotifMode === "custom",
        "notifFile": ExtrasState.sfxNotifFile,
        "notifVol": Number(ExtrasState.sfxNotifVol),
        "ui": ExtrasState.sfxUi,
        "uiStyle": ExtrasState.sfxUiStyle,
        "uiFile": ExtrasState.sfxUiFile,
        "uiVol": Number(ExtrasState.sfxUiVol),
        "start": ExtrasState.sfxStart,
        "startCustom": ExtrasState.sfxStartMode === "custom",
        "startFile": ExtrasState.sfxStartFile,
        "stop": ExtrasState.sfxStop,
        "stopCustom": ExtrasState.sfxStopMode === "custom",
        "stopFile": ExtrasState.sfxStopFile,
        "sysVol": Number(ExtrasState.sfxSysVol)
    })

    // MechSim does the keyboard when it is chosen: its config is written and it is started, or stopped when switched off
    function applyMs(): void {
        if (!ready)
            return;
        if (ms) {
            msRunning = true;
            Quickshell.execDetached(["bash", sh, "apply", ExtrasState.sfxMsPack, String(Math.round(Number(ExtrasState.sfxKeyVol) * 100))]);
        } else if (msRunning) {
            msRunning = false;
            Quickshell.execDetached(["bash", sh, "off"]);
        }
    }

    Timer {
        id: msApply

        interval: 700
        onTriggered: root.applyMs()
    }

    onMsChanged: msApply.restart()
    Connections {
        target: ExtrasState

        function onSfxMsPackChanged(): void {
            msApply.restart();
        }

        function onSfxKeyVolChanged(): void {
            if (root.ms)
                msApply.restart();
        }
    }

    // the settings file is read a moment after the shell starts, so the engine waits for it
    Timer {
        interval: 1500
        running: true
        onTriggered: root.ready = true
    }

    // a changed setting restarts the engine with the new ones
    onCfgChanged: if (proc.running) {
        proc.running = false;
        again.restart();
    }

    Timer {
        id: again

        interval: 400
        onTriggered: proc.running = root.ready && root.wanted && !ExtrasState.ultraPerf
    }

    onReadyChanged: {
        proc.running = ready && wanted && !ExtrasState.ultraPerf;
        msApply.restart();
    }
    onWantedChanged: proc.running = ready && wanted && !ExtrasState.ultraPerf

    Process {
        id: proc

        stdinEnabled: true
        command: ["python3", root.py, "daemon", root.cfg]
        onExited: if (root.ready && root.wanted)
            again.restart()
    }

    Connections {
        target: ExtrasState

        function onUiClickChanged(): void {
            if (proc.running && ExtrasState.sfxUi)
                proc.write("ui\n");
        }
    }
}
