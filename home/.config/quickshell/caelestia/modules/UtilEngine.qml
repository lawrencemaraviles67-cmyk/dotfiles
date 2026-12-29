pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.services

// Does the work for the Tools card in the utilities panel: the colour picker, "What's this?" and kill mode.
Scope {
    id: root

    property string answer: ""
    property bool asking: false
    property bool failed: false
    readonly property string py: Quickshell.shellPath("modules/whatsthis.py")

    Connections {
        target: ExtrasState

        function onUtilPick(fmt: string): void {
            picker.command = ["sh", "-c", 'c=$(hyprpicker -a -f "$1") && [ -n "$c" ] && { echo "$c"; notify-send -a Caelestia "Colour picked" "$c (copied)"; }', "sh", fmt];
            picker.running = true;
        }

        function onUtilAsk(mode: string): void {
            const gem = ExtrasState.chatProvider !== "llama";
            const model = ExtrasState.chatModel || (gem ? "gemini-3.5-flash-lite" : "llama-3.3-70b-versatile");
            const url = gem ? "https://generativelanguage.googleapis.com/v1beta/models/" + model + ":generateContent" : (ExtrasState.chatUrl || "https://api.groq.com/openai/v1/chat/completions");
            asker.environment = ({KEY: ExtrasState.chatKey, MODEL: model, URL: url, PROVIDER: gem ? "gemini" : "llama", ASK: ExtrasState.utilWhatPrompt});
            asker.command = ["python3", root.py, mode];
            root.asking = true;
            root.answer = "";
            root.failed = false;
            asker.running = true;
        }

        function onUtilKillGo(): void {
            Quickshell.execDetached(["sh", "-c", 'notify-send -a Caelestia "Kill mode" "Click the window to kill. Esc cancels." ; hyprctl kill']);
        }
    }

    Process {
        id: picker

        stdout: StdioCollector {
            onStreamFinished: {
                const c = text.trim();
                if (!c)
                    return;
                ExtrasState.lastPicked = c;
                ExtrasState.lastPickedHex = /^#[0-9a-f]{6,8}$/i.test(c) ? c : "transparent";
            }
        }
    }

    Process {
        id: asker

        stdout: StdioCollector {
            onStreamFinished: {
                root.asking = false;
                try {
                    const j = JSON.parse(text.trim().split("\n").pop());
                    if (j.cancelled)
                        return;
                    root.failed = !!j.error;
                    root.answer = j.error || j.text;
                } catch (e) {
                    root.failed = true;
                    root.answer = "No answer came back.";
                }
            }
        }
    }

    Variants {
        model: (root.asking || root.answer) ? [Quickshell.screens[0]] : []

        PanelWindow {
            id: win

            required property var modelData

            screen: modelData
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "caelestia-whatsthis"
            implicitWidth: 560
            implicitHeight: Math.min(modelData.height * 0.7, card.implicitHeight + 40)
            anchors.top: true
            margins.top: 80

            Rectangle {
                id: card

                anchors.fill: parent
                anchors.margins: 12
                implicitHeight: body.implicitHeight + 32
                radius: 22
                color: Colours.palette.m3surfaceContainer
                border.width: 1
                border.color: Colours.palette.m3outlineVariant

                Column {
                    id: body

                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 10

                    Row {
                        spacing: 8

                        Text {
                            text: root.asking ? "Looking at it..." : root.failed ? "That did not work" : "What's this?"
                            color: root.failed ? Colours.palette.m3error : Colours.palette.m3primary
                            font.pixelSize: 15
                            font.weight: Font.Medium
                        }
                    }

                    Flickable {
                        width: parent.width
                        height: Math.min(contentHeight, win.height - 150)
                        contentHeight: txt.implicitHeight
                        clip: true

                        Text {
                            id: txt

                            width: parent.width
                            wrapMode: Text.WordWrap
                            text: root.asking ? "Sending the screenshot to the AI." : root.answer
                            color: Colours.palette.m3onSurface
                            font.pixelSize: 14
                            textFormat: Text.PlainText
                        }
                    }

                    Row {
                        spacing: 8
                        visible: !root.asking

                        Rectangle {
                            width: cl.implicitWidth + 28
                            height: 34
                            radius: 17
                            color: Colours.palette.m3secondaryContainer

                            Text {
                                id: cl

                                anchors.centerIn: parent
                                text: "Copy"
                                color: Colours.palette.m3onSecondaryContainer
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Quickshell.execDetached(["wl-copy", root.answer])
                            }
                        }
                        Rectangle {
                            width: cs.implicitWidth + 28
                            height: 34
                            radius: 17
                            color: Colours.palette.m3primary

                            Text {
                                id: cs

                                anchors.centerIn: parent
                                text: "Close"
                                color: Colours.palette.m3onPrimary
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.answer = ""
                            }
                        }
                    }
                }
            }
        }
    }
}
