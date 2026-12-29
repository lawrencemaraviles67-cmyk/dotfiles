pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property alias enabled: adapter.enabled
    property alias arcs: adapter.arcs
    property alias rainbow: adapter.rainbow
    property alias idleGlow: adapter.idleGlow
    property alias lineOpacity: adapter.lineOpacity
    property alias glow: adapter.glow
    property alias corner: adapter.corner
    // Slider position to pixels, finer control for small corners
    readonly property real cornerPx: Math.round(600 * adapter.corner * adapter.corner)
    property alias speed: adapter.speed

    FileView {
        path: `${Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config"}/caelestia/border-lightning.json`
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
            property bool arcs: false
            property bool rainbow: false
            property bool idleGlow: true
            property real lineOpacity: 0.75
            property real glow: 0.3
            property real corner: 0.2
            property real speed: 0.4
        }
    }
}
