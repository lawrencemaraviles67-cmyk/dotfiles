pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.services

Scope {
    id: root

    // ---- tweak these ----
    property real zoom: ExtrasState.parallax ? ExtrasState.zoom : 1 // desktop-extras-was:    property real zoom: 1.15         // extra size to pan across (1.15 = 15%)
    property int workspaceCount: ExtrasState.wsCount // desktop-extras-was:    property int workspaceCount: 5   // workspace that reaches the far edge
    property int duration: ExtrasState.duration // desktop-extras-was:    property int duration: 1800       // ms per workspace slide
    property bool reverse: ExtrasState.reverse // desktop-extras-was:    property bool reverse: false     // flip workspace direction
    property real cursorShare: ExtrasState.parallax && ExtrasState.followCursor ? ExtrasState.cursorShare : 0 // desktop-extras-was:    property real cursorShare: 0.35  // 0..1, how much of the sideways room the cursor gets
    property real cursorSmooth: ExtrasState.cursorSmooth // desktop-extras-was:    property real cursorSmooth: 2.5    // lower = floatier, higher = snappier
    property string mpvOptions: "loop-file=inf no-audio hwdec=auto-safe panscan=1.0 start=00:06"
    // ---------------------

    property string video: ""
// >>> desktop-extras

    property string pendingVideo: ""

    function switchTo(path: string): void {
        if (path === video)
            return;
        if (!(ExtrasState.wtOn && !ExtrasState.ultraPerf)) {
            video = path;
        } else if (video !== "") {
            pendingVideo = path;
            overlay.run(Wallpapers.current, path !== "", path !== "" ? zoom : 1);
        } else if (path !== "") {
            pendingVideo = path;
            startLater.restart();
        } else {
            video = "";
        }
    }

    WallTransOverlay {
        id: overlay

        onDone: {
            root.video = root.pendingVideo;
            if (root.pendingVideo !== "")
                holdT.restart();
        }
    }

    Timer {
        id: holdT

        interval: 1700
        onTriggered: overlay.release()
    }

    Timer {
        id: startLater

        interval: ExtrasState.wtMs + 200
        onTriggered: root.video = root.pendingVideo
    }

// <<< desktop-extras
    property real cursorX: -1
    property real cursorY: -1

    Process {
        running: root.video !== "" && root.cursorShare > 0
        command: ["sh", "-c", "while :; do hyprctl cursorpos; sleep 0.03; done"]
        stdout: SplitParser {
            onRead: line => {
                const p = line.split(",").map(Number);
                if (p.length === 2 && !isNaN(p[0]) && !isNaN(p[1])) {
                    root.cursorX = p[0];
                    root.cursorY = p[1];
                }
            }
        }
    }
    readonly property string statePath: `${Quickshell.env("HOME")}/.local/state/caelestia-mpv-parallax`

    FileView {
        id: state

        path: root.statePath
        printErrors: false
        onLoaded: root.video = text().trim()
    }

    IpcHandler {
        target: "parallax"

        function set(path: string): void {
            root.video = path;
            state.setText(path);
        }

// >>> desktop-extras
        function change(path: string): void {
            root.switchTo(path);
            state.setText(path);
        }

        function unset(): void {
            root.switchTo("");
            state.setText("");
        }


// <<< desktop-extras
        function pos(): string {
            const all = screens.instances;
            const i = all.find(s => s.modelData.name === Hypr.focusedMonitor?.name) ?? all[0];
            return i ? `${root.zoom} ${i.panX.toFixed(5)} ${i.shownY.toFixed(5)}` : `${root.zoom} 0 0`; // desktop-extras-was:            return i ? `${root.zoom} ${i.panX.toFixed(5)} ${i.curY.toFixed(5)}` : `${root.zoom} 0 0`;
        }

        function stop(): void {
            root.video = "";
            state.setText("");
        }
    }

    Variants {
        id: screens

        model: Quickshell.screens

        Scope {
            id: inst

            required property ShellScreen modelData

            readonly property HyprlandMonitor mon: Hypr.monitorFor(modelData)
            readonly property string sockPath: `${Quickshell.env("XDG_RUNTIME_DIR")}/caelestia-parallax-${modelData.name}.sock`
            property int ws: 1
            readonly property int liveWs: Number(mon?.activeWorkspace?.name) || 0
            // named workspaces keep the last position
            onLiveWsChanged: if (liveWs > 0) ws = liveWs
            Component.onCompleted: if (liveWs > 0) ws = liveWs

// >>> desktop-extras

            // the shell's background window is shown again after mpvpaper has started, so it is mapped later and ends up above the video
            readonly property bool up: proc.running
            onUpChanged: {
                ExtrasState.mpvUp = up;
                if (up) {
                    remapT.round = 0;
                    remapT.interval = 1400;
                    remapT.restart();
                }
            }

            Timer {
                id: remapT

                property int round: 0

                onTriggered: {
                    ExtrasState.bgRemap = true;
                    backT.restart();
                }
            }

            Timer {
                id: backT

                interval: 150
                onTriggered: {
                    ExtrasState.bgRemap = false;
                    if (remapT.round === 0 && inst.up) {
                        remapT.round = 1;
                        remapT.interval = 3500;
                        remapT.restart();
                    }
                }
            }


// <<< desktop-extras
            readonly property real maxPan: (1 - 1 / root.zoom) / 2
            readonly property real t: root.workspaceCount > 1 ? Math.min((ws - 1) % 10, root.workspaceCount - 1) / (root.workspaceCount - 1) : 0.5 // desktop-extras-was:            readonly property real t: root.workspaceCount > 1 ? Math.min((ws - 1) % 9, root.workspaceCount - 1) / (root.workspaceCount - 1) : 0.5
            property real wsPan: (0.5 - t) * 2 * maxPan * (ExtrasState.wsSlide ? 1 : 0) * (1 - root.cursorShare) * (root.reverse ? -1 : 1) // desktop-extras-was:            property real wsPan: (0.5 - t) * 2 * maxPan * (1 - root.cursorShare) * (root.reverse ? -1 : 1)

            Behavior on wsPan {
                NumberAnimation {
                    duration: root.duration
                    easing.type: Easing.OutExpo
                }
            }

            // cursor position on this screen, -1..1 (0 when it's on another screen)
            readonly property real nx: (root.cursorX - modelData.x) / modelData.width * 2 - 1
            readonly property real ny: (root.cursorY - modelData.y) / modelData.height * 2 - 1
            readonly property bool here: Math.abs(nx) <= 1 && Math.abs(ny) <= 1
            readonly property real targetX: here ? -nx * maxPan * root.cursorShare : 0
            readonly property real targetY: here && root.cursorShare > 0 ? -ny * maxPan * (ExtrasState.wsSlide && ExtrasState.wsAxis === "vertical" ? root.cursorShare : 1) : 0 // desktop-extras-was:            readonly property real targetY: here ? -ny * maxPan : 0
            property real curX: 0
            property real curY: 0
            property double lastTick: 0

            Timer {
                interval: 16
                repeat: true
                running: proc.running && (Math.abs(inst.targetX - inst.curX) > 0.0001 || Math.abs(inst.targetY - inst.curY) > 0.0001)
                onRunningChanged: inst.lastTick = Date.now()
                onTriggered: {
                    const now = Date.now();
                    const k = 1 - Math.exp(-root.cursorSmooth * Math.min(now - inst.lastTick, 100) / 1000);
                    inst.lastTick = now;
                    inst.curX += (inst.targetX - inst.curX) * k;
                    inst.curY += (inst.targetY - inst.curY) * k;
                }
            }

            readonly property real panX: (ExtrasState.wsAxis === "vertical" ? 0 : wsPan) + curX // desktop-extras-was:            readonly property real panX: wsPan + curX

            function send(prop: string, value: real): void {
                if (bridge.running)
                    bridge.write(`${prop} ${value.toFixed(6)}\n`);
            }

            readonly property real shownX: panX + ExtrasState.shakeX / modelData.width; onShownXChanged: send("video-pan-x", shownX) // desktop-extras-was:            onPanXChanged: send("video-pan-x", panX)
            readonly property real shownY: curY + (ExtrasState.wsAxis === "vertical" ? wsPan : 0) + ExtrasState.shakeY / modelData.height; onShownYChanged: send("video-pan-y", shownY) // desktop-extras-was:            onCurYChanged: send("video-pan-y", curY)
// >>> desktop-extras
            readonly property real liveZoom: Math.log2(root.zoom * ExtrasState.shakeScale)
            onLiveZoomChanged: send("video-zoom", liveZoom)
            readonly property real glowK: ExtrasState.vidGlow ? ExtrasState.bassNow * ExtrasState.vidGlowAmt : 0
            onGlowKChanged: {
                const m = ExtrasState.vidGlowMode;
                send("brightness", m === "sat" ? 0 : glowK * 32);
                send("saturation", m === "bright" ? 0 : glowK * 40);
            }
// <<< desktop-extras

            readonly property string video: ExtrasState.ultraPerf ? "" : root.video // desktop-extras-was:            readonly property string video: root.video
            onVideoChanged: {
                proc.running = false;
                launch.restart();
            }

            Timer {
                id: launch

                interval: 300
                onTriggered: {
                    if (proc.running)
                        restart();
                    else if (inst.video)
                        proc.running = true;
                }
            }

            Process {
                id: proc

                command: ["mpvpaper", "-o", `${root.mpvOptions} video-zoom=${Math.log2(root.zoom)} video-pan-x=${inst.panX} video-pan-y=${inst.shownY} input-ipc-server=${inst.sockPath}`, inst.modelData.name, inst.video] // desktop-extras-was:                command: ["mpvpaper", "-o", `${root.mpvOptions} video-zoom=${Math.log2(root.zoom)} video-pan-x=${inst.panX} video-pan-y=${inst.curY} input-ipc-server=${inst.sockPath}`, inst.modelData.name, inst.video]
            }

            // talks to mpv through a helper; Quickshell's Socket never delivered here
            Process {
                id: bridge

                running: proc.running
                stdinEnabled: true
                command: ["python3", "-u", Quickshell.shellPath("modules/background/mpv-bridge.py"), inst.sockPath]
                onStarted: {
// >>> desktop-extras
                    inst.send("video-zoom", inst.liveZoom);
// <<< desktop-extras
                    inst.send("video-pan-x", inst.panX);
                    inst.send("video-pan-y", inst.shownY); // desktop-extras-was:                    inst.send("video-pan-y", inst.curY);
                }
            }
        }
    }
}
