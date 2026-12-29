import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Voice typing: while it is switched on, whatever you say is typed into the window you are using.
Scope {
    id: root

    readonly property string py: Quickshell.shellPath("modules/voicetype.py")
    readonly property string listen: Quickshell.shellPath("modules/dashboard/speak-listen.py")
    readonly property bool gem: ExtrasState.chatProvider !== "llama"
    // everything that changes the way it runs; when this changes it starts again with the new settings
    readonly property string sig: [ExtrasState.vtWake, ExtrasState.vtSilence, ExtrasState.vtSens, ExtrasState.vtCmds, ExtrasState.vtPunct, ExtrasState.vtSpace, ExtrasState.vtKokoro, ExtrasState.vtVoice, ExtrasState.vtKokoroUrl, ExtrasState.vtKokoroCmd, ExtrasState.vtLang, ExtrasState.chatProvider, ExtrasState.chatModel, ExtrasState.chatUrl, ExtrasState.voiceModel].join("|")

    function setKey(): void {
        Quickshell.execDetached(["python3", Quickshell.shellPath("modules/keybinds.py"), "upsert", "voicetype", "Voice typing on/off", ExtrasState.vtKey.trim(), "qs -c caelestia ipc call voicetype toggle", "--apply"]);
    }

    IpcHandler {
        function toggle(): void {
            ExtrasState.vtOn = !ExtrasState.vtOn;
        }

        function on(): void {
            ExtrasState.vtOn = true;
        }

        function off(): void {
            ExtrasState.vtOn = false;
        }

        target: "voicetype"
    }

    Connections {
        target: ExtrasState

        function onVtOnChanged(): void {
            Quickshell.execDetached(["notify-send", "-a", "Caelestia", "-t", "1500", "Voice typing", ExtrasState.vtOn ? "Listening" : "Off"]);
        }

        function onVtKeyChanged(): void {
            keyT.restart();
        }
    }

    Timer {
        id: keyT

        interval: 1500
        onTriggered: root.setKey()
    }

    onSigChanged: if (proc.running) {
        proc.running = false;
        again.restart();
    }

    Timer {
        id: again

        interval: 700
        onTriggered: proc.running = ExtrasState.vtOn
    }

    Process {
        id: proc

        running: ExtrasState.vtOn
        environment: ({
                KEY: ExtrasState.voiceKey || ExtrasState.chatKey,
                MODEL: ExtrasState.voiceModel,
                URL: ExtrasState.chatUrl,
                PROVIDER: root.gem ? "gemini" : "llama",
                WAKE: ExtrasState.vtWake,
                SILENCE: String(ExtrasState.vtSilence),
                SENS: String(ExtrasState.vtSens),
                CMDS: ExtrasState.vtCmds ? "1" : "0",
                PUNCT: ExtrasState.vtPunct ? "1" : "0",
                SPACE: ExtrasState.vtSpace ? "1" : "0",
                KOKORO: ExtrasState.vtKokoro ? "1" : "0",
                KVOICE: ExtrasState.vtVoice,
                KURL: ExtrasState.vtKokoroUrl,
                KCMD: ExtrasState.vtKokoroCmd,
                LANG_HINT: ExtrasState.vtLang,
                LISTEN: root.listen
            })
        command: ["python3", "-u", root.py]
        stdout: SplitParser {
            onRead: line => {
                if (line === "STOP") {
                    ExtrasState.vtOn = false;
                } else if (line.startsWith("ERR ")) {
                    Quickshell.execDetached(["notify-send", "-a", "Caelestia", "Voice typing", line.slice(4)]);
                } else if (line.startsWith("HEARD ") && ExtrasState.vtNotify) {
                    Quickshell.execDetached(["notify-send", "-a", "Caelestia", "-t", "2500", "Voice typing", line.slice(6)]);
                }
            }
        }
    }
}
