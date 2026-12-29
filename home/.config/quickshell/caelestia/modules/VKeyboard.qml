pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Caelestia.Config
import qs.components
import qs.services

// An on-screen keyboard. It types into whatever window has focus (through wtype) and never takes focus itself.
// Toggle it with:  qs ipc call vkeyboard toggle   (also: show, hide)
Scope {
    id: root

    readonly property bool shown: ExtrasState.vkShown && ExtrasState.vkOn
    property bool shift: false
    property bool ctrl: false
    property bool alt: false
    property bool sup: false
    property bool caps: false
    property bool nums: false

    readonly property var shiftMap: ({"1": "!", "2": "@", "3": "#", "4": "$", "5": "%", "6": "^", "7": "&", "8": "*", "9": "(", "0": ")", "-": "_", "=": "+", "[": "{", "]": "}", "\\": "|", ";": ":", "'": "\"", ",": "<", ".": ">", "/": "?", "`": "~"})
    // each key: [label, what to type or the key name, width, kind]  kind: c = character, k = special key, m = modifier
    readonly property var rows: [[["Esc", "Escape", 1.3, "k"], ["1", "1", 1, "c"], ["2", "2", 1, "c"], ["3", "3", 1, "c"], ["4", "4", 1, "c"], ["5", "5", 1, "c"], ["6", "6", 1, "c"], ["7", "7", 1, "c"], ["8", "8", 1, "c"], ["9", "9", 1, "c"], ["0", "0", 1, "c"], ["-", "-", 1, "c"], ["=", "=", 1, "c"], ["⌫", "BackSpace", 1.8, "k"]], [["Tab", "Tab", 1.5, "k"], ["q", "q", 1, "c"], ["w", "w", 1, "c"], ["e", "e", 1, "c"], ["r", "r", 1, "c"], ["t", "t", 1, "c"], ["y", "y", 1, "c"], ["u", "u", 1, "c"], ["i", "i", 1, "c"], ["o", "o", 1, "c"], ["p", "p", 1, "c"], ["[", "[", 1, "c"], ["]", "]", 1, "c"], ["\\", "\\", 1.4, "c"]], [["Caps", "caps", 1.8, "m"], ["a", "a", 1, "c"], ["s", "s", 1, "c"], ["d", "d", 1, "c"], ["f", "f", 1, "c"], ["g", "g", 1, "c"], ["h", "h", 1, "c"], ["j", "j", 1, "c"], ["k", "k", 1, "c"], ["l", "l", 1, "c"], [";", ";", 1, "c"], ["'", "'", 1, "c"], ["Enter", "Return", 2.2, "k"]], [["Shift", "shift", 2.3, "m"], ["z", "z", 1, "c"], ["x", "x", 1, "c"], ["c", "c", 1, "c"], ["v", "v", 1, "c"], ["b", "b", 1, "c"], ["n", "n", 1, "c"], ["m", "m", 1, "c"], [",", ",", 1, "c"], [".", ".", 1, "c"], ["/", "/", 1, "c"], ["↑", "Up", 1, "k"], ["Shift", "shift", 1.3, "m"]], [["Ctrl", "ctrl", 1.5, "m"], ["Super", "sup", 1.4, "m"], ["Alt", "alt", 1.4, "m"], ["Space", "space", 6, "k"], ["`", "`", 1, "c"], ["←", "Left", 1, "k"], ["↓", "Down", 1, "k"], ["→", "Right", 1, "k"]]]

    function press(key: var): void {
        const kind = key[3];
        if (kind === "m") {
            const n = key[1];
            if (n === "shift")
                shift = !shift;
            else if (n === "ctrl")
                ctrl = !ctrl;
            else if (n === "alt")
                alt = !alt;
            else if (n === "sup")
                sup = !sup;
            else if (n === "caps")
                caps = !caps;
            return;
        }
        const args = ["wtype"];
        const mods = [];
        if (ctrl)
            mods.push("ctrl");
        if (alt)
            mods.push("alt");
        if (sup)
            mods.push("logo");
        const upper = shift !== caps && /^[a-z]$/.test(key[1]);
        const sym = shift && root.shiftMap[key[1]] !== undefined;
        if (mods.length) {
            if (shift)
                mods.push("shift");
            for (const m of mods)
                args.push("-M", m);
            args.push("-k", kind === "k" ? key[1] : key[1]);
            for (const m of mods)
                args.push("-m", m);
        } else if (kind === "k") {
            if (shift && key[1] !== "space")
                args.push("-M", "shift", "-k", key[1], "-m", "shift");
            else
                args.push("-k", key[1]);
        } else {
            args.push("--", upper ? key[1].toUpperCase() : sym ? root.shiftMap[key[1]] : key[1]);
        }
        Quickshell.execDetached(args);
        // modifiers are one-shot, like on a phone
        shift = false;
        ctrl = false;
        alt = false;
        sup = false;
    }

    IpcHandler {
        function toggle(): void {
            ExtrasState.vkShown = !ExtrasState.vkShown;
        }
        function show(): void {
            ExtrasState.vkShown = true;
        }
        function hide(): void {
            ExtrasState.vkShown = false;
        }

        target: "vkeyboard"
    }

    Variants {
        model: root.shown ? Quickshell.screens.filter(s => s.name === (Hyprland.focusedMonitor?.name ?? s.name)) : []

        PanelWindow {
            id: win

            required property var modelData
            readonly property bool locked: ExtrasState.vkMode === "locked"
            readonly property string pos: ExtrasState.vkPos
            readonly property real unit: Math.max(24, Math.min(52 * ExtrasState.vkScale, win.width * ExtrasState.vkWidth / 16))

            screen: modelData
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "caelestia-vkeyboard"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region {
                item: board
            }

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            Rectangle {
                id: board

                property real dx: ExtrasState.vkDx
                property real dy: ExtrasState.vkDy
                property real appear: 0

                width: grid.implicitWidth + 28
                height: grid.implicitHeight + 28 + (win.locked ? 0 : 26)
                radius: ExtrasState.vkRadius
                color: Qt.alpha(Colours.palette.m3surfaceContainer, ExtrasState.vkOpacity)
                border.width: 1
                border.color: Qt.alpha(Colours.palette.m3outlineVariant, 0.7)
                opacity: appear
                scale: 0.94 + 0.06 * appear
                x: (win.pos.indexOf("left") >= 0 ? 24 : win.pos.indexOf("right") >= 0 ? win.width - width - 24 : (win.width - width) / 2) + (win.locked ? 0 : dx)
                y: (win.pos.indexOf("top") === 0 ? 24 : win.pos.indexOf("center") === 0 ? (win.height - height) / 2 : win.height - height - 24) + (win.locked ? 0 : dy)

                Component.onCompleted: appear = 1

                Behavior on appear {
                    NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.3 }
                }

                // drag handle (floating only)
                Rectangle {
                    visible: !win.locked
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 7
                    width: 64
                    height: 6
                    radius: 3
                    color: Qt.alpha(Colours.palette.m3onSurfaceVariant, 0.5)

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -10
                        cursorShape: Qt.SizeAllCursor
                        property real sx: 0
                        property real sy: 0
                        onPressed: m => {
                            sx = m.x;
                            sy = m.y;
                        }
                        onPositionChanged: m => {
                            if (!pressed)
                                return;
                            board.dx += m.x - sx;
                            board.dy += m.y - sy;
                        }
                        onReleased: {
                            ExtrasState.vkDx = board.dx;
                            ExtrasState.vkDy = board.dy;
                        }
                    }
                }

                Column {
                    id: grid

                    x: 14
                    y: win.locked ? 14 : 26
                    spacing: 5

                    Repeater {
                        model: root.rows

                        Row {
                            id: kr

                            required property var modelData

                            spacing: 5

                            Repeater {
                                model: kr.modelData

                                Rectangle {
                                    id: kb

                                    required property var modelData
                                    readonly property bool mod: modelData[3] === "m"
                                    readonly property bool on: modelData[1] === "shift" ? root.shift : modelData[1] === "ctrl" ? root.ctrl : modelData[1] === "alt" ? root.alt : modelData[1] === "sup" ? root.sup : modelData[1] === "caps" ? root.caps : false
                                    readonly property string label: modelData[3] === "c" && /^[a-z]$/.test(modelData[0]) ? (root.shift !== root.caps ? modelData[0].toUpperCase() : modelData[0]) : modelData[3] === "c" && root.shift && root.shiftMap[modelData[0]] ? root.shiftMap[modelData[0]] : modelData[0]

                                    width: modelData[2] * win.unit + (modelData[2] - 1) * 5
                                    height: win.unit
                                    radius: ma.pressed ? 8 : on ? 12 : win.unit * ExtrasState.vkKeyRound
                                    color: on ? Colours.palette.m3primary : ma.pressed ? Colours.palette.m3primaryContainer : mod || modelData[3] === "k" ? Colours.palette.m3secondaryContainer : Colours.palette.m3surfaceContainerHighest
                                    scale: ma.pressed ? 0.93 : 1

                                    Behavior on radius {
                                        NumberAnimation { duration: 140; easing.type: Easing.OutBack }
                                    }
                                    Behavior on scale {
                                        NumberAnimation { duration: 110 }
                                    }

                                    Text {
                                        anchors.centerIn: parent
                                        text: kb.label
                                        color: kb.on ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                                        font.family: "Rubik"
                                        font.pixelSize: Math.max(11, win.unit * 0.34)
                                        font.weight: Font.Medium
                                    }

                                    MouseArea {
                                        id: ma

                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.press(kb.modelData)
                                        // held keys repeat
                                        onPressAndHold: if (!kb.mod)
                                            rep.start()
                                        onReleased: rep.stop()
                                        onCanceled: rep.stop()
                                    }

                                    Timer {
                                        id: rep

                                        interval: 55
                                        repeat: true
                                        onTriggered: root.press(kb.modelData)
                                    }
                                }
                            }
                        }
                    }
                }

                // close
                Rectangle {
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 6
                    width: 22
                    height: 22
                    radius: 11
                    color: Colours.palette.m3errorContainer
                    visible: ExtrasState.vkClose

                    Text {
                        anchors.centerIn: parent
                        text: "×"
                        color: Colours.palette.m3onErrorContainer
                        font.pixelSize: 16
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: ExtrasState.vkShown = false
                    }
                }
            }
        }
    }
}
