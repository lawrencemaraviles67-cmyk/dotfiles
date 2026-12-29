pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// A fake brightness slider: a black sheet over the screen. Works on monitors with no backlight control.
Scope {
    Variants {
        model: ExtrasState.fakeDim ? Quickshell.screens : []

        PanelWindow {
            required property var modelData

            screen: modelData
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "caelestia-fakedim"
            mask: Region {}

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            Rectangle {
                anchors.fill: parent
                color: "black"
                opacity: 1 - Math.max(0.05, Math.min(1, ExtrasState.fakeBrightness))

                Behavior on opacity {
                    NumberAnimation { duration: 120 }
                }
            }
        }
    }
}
