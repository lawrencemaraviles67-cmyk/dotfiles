pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property alias enabled: adapter.enabled
    property alias sigilOpacity: adapter.sigilOpacity
    property alias sigilSize: adapter.sigilSize
    property alias posX: adapter.posX
    property alias restMargin: adapter.restMargin
    property alias floatHeight: adapter.floatHeight
    property alias riseHeight: adapter.riseHeight
    property alias sensitivity: adapter.sensitivity
    property alias idleSpin: adapter.idleSpin

    FileView {
        path: `${Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config"}/caelestia/audio-sigil.json`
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
            property real sigilOpacity: 1.0
            property real sigilSize: 220
            property real posX: 0.5
            property real restMargin: 4
            property real floatHeight: 5
            property real riseHeight: 55
            property real sensitivity: 1.2
            property real idleSpin: 12
        }
    }
}
