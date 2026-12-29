import QtQuick.Layouts
import Caelestia.Config
import qs.modules.nexus.common

PageBase {
    id: root

    title: "Background"

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        NavRow {
            first: true
            icon: "layers"
            text: "Visualiser layers"
            subtext: "Up to five layers of bars, waves, glow and particles"
            onClicked: root.nState.openSubPage(1)
        }

        NavRow {
            icon: "equalizer"
            text: "Other visualisers"
            subtext: "Background bars, aurora, outline, volume bars, audio cursor"
            onClicked: root.nState.openSubPage(2)
        }

        NavRow {
            icon: "blur_on"
            text: "Screen effects"
            subtext: "Zoom, shaders, rounding, shake, shadows, fake brightness"
            onClicked: root.nState.openSubPage(3)
        }

        NavRow {
            last: true
            icon: "widgets"
            text: "Widgets"
            subtext: "Clock, calendar, GIF, system monitor, volume, media player"
            onClicked: root.nState.openSubPage(4)
        }
    }
}
