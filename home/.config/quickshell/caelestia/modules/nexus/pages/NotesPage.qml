import QtQuick
import qs.components
import qs.modules.nexus.common
import qs.modules.dashboard

// The same notes as the dashboard tab, in Settings. Files live in ~/.config/quickshell/caelestia/caelestia-notes/
PageBase {
    id: root

    title: "Notes"

    NotesTab {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: Math.min(root.cappedWidth, 900)
        height: 520
        isCurrent: root.visible
    }
}
