import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Every few seconds takes the frame that is on screen (mpvpaper, a video wallpaper or the picture) and recolours the shell from it.
Scope {
    id: root

    readonly property string pals: decodeURIComponent(Qt.resolvedUrl("palettes.py").toString().replace("file://", ""))
    readonly property string py: decodeURIComponent(Qt.resolvedUrl("palette.py").toString().replace("file://", ""))
    property bool ready: false
    readonly property string cfg: JSON.stringify({
        "minS": Number(ExtrasState.palMin),
        "maxS": Math.max(Number(ExtrasState.palMin), Number(ExtrasState.palMax)),
        "source": ExtrasState.palSource,
        "skip": ExtrasState.palSkip,
        "shell": ExtrasState.palShell,
        "fadeMs": Number(ExtrasState.palFade)
    })

    Timer {
        interval: 1500
        running: true
        onTriggered: root.ready = true
    }

    onCfgChanged: if (proc.running) {
        proc.running = false;
        again.restart();
    }

    Timer {
        id: again

        interval: 400
        onTriggered: proc.running = root.ready && ExtrasState.palOn && !ExtrasState.ultraPerf
    }

    onReadyChanged: {
        proc.running = ready && ExtrasState.palOn && !ExtrasState.ultraPerf;
        watch.running = ready && ExtrasState.palCustom && !ExtrasState.ultraPerf;
    }

    Connections {
        target: ExtrasState

        function onPalOnChanged(): void {
            proc.running = root.ready && ExtrasState.palOn && !ExtrasState.ultraPerf;
        }
    }

    Process {
        id: proc

        command: ["python3", root.py, "daemon", root.cfg]
        stdout: SplitParser {
            onRead: line => {
                if (line.indexOf("changed") >= 0)
                    ExtrasState.palPulse++;
            }
        }
        onExited: if (root.ready && ExtrasState.palOn)
            again.restart()
    }

    // keeps the custom palettes filled in: it looks at the colour file once a second, so it does not matter how the file is replaced
    Process {
        id: watch

        command: ["python3", root.pals, "watch", String(Number(ExtrasState.palRenderGap))]
        onExited: if (root.ready && ExtrasState.palCustom && !ExtrasState.ultraPerf)
            wAgain.restart()
    }

    Timer {
        id: wAgain

        interval: 1500
        onTriggered: watch.running = root.ready && ExtrasState.palCustom && !ExtrasState.ultraPerf
    }

    Connections {
        target: ExtrasState

        function onPalCustomChanged(): void {
            watch.running = root.ready && ExtrasState.palCustom && !ExtrasState.ultraPerf;
        }

        function onPalRenderGapChanged(): void {
            if (watch.running) {
                watch.running = false;
                wAgain.restart();
            }
        }
    }
}
