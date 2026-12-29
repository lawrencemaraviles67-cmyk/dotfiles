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

    title: "Palette"

    readonly property string py: Quickshell.env("HOME") + "/.config/quickshell/caelestia/modules/palettes.py"
    property var items: []
    property var settings: ({terminals: true})
    property int sel: -1
    property var colours: ({})
    property string filter: ""
    property string status: ""
    property bool armed: false

    readonly property var names: Object.keys(colours).filter(n => !filter || n.toLowerCase().indexOf(filter.toLowerCase()) >= 0).sort()

    function reload(): void {
        listP.running = false;
        listP.running = true;
        colP.running = false;
        colP.running = true;
    }

    function commit(): void {
        if (sel < 0 || sel >= items.length)
            return;
        const it = items[sel];
        it.name = nameF.text;
        it.input = inF.text;
        it.output = outF.text;
        it.template = tplBox.text;
        it.script = scBox.text;
    }

    function pick(i: int): void {
        commit();
        sel = i;
        armed = false;
        const it = i >= 0 && i < items.length ? items[i] : null;
        nameF.text = it ? it.name : "";
        inF.text = it ? it.input : "";
        outF.text = it ? it.output : "";
        tplBox.text = it ? it.template : "";
        scBox.text = it ? it.script : "";
    }

    function add(): void {
        commit();
        const a = items.slice();
        a.push({id: "p" + Date.now().toString(36), name: "New palette", enabled: true, input: "", output: "", template: "# colours go here, for example\nprimary = \"#{{ primary.hex }}\"\n", script: ""});
        items = a;
        pick(a.length - 1);
    }

    function save(then: string): void {
        commit();
        const json = JSON.stringify({items: items, settings: settings});
        saver.command = ["sh", "-c", 'printf "%s" "$1" | python3 "$2" save && ' + (then || "true"), "sh", json, py];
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
        pick(a.length ? Math.min(0, a.length - 1) : -1);
        save("");
    }

    function dup(): void {
        commit();
        const it = JSON.parse(JSON.stringify(items[sel]));
        it.id = "p" + Date.now().toString(36);
        it.name += " copy";
        const a = items.slice();
        a.push(it);
        items = a;
        pick(a.length - 1);
    }

    function flip(): void {
        commit();
        items[sel].enabled = !items[sel].enabled;
        items = items.slice();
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
                        root.settings = d.settings || {terminals: true};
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
            id: colP

            command: ["python3", root.py, "colours"]
            stdout: StdioCollector {
                onStreamFinished: {
                    try {
                        root.colours = JSON.parse(text);
                    } catch (e) {}
                }
            }
        }

        Process {
            id: saver

            onExited: code => {
                root.status = code === 0 ? "Saved" : "Could not save";
                clear.restart();
            }
        }

        Process {
            id: runner

            stderr: StdioCollector {
                onStreamFinished: root.status = text.trim() ? text.trim().split("\n").slice(0, 3).join("  ") : "Done"
            }
            onExited: reloadLater.restart()
        }

        Timer {
            id: reloadLater

            interval: 300
            onTriggered: root.reload()
        }

        Timer {
            id: clear

            interval: 3000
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
            text: "Each palette is a template with colour words in it. Whenever Caelestia's colours change, every switched-on palette is filled in with the new colours, written to its output path, and its script is run. Matugen templates work as they are."
        }

        RowLayout {
            spacing: 10

            Chip {
                icon: "add"
                label: "New palette"
                filled: true
                onClicked: root.add()
            }
            Chip {
                icon: "download"
                label: "Import matugen templates"
                onClicked: {
                    runner.command = ["sh", "-c", 'python3 "$1" import-matugen >&2 2>&1', "sh", root.py];
                    runner.running = true;
                }
            }
            Chip {
                icon: root.settings.terminals ? "terminal" : "block"
                label: root.settings.terminals ? "Recolour open terminals: on" : "Recolour open terminals: off"
                onClicked: {
                    const s = JSON.parse(JSON.stringify(root.settings));
                    s.terminals = !s.terminals;
                    root.settings = s;
                    root.save("");
                }
            }
            Chip {
                icon: "play_arrow"
                label: "Apply all now"
                onClicked: root.save('python3 "$2" render all --force >&2 2>&1; python3 "$2" terminals >&2 2>&1')
            }
            Text {
                Layout.fillWidth: true
                elide: Text.ElideRight
                color: Colours.palette.m3primary
                text: root.status
                font.pixelSize: 13
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 14

            // the palettes
            Rectangle {
                Layout.preferredWidth: 250
                Layout.preferredHeight: 520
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
                                elide: Text.ElideMiddle
                                text: (card.modelData.enabled ? "" : "off  ") + (card.modelData.output || "no output path")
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
                        text: "No palettes yet. Make one, or import your matugen templates."
                    }
                }
            }

            // the editor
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
                    id: inF

                    Layout.fillWidth: true
                    placeholderText: "Template file (optional, used instead of the text below)"
                }
                StyledTextField {
                    id: outF

                    Layout.fillWidth: true
                    placeholderText: "Output path, for example ~/.config/kitty/colors.conf"
                }
                Text {
                    text: "Template (colours)"
                    color: Colours.palette.m3onSurfaceVariant
                    font.pixelSize: 12
                }
                Box {
                    id: tplBox

                    minH: 170
                    hint: "primary = \"#{{ primary.hex }}\""
                }
                Text {
                    text: "Script (runs after the file is written, colours are also available as C_primary and so on)"
                    color: Colours.palette.m3onSurfaceVariant
                    font.pixelSize: 12
                }
                Box {
                    id: scBox

                    minH: 90
                    hint: "pkill -USR1 kitty"
                }
                RowLayout {
                    spacing: 8

                    Chip {
                        icon: "save"
                        label: "Save"
                        filled: true
                        onClicked: root.save("")
                    }
                    Chip {
                        icon: "play_arrow"
                        label: "Save and apply"
                        onClicked: root.save('python3 "$2" render ' + (root.sel >= 0 ? root.items[root.sel].id : "all") + ' --force >&2 2>&1')
                    }
                    Chip {
                        icon: root.sel >= 0 && root.items[root.sel].enabled ? "toggle_on" : "toggle_off"
                        label: root.sel >= 0 && root.items[root.sel].enabled ? "On" : "Off"
                        onClicked: root.flip()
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

        // the cheatsheet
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
                    text: "{{ primary.hex }}        f9b6ac, with no #  (write #{{ primary.hex }} for #f9b6ac)\n{{ primary.rgb }}        rgb(249, 182, 172)\n{{ primary.rgba }}       rgba(249, 182, 172, 1)\n{{ primary.hsl }}        hsl(8, 87%, 83%)\n{{ primary.red }}        249   (also green, blue, hue, saturation, lightness)\n{{ mode }}  {{ name }}  {{ variant }}  {{ wallpaper }}\n\nMatugen words work too:  {{colors.on_surface.default.hex}}  gives  #e6e1e5\nUnknown words and filters (| lighten) are left as they are, and the log says so.\nThe script box takes the same words and also sees C_primary, C_onSurface and so on."
                }
                StyledTextField {
                    Layout.fillWidth: true
                    placeholderText: "Find a colour (click one to copy its word)"
                    onTextChanged: root.filter = text
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: 6

                    Repeater {
                        model: root.names

                        delegate: Rectangle {
                            id: sw

                            required property string modelData
                            readonly property string hex: root.colours[modelData] ?? "000000"

                            width: lab.implicitWidth + 44
                            height: 30
                            radius: 15
                            color: Colours.palette.m3surfaceContainer

                            Rectangle {
                                x: 5
                                anchors.verticalCenter: parent.verticalCenter
                                width: 20
                                height: 20
                                radius: 10
                                color: "#" + sw.hex
                                border.width: 1
                                border.color: Colours.palette.m3outlineVariant
                            }
                            Text {
                                id: lab

                                x: 32
                                anchors.verticalCenter: parent.verticalCenter
                                text: sw.modelData
                                color: Colours.palette.m3onSurface
                                font.pixelSize: 12
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    Quickshell.execDetached(["wl-copy", "{{ " + sw.modelData + ".hex }}"]);
                                    root.status = "Copied {{ " + sw.modelData + ".hex }}";
                                    clear.restart();
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
