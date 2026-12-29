pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
// >>> desktop-extras
import qs.services
// <<< desktop-extras
import Caelestia.Config
import qs.components.containers
import qs.modules.bar as Bar

Scope {
    id: root

    required property ShellScreen screen
    required property Bar.BarWrapper bar

    ExclusionZone {
        anchors.left: true
        exclusiveZone: ExtrasState.barSide === "left" ? root.bar.exclusiveZone : contentItem.Config.border.thickness // desktop-extras-was:        exclusiveZone: root.bar.exclusiveZone
    }

    ExclusionZone {
        anchors.top: true; exclusiveZone: ExtrasState.barSide === "top" ? root.bar.exclusiveZone : contentItem.Config.border.thickness // desktop-extras-was:        anchors.top: true
    }

    ExclusionZone {
        anchors.right: true; exclusiveZone: ExtrasState.barSide === "right" ? root.bar.exclusiveZone : contentItem.Config.border.thickness // desktop-extras-was:        anchors.right: true
    }

    ExclusionZone {
        anchors.bottom: true; exclusiveZone: ExtrasState.barSide === "bottom" ? root.bar.exclusiveZone : contentItem.Config.border.thickness // desktop-extras-was:        anchors.bottom: true
    }

    component ExclusionZone: StyledWindow {
        screen: root.screen
        name: "border-exclusion"
        exclusiveZone: contentItem.Config.border.thickness
        mask: Region {}
        implicitWidth: 1
        implicitHeight: 1
    }
}
