import QtQuick
import Caelestia.Services
import qs.services

// Wallpaper dimming, and a vignette / brightness that move with the music. Sits on top of the wallpaper.
Item {
    id: root

    property real level: 0
    readonly property bool reactive: !ExtrasState.ultraPerf && (ExtrasState.wallVigViz || ExtrasState.wallBrightViz) && !(ExtrasState.vizAutoHide && ExtrasState.windowsOpen)

    Loader {
        active: root.reactive
        sourceComponent: ServiceRef {
            service: Audio.cava
        }
    }

    FrameAnimation {
        running: root.reactive
        onTriggered: {
            const dt = Math.min(frameTime, 0.05);
            const raw = Audio.cava.values ?? [];
            let sum = 0;
            for (let i = 0; i < raw.length; i++)
                sum += raw[i];
            const lv = raw.length ? Math.min(1, sum / raw.length * 2.4 * ExtrasState.wallReactSens) : 0;
            root.level += (lv - root.level) * (1 - Math.exp(-(lv > root.level ? 26 : 5) * dt));
        }
    }

    // plain dimming
    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: ExtrasState.wallDim
        visible: opacity > 0.001
    }

    // brightness that follows the music
    Rectangle {
        anchors.fill: parent
        visible: ExtrasState.wallBrightViz && root.reactive
        color: ExtrasState.wallBrightMode === "darken" ? "black" : "white"
        opacity: root.level * ExtrasState.wallBrightAmt * (ExtrasState.wallBrightMode === "darken" ? 1.4 : 0.6)
    }

    // vignette: dark edges that breathe with the music
    Item {
        id: vig

        anchors.fill: parent
        visible: ExtrasState.wallVigViz && root.reactive
        opacity: Math.min(1, ExtrasState.wallVigBase + root.level * ExtrasState.wallVigAmt)
        readonly property real reach: 0.18 + 0.32 * (ExtrasState.wallVigBase + root.level * ExtrasState.wallVigAmt)

        Rectangle {
            anchors.top: parent.top
            width: parent.width
            height: parent.height * vig.reach
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.95) }
                GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0) }
            }
        }
        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: parent.height * vig.reach
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0) }
                GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.95) }
            }
        }
        Rectangle {
            anchors.left: parent.left
            height: parent.height
            width: parent.width * vig.reach * 0.7
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.95) }
                GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0) }
            }
        }
        Rectangle {
            anchors.right: parent.right
            height: parent.height
            width: parent.width * vig.reach * 0.7
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0) }
                GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.95) }
            }
        }
    }
}
