import QtQuick.Layouts
import Caelestia.Config
import qs.modules.nexus.common

PageBase {
    id: root

    title: "Desktop extras"

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        NavRow {
            first: true
            icon: "shield"
            text: "Privacy and power"
            subtext: "Privacy mode, overheat alert, power buttons, earbang, login animation"
            onClicked: root.nState.openSubPage(1)
        }

        NavRow {
            icon: "lightbulb"
            text: "Lights and sound"
            subtext: "Listener, Scroll Lock pulse"
            onClicked: root.nState.openSubPage(2)
        }

        NavRow {
            last: true
            icon: "save"
            text: "Settings backup"
            subtext: "Export and import your settings as a JSON file"
            onClicked: root.nState.openSubPage(3)
        }
    }
}
