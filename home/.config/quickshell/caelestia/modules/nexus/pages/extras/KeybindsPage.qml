pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.modules.nexus.common
import qs.services

// Your own palettes: a template (a file or text written here), where the result goes, a script to run afterwards,
// all filled in with Caelestia's current Material 3 colours whenever they change.
PageBase {
    id: root

    title: "Keybinds"

    readonly property string py: Quickshell.env("HOME") + "/.config/quickshell/caelestia/modules/keybinds.py"
    property var items: []
    property var settings: ({dup: "block", checkConfig: true})
    property int sel: -1
    property string status: ""
    property bool armed: false

    readonly property var kinds: [
        {k: "dispatch", label: "hyprctl dispatch", hint: "workspace 3"},
        {k: "hyprctl", label: "hyprctl command", hint: "keyword general:gaps_in 0"},
        {k: "command", label: "Shell command", hint: "kitty -e btop"},
        {k: "lua", label: "Lua dispatcher", hint: "hl.dsp.window.close()"}
    ]

    function reload(): void {
        listP.running = false;
        listP.running = true;
    }

    function commit(): void {
        if (sel < 0 || sel >= items.length)
            return;
        const it = items[sel];
        it.name = nameF.text;
        it.keys = keysF.text;
        it.description = descF.text;
        it.arg = cmdBox.text;
    }

    function pick(i: int): void {
        commit();
        sel = i;
        armed = false;
        const it = i >= 0 && i < items.length ? items[i] : null;
        nameF.text = it ? it.name : "";
        keysF.text = it ? it.keys : "";
        descF.text = it ? (it.description || "") : "";
        cmdBox.text = it ? it.arg : "";
    }

    function add(): void {
        commit();
        const a = items.slice();
        a.push({id: "k" + Date.now().toString(36), name: "New keybind", enabled: true, keys: "", kind: "command", arg: "", release: false, repeating: false, description: ""});
        items = a;
        pick(a.length - 1);
    }

    function save(apply: bool): void {
        commit();
        const json = JSON.stringify({settings: settings, items: items});
        saver.command = ["sh", "-c", 'printf "%s" "$1" | python3 "$2" save ' + (apply ? "--apply" : ""), "sh", json, py];
        saver.running = true;
    }

    function remove(): void {
        if (!armed) {
            armed = true;
            return;
        }
        const a = items.slice();
        a.splice(sel, 1);
        items = a;
        sel = -1;
        pick(a.length ? 0 : -1);
        save(false);
    }

    function dup(): void {
        commit();
        const it = JSON.parse(JSON.stringify(items[sel]));
        it.id = "k" + Date.now().toString(36);
        it.name += " copy";
        it.keys = "";
        const a = items.slice();
        a.push(it);
        items = a;
        pick(a.length - 1);
    }

    function flag(name: string): void {
        commit();
        items[sel][name] = !items[sel][name];
        items = items.slice();
    }

    function setKind(k: string): void {
        commit();
        items[sel].kind = k;
        items = items.slice();
    }

    function setSetting(k: string, v): void {
        const s = JSON.parse(JSON.stringify(settings));
        s[k] = v;
        settings = s;
        save(false);
    }

    function kindHint(): string {
        for (const k of kinds)
            if (sel >= 0 && k.k === items[sel].kind)
                return k.hint;
        return "";
    }

    Component.onCompleted: reload()
    onVisibleChanged: if (visible)
        reload()

    // the background helpers live in a plain item, because the page only takes items as children
    Item {
        visible: false
        width: 0
        height: 0

        Process {
            id: listP

            command: ["python3", root.py, "list"]
            stdout: StdioCollector {
                onStreamFinished: {
                    try {
                        const d = JSON.parse(text);
                        root.items = d.items;
                        root.settings = d.settings;
                    } catch (e) {
                        root.items = [];
                    }
                    const k = root.sel;
                    root.sel = -1;
                    root.pick(root.items.length ? Math.max(0, Math.min(k, root.items.length - 1)) : -1);
                }
            }
        }

        Process {
            id: saver

            stdout: StdioCollector {
                onStreamFinished: {
                    try {
                        const d = JSON.parse(text);
                        const k = root.sel;
                        root.items = d.items;
                        root.sel = -1;
                        root.pick(Math.min(k, root.items.length - 1));
                        const m = d.messages.concat(d.reload ? ["Hyprland: " + d.reload] : []);
                        root.status = m.length ? m.join("   ") : "Saved";
                    } catch (e) {
                        root.status = "Could not save";
                    }
                    clear.restart();
                }
            }
        }

        Process {
            id: tester

            stdout: StdioCollector {
                onStreamFinished: {
                    root.status = text.trim() ? text.trim().split("\n").slice(0, 3).join("  ") : "Done";
                    clear.restart();
                }
            }
        }

        Timer {
            id: clear

            interval: 9000
            onTriggered: root.status = ""
        }
    }

    component Chip: Rectangle {
        id: chip

        property string icon
        property string label
        property bool danger
        property bool filled
        signal clicked

        implicitWidth: row.implicitWidth + 28
        implicitHeight: 38
        radius: ma.pressed ? 8 : height / 2
        scale: ma.pressed ? 0.95 : 1
        color: danger ? Colours.palette.m3errorContainer : filled ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

        Behavior on radius {
            NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 2 }
        }
        Behavior on scale {
            NumberAnimation { duration: 160; easing.type: Easing.OutBack; easing.overshoot: 2 }
        }

        Row {
            id: row

            anchors.centerIn: parent
            spacing: 6

            MaterialIcon {
                anchors.verticalCenter: parent.verticalCenter
                text: chip.icon
                color: chip.danger ? Colours.palette.m3onErrorContainer : chip.filled ? Colours.palette.m3onPrimary : Colours.palette.m3onSecondaryContainer
                fontStyle: Tokens.font.icon.size(20).build()
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: chip.label
                color: chip.danger ? Colours.palette.m3onErrorContainer : chip.filled ? Colours.palette.m3onPrimary : Colours.palette.m3onSecondaryContainer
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

    component Box: Rectangle {
        id: box

        property alias text: edit.text
        property string hint
        property int minH: 140

        Layout.fillWidth: true
        Layout.preferredHeight: minH
        radius: 18
        color: Colours.palette.m3surfaceContainer

        Flickable {
            id: fl

            anchors.fill: parent
            anchors.margins: 12
            clip: true
            contentWidth: width
            contentHeight: Math.max(height, edit.implicitHeight)

            TextEdit {
                id: edit

                width: fl.width
                height: Math.max(fl.height, implicitHeight)
                wrapMode: TextEdit.NoWrap
                color: Colours.palette.m3onSurface
                selectionColor: Colours.palette.m3primary
                selectedTextColor: Colours.palette.m3onPrimary
                font.pixelSize: 13
                font.family: "monospace"
                selectByMouse: true

                Text {
                    visible: !edit.text && !edit.activeFocus
                    text: box.hint
                    color: Colours.palette.m3outline
                    font: edit.font
                }
            }
        }
    }

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: Math.min(root.cappedWidth, 1000)
        spacing: 14

        Text {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            color: Colours.palette.m3onSurfaceVariant
            font.pixelSize: 14
            text: "Your own keybinds, kept in their own file (~/.config/hypr/modules/caelestia-keybinds.lua). Your keybinds.lua is not touched. Save writes the file, Save and apply also reloads Hyprland so they work straight away."
        }

        RowLayout {
            spacing: 10

            Chip {
                icon: "add"
                label: "New keybind"
                filled: true
                onClicked: root.add()
            }
            Chip {
                icon: "sync"
                label: "Apply all (reload Hyprland)"
                onClicked: root.save(true)
            }
            Text {
                Layout.fillWidth: true
                elide: Text.ElideRight
                color: Colours.palette.m3primary
                text: root.status
                font.pixelSize: 13
            }
        }

        // duplicates
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: dupCol.implicitHeight + 28
            radius: 24
            color: Colours.palette.m3surfaceContainerLow

            ColumnLayout {
                id: dupCol

                anchors.fill: parent
                anchors.margins: 14
                spacing: 8

                Text {
                    text: "Prevent duplicate keybinds"
                    color: Colours.palette.m3onSurface
                    font.pixelSize: 16
                    font.weight: Font.Medium
                }
                Text {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    color: Colours.palette.m3onSurfaceVariant
                    font.pixelSize: 12
                    text: "The same modifiers and key count as one keybind, however they are written (Super, Win and Mod4 are the same, and so is the order). A keybind that fires on release is a different one."
                }
                RowLayout {
                    spacing: 8

                    Chip {
                        icon: "block"
                        label: "Block"
                        filled: root.settings.dup === "block"
                        onClicked: root.setSetting("dup", "block")
                    }
                    Chip {
                        icon: "warning"
                        label: "Warn only"
                        filled: root.settings.dup === "warn"
                        onClicked: root.setSetting("dup", "warn")
                    }
                    Chip {
                        icon: "swap_horiz"
                        label: "Replace the older"
                        filled: root.settings.dup === "replace"
                        onClicked: root.setSetting("dup", "replace")
                    }
                    Chip {
                        icon: root.settings.checkConfig ? "check_box" : "check_box_outline_blank"
                        label: "Also check my Hyprland config"
                        onClicked: root.setSetting("checkConfig", !root.settings.checkConfig)
                    }
                }
                Text {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    color: Colours.palette.m3outline
                    font.pixelSize: 12
                    text: root.settings.dup === "block" ? "Block: a duplicate is saved switched off, with its text kept, and you are told which one it clashed with." : root.settings.dup === "warn" ? "Warn only: duplicates are saved and both run, you are only told about them." : "Replace: the newer one wins, the older custom keybind is switched off. A clash with your Hyprland config is only warned about."
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 14

            Rectangle {
                Layout.preferredWidth: 250
                Layout.preferredHeight: 560
                radius: 24
                color: Colours.palette.m3surfaceContainerLow

                ListView {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 6
                    clip: true
                    model: root.items

                    delegate: Rectangle {
                        id: card

                        required property var modelData
                        required property int index

                        width: ListView.view.width
                        height: 54
                        radius: 16
                        color: root.sel === index ? Colours.palette.m3secondaryContainer : Colours.palette.m3surfaceContainer
                        opacity: modelData.enabled ? 1 : 0.55

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.margins: 14

                            Text {
                                width: parent.width
                                elide: Text.ElideRight
                                text: card.modelData.name
                                color: Colours.palette.m3onSurface
                                font.pixelSize: 14
                                font.weight: Font.Medium
                            }
                            Text {
                                width: parent.width
                                elide: Text.ElideRight
                                text: (card.modelData.enabled ? "" : "off  ") + (card.modelData.keys || "no keys")
                                color: Colours.palette.m3onSurfaceVariant
                                font.pixelSize: 11
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.pick(card.index)
                        }
                    }

                    Text {
                        visible: root.items.length === 0
                        anchors.centerIn: parent
                        width: parent.width - 20
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        color: Colours.palette.m3outline
                        text: "No custom keybinds yet."
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8
                visible: root.sel >= 0

                StyledTextField {
                    id: nameF

                    Layout.fillWidth: true
                    placeholderText: "Name"
                }
                StyledTextField {
                    id: keysF

                    Layout.fillWidth: true
                    placeholderText: "Keys, for example SUPER + SHIFT + Q"
                }
                Text {
                    text: "What it does"
                    color: Colours.palette.m3onSurfaceVariant
                    font.pixelSize: 12
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: 8

                    Repeater {
                        model: root.kinds

                        delegate: Chip {
                            required property var modelData

                            label: modelData.label
                            filled: root.sel >= 0 && root.items[root.sel].kind === modelData.k
                            onClicked: root.setKind(modelData.k)
                        }
                    }
                }
                Box {
                    id: cmdBox

                    minH: 110
                    hint: root.kindHint()
                }
                StyledTextField {
                    id: descF

                    Layout.fillWidth: true
                    placeholderText: "Description (optional)"
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: 8

                    Chip {
                        icon: root.sel >= 0 && root.items[root.sel].release ? "check_box" : "check_box_outline_blank"
                        label: "Run when the keys are released"
                        onClicked: root.flag("release")
                    }
                    Chip {
                        icon: root.sel >= 0 && root.items[root.sel].repeating ? "check_box" : "check_box_outline_blank"
                        label: "Repeat while held"
                        onClicked: root.flag("repeating")
                    }
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: 8

                    Chip {
                        icon: "save"
                        label: "Save"
                        onClicked: root.save(false)
                    }
                    Chip {
                        icon: "play_arrow"
                        label: "Save and apply"
                        filled: true
                        onClicked: root.save(true)
                    }
                    Chip {
                        icon: "bolt"
                        label: "Test now"
                        onClicked: {
                            root.commit();
                            const it = root.items[root.sel];
                            if (it.kind === "lua") {
                                root.status = "A Lua dispatcher can't be tested from here, apply it and press the keys";
                                clear.restart();
                            } else {
                                tester.command = ["python3", root.py, "test", it.kind, it.arg];
                                tester.running = true;
                            }
                        }
                    }
                    Chip {
                        icon: root.sel >= 0 && root.items[root.sel].enabled ? "toggle_on" : "toggle_off"
                        label: root.sel >= 0 && root.items[root.sel].enabled ? "On" : "Off"
                        onClicked: root.flag("enabled")
                    }
                    Chip {
                        icon: "content_copy"
                        label: "Duplicate"
                        onClicked: root.dup()
                    }
                    Chip {
                        icon: "delete"
                        label: root.armed ? "Are you sure?" : "Delete"
                        danger: true
                        onClicked: root.remove()
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: sheet.implicitHeight + 32
            radius: 24
            color: Colours.palette.m3surfaceContainerLow

            ColumnLayout {
                id: sheet

                anchors.fill: parent
                anchors.margins: 16
                spacing: 10

                Text {
                    text: "Cheatsheet"
                    color: Colours.palette.m3onSurface
                    font.pixelSize: 18
                    font.weight: Font.Medium
                }
                Text {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    color: Colours.palette.m3onSurfaceVariant
                    font.pixelSize: 13
                    font.family: "monospace"
                    textFormat: Text.PlainText
                    text: "Keys         SUPER + SHIFT + Q     modifiers: SUPER (Win, Mod4), CTRL, ALT, SHIFT. The last word is the key:\n             a letter, F5, Return, space, left, Print, PERIOD, mouse:272, mouse_down, XF86AudioMute ...\n\nhyprctl dispatch      workspace 3 | killactive | togglefloating | fullscreen 1 | movefocus l | movetoworkspace 5\n                      exec kitty | cyclenext | togglesplit | pin | centerwindow\nhyprctl command       reload | keyword general:gaps_in 0 | keyword decoration:blur:enabled false | setcursor Bibata 24\nShell command         anything you would type in a terminal:  kitty -e btop   or   notify-send hi && playerctl play-pause\nLua dispatcher        what your own keybinds.lua uses:  hl.dsp.window.close()   hl.dsp.focus({ workspace = 3 })\n                      hl.dsp.window.float({ action = \"toggle\" })   hl.dsp.exec_cmd(\"kitty\")\n\nA keybind that has a mistake in it is skipped (the reason is printed in Hyprland's log) and the others still load.\nTest now runs the action once without the keys. Lua dispatchers can't be tested that way."
                }
            }
        }
    }
}
