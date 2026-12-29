pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// The outline visualiser drawn in front of the windows instead of on the desktop.
Scope {
    Variants {
        model: ExtrasState.outline && ExtrasState.outlineFront ? Quickshell.screens : []

        PanelWindow {
            required property var modelData

            screen: modelData
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "caelestia-outline-front"
            // clicks go straight through
            mask: Region {}

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            OutlineViz {
                anchors.fill: parent
                front: true
            }
        }
    }
}
