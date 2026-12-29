pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property alias enabled: adapter.enabled
    property alias autoHide: adapter.autoHide
    property alias schemeColours: adapter.schemeColours
    property alias fromTop: adapter.fromTop
    property alias heightRatio: adapter.heightRatio
    property alias idleOpacity: adapter.idleOpacity
    property alias sensitivity: adapter.sensitivity
    property alias glow: adapter.glow
    property alias waviness: adapter.waviness
    property alias driftSpeed: adapter.driftSpeed
    property alias beatPunch: adapter.beatPunch
    property alias attack: adapter.attack
    property alias decay: adapter.decay
    property alias renderScale: adapter.renderScale

    FileView {
        path: `${Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config"}/caelestia/aurora-visualiser.json`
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
            property bool autoHide: false
            property bool schemeColours: true
            property bool fromTop: false
            property real heightRatio: 0.8
            property real idleOpacity: 0.3
            property real sensitivity: 1.3
            property real glow: 2.2
            property real waviness: 1.0
            property real driftSpeed: 1.0
            property real beatPunch: 1.0
            property real attack: 0.5
            property real decay: 0.09
            property real renderScale: 0.75
        }
    }
}
