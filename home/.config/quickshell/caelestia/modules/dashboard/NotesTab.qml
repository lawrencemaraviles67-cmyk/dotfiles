pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services

// Dashboard Notes tab. Every note is a Markdown file in ~/.config/quickshell/caelestia/caelestia-notes/
Item {
    id: root

    property bool isCurrent: false

    // the dashboard only takes keyboard input while this is set
    Binding {
        target: ExtrasState
        property: "chatOpen"
        value: true
        when: root.isCurrent
    }

    Component.onDestruction: if (root.isCurrent)
        ExtrasState.chatOpen = false
    readonly property string dir: Quickshell.env("HOME") + "/.config/quickshell/caelestia/caelestia-notes"
    property string current: ""
    property bool armed: false
    property string status: ""
    property string wantSelect: ""
    property bool draftHold: false
    property bool ready: false

    // what you are typing survives the dashboard closing
    function stashDraft(): void {
        if (!ready)
            return;
        ExtrasState.noteDraft = titleField.text || body.text ? JSON.stringify({f: current, t: titleField.text, b: body.text}) : "";
    }

    Timer {
        id: draftT

        interval: 300
        onTriggered: root.stashDraft()
    }

    implicitWidth: 840
    implicitHeight: 470

    ListModel {
        id: notes
    }

    function load(): void {
        list.environment = ({D: dir});
        list.running = true;
    }

    function slug(t: string): string {
        return t.toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-+|-+$/g, "").slice(0, 30) || "note";
    }

    function stamp(): string {
        const d = new Date();
        const p = n => (n < 10 ? "0" : "") + n;
        return d.getFullYear() + p(d.getMonth() + 1) + p(d.getDate()) + "-" + p(d.getHours()) + p(d.getMinutes()) + p(d.getSeconds());
    }

    function open(i: int): void {
        armed = false;
        draftHold = false;
        if (i < 0 || i >= notes.count) {
            current = "";
            titleField.text = "";
            body.text = "";
            return;
        }
        const n = notes.get(i);
        current = n.file;
        titleField.text = n.title;
        body.text = n.desc;
    }

    function newNote(): void {
        armed = false;
        draftHold = false;
        current = "";
        titleField.text = "";
        body.text = "";
        titleField.forceActiveFocus();
    }

    function save(): void {
        const title = titleField.text.trim() || "Untitled";
        const file = current || (stamp() + "-" + slug(title) + ".md");
        wantSelect = file;
        draftHold = false;
        ExtrasState.noteDraft = "";
        saver.environment = ({D: dir, F: file, BODY: "# " + title + "\n\n" + body.text});
        saver.command = ["sh", "-c", 'mkdir -p "$D" && printf "%s\\n" "$BODY" > "$D/$F"'];
        saver.running = true;
        status = "Saved";
        statusTimer.restart();
    }

    function remove(): void {
        if (!current)
            return;
        if (!armed) {
            armed = true;
            armTimer.restart();
            return;
        }
        armed = false;
        saver.environment = ({D: dir, F: current});
        saver.command = ["sh", "-c", 'rm -f "$D/$F"'];
        saver.running = true;
        current = "";
        titleField.text = "";
        body.text = "";
        status = "Deleted";
        statusTimer.restart();
    }

    onIsCurrentChanged: {
        if (isCurrent)
            load();
        else
            ExtrasState.chatOpen = false;
    }
    Component.onCompleted: {
        try {
            const d = JSON.parse(ExtrasState.noteDraft || "{}");
            if (d.t || d.b) {
                current = d.f || "";
                titleField.text = d.t || "";
                body.text = d.b || "";
                draftHold = true;
            }
        } catch (e) {
        }
        ready = true;
        load();
    }

    Timer {
        id: statusTimer

        interval: 2500
        onTriggered: root.status = ""
    }

    Timer {
        id: armTimer

        interval: 3500
        onTriggered: root.armed = false
    }

    Process {
        id: saver

        onRunningChanged: if (!running)
            root.load()
    }

    // one record per note: name, then the text, split with control characters
    Process {
        id: list

        command: ["sh", "-c", 'mkdir -p "$D"; for f in "$D"/*.md; do [ -f "$f" ] || continue; echo "$f"; done | while IFS= read -r f; do printf "%s\\036" "$(basename "$f")"; cat "$f"; printf "\\037"; done']
        stdout: StdioCollector {
            onStreamFinished: {
                const rows = [];
                for (const chunk of text.split("\x1f")) {
                    const i = chunk.indexOf("\x1e");
                    if (i < 0)
                        continue;
                    const file = chunk.slice(0, i).trim();
                    const raw = chunk.slice(i + 1);
                    const nl = raw.indexOf("\n");
                    const first = (nl < 0 ? raw : raw.slice(0, nl)).replace(/^#+\s*/, "").trim();
                    const rest = nl < 0 ? "" : raw.slice(nl + 1).replace(/^\n/, "").replace(/\n+$/, "");
                    rows.push({file: file, title: first || file, desc: rest});
                }
                // newest first: the file names start with the date
                rows.sort((a, b) => a.file < b.file ? 1 : -1);
                notes.clear();
                for (const r of rows)
                    notes.append(r);
                let sel = -1;
                for (let k = 0; k < notes.count; k++) {
                    if (notes.get(k).file === (root.wantSelect || root.current))
                        sel = k;
                }
                root.wantSelect = "";
                if (sel >= 0 && !root.draftHold)
                    root.open(sel);
            }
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
        implicitHeight: 40
        radius: ma.pressed ? 8 : height / 2
        scale: ma.pressed ? 0.94 : 1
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

    RowLayout {
        anchors.fill: parent
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.large

        // the notes
        ColumnLayout {
            Layout.preferredWidth: 270
            Layout.fillHeight: true
            spacing: Tokens.spacing.medium

            RowLayout {
                Text {
                    Layout.fillWidth: true
                    text: "Notes"
                    color: Colours.palette.m3primary
                    font.pixelSize: 20
                    font.weight: Font.Bold
                }
                Chip {
                    icon: "add"
                    label: "New"
                    filled: true
                    onClicked: root.newNote()
                }
            }

            ListView {
                id: view

                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 8
                model: notes

                displaced: Transition {
                    NumberAnimation { properties: "y"; duration: 240; easing.type: Easing.OutCubic }
                }

                Text {
                    anchors.centerIn: parent
                    visible: notes.count === 0
                    text: "No notes yet"
                    color: Colours.palette.m3outline
                    font.pixelSize: 14
                }

                delegate: Rectangle {
                    id: card

                    required property string file
                    required property string title
                    required property string desc
                    required property int index
                    readonly property bool sel: root.current === file

                    width: view.width
                    height: 74
                    radius: sel ? 16 : 26
                    color: sel ? Colours.palette.m3secondaryContainer : Colours.palette.m3surfaceContainer

                    Behavior on radius {
                        NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.8 }
                    }
                    Behavior on color {
                        ColorAnimation { duration: 180 }
                    }

                    Column {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 2

                        Text {
                            width: parent.width
                            text: card.title
                            elide: Text.ElideRight
                            color: card.sel ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurface
                            font.pixelSize: 15
                            font.weight: Font.DemiBold
                        }
                        Text {
                            width: parent.width
                            text: card.desc.replace(/\n/g, " ")
                            elide: Text.ElideRight
                            maximumLineCount: 2
                            wrapMode: Text.WordWrap
                            color: card.sel ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurfaceVariant
                            opacity: 0.8
                            font.pixelSize: 12
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.open(card.index)
                    }
                }
            }
        }

        // the editor
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Tokens.spacing.medium

            StyledTextField {
                id: titleField

                onTextChanged: draftT.restart()
                Layout.fillWidth: true
                placeholderText: "Name of the note"
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 24
                color: Colours.palette.m3surfaceContainer

                Flickable {
                    id: fl

                    anchors.fill: parent
                    anchors.margins: 14
                    clip: true
                    contentWidth: width
                    contentHeight: Math.max(height, body.implicitHeight)

                    TextEdit {
                        id: body

                        onTextChanged: draftT.restart()
                        width: fl.width
                        height: Math.max(fl.height, implicitHeight)
                        wrapMode: TextEdit.Wrap
                        color: Colours.palette.m3onSurface
                        selectionColor: Colours.palette.m3primary
                        selectedTextColor: Colours.palette.m3onPrimary
                        font.pixelSize: 15
                        selectByMouse: true

                        Text {
                            visible: !body.text && !body.activeFocus
                            text: "Describe it, jot it down..."
                            color: Colours.palette.m3outline
                            font: body.font
                        }
                    }
                }
            }

            RowLayout {
                spacing: 10

                Chip {
                    icon: "save"
                    label: "Save"
                    filled: true
                    onClicked: root.save()
                }
                Chip {
                    visible: root.current !== ""
                    icon: "delete"
                    label: root.armed ? "Are you sure?" : "Delete"
                    danger: true
                    onClicked: root.remove()
                }
                Text {
                    Layout.fillWidth: true
                    text: root.status || (root.current ? root.current : "New note")
                    elide: Text.ElideMiddle
                    color: Colours.palette.m3outline
                    font.pixelSize: 12
                }
            }
        }
    }
}
