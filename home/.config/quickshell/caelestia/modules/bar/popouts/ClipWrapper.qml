pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.components
// >>> desktop-extras
import qs.services
// <<< desktop-extras
import qs.modules.bar.popouts // Need to import this module so the Wrapper type is the same as others

Item {
    id: root

    required property ShellScreen screen
    required property real borderThickness
// >>> desktop-extras
    readonly property string side: ExtrasState.barSide
    readonly property bool horiz: side === "top" || side === "bottom"
// <<< desktop-extras

    readonly property alias content: content
    property real offsetScale: (side === "left" && x > 0) || content.hasCurrent || content.isDetached ? 0 : 1 // desktop-extras-was:    property real offsetScale: x > 0 || content.hasCurrent ? 0 : 1

    visible: width > 0 && height > 0
    clip: true

    implicitWidth: content.implicitWidth * (horiz ? 1 : 1 - offsetScale) // desktop-extras-was:    implicitWidth: content.implicitWidth * (1 - offsetScale)
    implicitHeight: content.implicitHeight * (horiz ? 1 - offsetScale : 1) // desktop-extras-was:    implicitHeight: content.implicitHeight

    x: content.isDetached ? (parent.width - content.nonAnimWidth) / 2 : horiz ? Math.max(0, Math.min(parent.width - content.nonAnimWidth, Math.floor(content.currentCenter - borderThickness - content.nonAnimWidth / 2))) : side === "right" ? parent.width - width : 0 // desktop-extras-was:    x: content.isDetached ? (parent.width - content.nonAnimWidth) / 2 : 0
    y: {
        if (content.isDetached)
            return (parent.height - content.nonAnimHeight) / 2;
// >>> desktop-extras
        if (horiz)
            return side === "top" ? 0 : parent.height - height;
// <<< desktop-extras

        const off = content.currentCenter - borderThickness - content.nonAnimHeight / 2;
        const diff = parent.height - Math.floor(off + content.nonAnimHeight);
        if (diff < 0)
            return off + diff;
        return Math.max(off, 0);
    }

    Behavior on offsetScale {
        Anim {}
    }

    Behavior on x {
// >>> desktop-extras
        enabled: root.side === "left" || content.isDetached || (root.horiz && root.offsetScale < 1)
// <<< desktop-extras
        Anim {
            duration: content.animLength
            easing: content.animCurve
        }
    }

    Behavior on y {
        enabled: root.horiz ? content.isDetached : root.offsetScale < 1 // desktop-extras-was:        enabled: root.offsetScale < 1

        Anim {
            duration: content.animLength
            easing: content.animCurve
        }
    }

    Wrapper {
        id: content

        screen: root.screen
        offsetScale: root.offsetScale

        x: root.horiz ? (root.width - width) / 2 : root.side === "right" ? root.width - width + (implicitWidth + 5) * root.offsetScale : (-implicitWidth - 5) * root.offsetScale // desktop-extras-was:        anchors.verticalCenter: parent.verticalCenter
        y: root.side === "top" ? (-implicitHeight - 5) * root.offsetScale : root.side === "bottom" ? root.height - height + (implicitHeight + 5) * root.offsetScale : (root.height - height) / 2 // desktop-extras-was:        anchors.left: parent.left
         // desktop-extras-was:        anchors.leftMargin: (-implicitWidth - 5) * root.offsetScale
    }
}
