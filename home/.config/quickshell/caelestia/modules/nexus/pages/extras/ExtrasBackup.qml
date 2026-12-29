import QtQuick
import Quickshell
import Quickshell.Io
import QtQuick.Layouts
import Caelestia.Config
import qs.services
import qs.modules.nexus.common

PageBase {
    id: page

    title: "Settings backup"
    isSubPage: true

    ColumnLayout {
        id: root

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: page.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

    SectionHeader {
        text: "Settings backup"
    }

    ToggleRow {
        visible: true
        text: "Include API keys in the export"
        subtext: "Off: chat, voice and Fish Audio keys are left out of the file"
        checked: ExtrasState.jsonKeys
        onToggled: ExtrasState.jsonKeys = checked
    }

    TextFieldRow {
        label: "Settings file"
        subtext: "Where to write or read. Empty means ~/caelestia-extras-settings.json"
        value: ExtrasState.jsonPath
        onEditingFinished: v => ExtrasState.jsonPath = v
    }

    RowButton {
        icon: "upload"
        text: "Export my settings to the file"
        onClicked: {
            jsonRun.command = ["python3", Quickshell.shellPath("modules/extras-json.py"), "export", ExtrasState.jsonPath || (Quickshell.env("HOME") + "/caelestia-extras-settings.json")].concat(ExtrasState.jsonKeys ? ["keys"] : []);
            jsonRun.running = true;
        }
    }

    RowButton {
        icon: "download"
        text: "Import settings from the file"
        onClicked: {
            jsonRun.command = ["python3", Quickshell.shellPath("modules/extras-json.py"), "import", ExtrasState.jsonPath || (Quickshell.env("HOME") + "/caelestia-extras-settings.json")];
            jsonRun.running = true;
        }
    }

    Rectangle {
        visible: ExtrasState.jsonStatus !== ""
        Layout.fillWidth: true
        implicitHeight: jsonText.implicitHeight + 28
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            id: jsonText

            x: 20
            y: 14
            width: parent.width - 40
            text: ExtrasState.jsonStatus
            wrapMode: Text.WordWrap
            color: Colours.palette.m3onSurface
            font.pixelSize: 13
        }
    }

    Process {
        id: jsonRun

        stdout: StdioCollector {
            onStreamFinished: ExtrasState.jsonStatus = text.trim()
        }
    }

    ExtrasReset {
        what: "settings backup"
        onConfirmed: {
            ExtrasState.jsonPath = "";
            ExtrasState.jsonStatus = "";
            ExtrasState.jsonKeys = false;
        }
    }
    }
}
