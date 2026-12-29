pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.components
import qs.services

// The screen is covered when you log in, then reveals the desktop the way you picked.
Scope {
    id: root

    property bool playing: false
    property real t: 1
    property int seed: 0

    function play(): void {
        seed = Math.floor(Math.random() * 1000);
        t = 1;
        playing = true;
        hold.restart();
    }

    Timer {
        id: hold

        interval: ExtrasState.loginHold
        onTriggered: anim.restart()
    }

    NumberAnimation {
        id: anim

        target: root
        property: "t"
        from: 1
        to: 0
        duration: ExtrasState.loginMs
        easing.type: Easing.InOutCubic
        onFinished: root.playing = false
    }

    IpcHandler {
        function play(): void {
            root.play();
        }

        target: "loginfx"
    }

    // once per login: a marker in the runtime dir disappears when you log out
    Process {
        id: gate

        command: ["sh", "-c", "f=\"${XDG_RUNTIME_DIR:-/tmp}/caelestia-login-played\"; id=\"${HYPRLAND_INSTANCE_SIGNATURE:-$(date +%s)}\"; if [ \"$(cat \"$f\" 2>/dev/null)\" = \"$id\" ]; then echo no; else printf '%s' \"$id\" > \"$f\"; echo yes; fi"]
        stdout: StdioCollector {
            onStreamFinished: if (text.trim() === "yes")
                root.play()
        }
    }

    // The shell starts before Hyprland is done and before the settings file is read, so it waits for both
    // (up to about 20 seconds) instead of looking once at the moment it starts.
    property int tries: 0

    Timer {
        interval: 500
        repeat: true
        running: true
        onTriggered: {
            root.tries++;
            if (root.tries > 40) {
                stop();
                return;
            }
            if (!ExtrasState.loginAnim || Quickshell.screens.length === 0)
                return;
            stop();
            if (ExtrasState.loginOnce)
                gate.running = true;
            else
                root.play();
        }
    }

    Variants {
        model: root.playing ? Quickshell.screens : []

        PanelWindow {
            id: win

            required property var modelData

            screen: modelData
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "caelestia-login-fx"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region {}

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            TransitionFx {
                anchors.fill: parent
                type: ExtrasState.loginType
                t: root.t
                dir: ExtrasState.loginDir
                seed: root.seed
                cover: ExtrasState.loginColor === "primary" ? Colours.palette.m3primary : ExtrasState.loginColor === "surface" ? Colours.palette.m3surface : "black"
            }

            Column {
                anchors.centerIn: parent
                spacing: 6
                visible: ExtrasState.loginWelcome
                opacity: Math.max(0, Math.min(1, root.t * 2.2 - 0.5))

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatTime(new Date(), "hh:mm")
                    color: ExtrasState.loginColor === "surface" ? Colours.palette.m3onSurface : "white"
                    font.family: "Rubik"
                    font.pixelSize: 72
                    font.weight: Font.Bold
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Welcome back, " + Quickshell.env("USER")
                    color: ExtrasState.loginColor === "surface" ? Colours.palette.m3onSurfaceVariant : Qt.rgba(1, 1, 1, 0.8)
                    font.family: "Rubik"
                    font.pixelSize: 20
                }
            }
        }
    }
}
