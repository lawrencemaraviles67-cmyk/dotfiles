pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property alias enabled: adapter.enabled
    property alias mirror: adapter.mirror
    property alias barOpacity: adapter.barOpacity
    property alias size: adapter.size
    property alias density: adapter.density
    property alias thickness: adapter.thickness
    property alias spacing: adapter.spacing
    readonly property int gap: Math.round(1 + 8 * adapter.spacing)
    readonly property int px: Math.round(1 + 8 * adapter.thickness)
    readonly property int count: Math.round(4 + 28 * adapter.density)

    FileView {
        path: `${Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config"}/caelestia/bar-visualiser.json`
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                writeAdapter();
        }

        JsonAdapter {
            id: adapter

            property bool enabled: true
            property bool mirror: true
            property real barOpacity: 0.85
            property real size: 0.65
            property real thickness: 0.14
            property real spacing: 0.25
            property real density: 0.286
        }
    }
}
