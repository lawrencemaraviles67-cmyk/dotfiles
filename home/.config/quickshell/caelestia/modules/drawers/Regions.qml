pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Caelestia.Config
import qs.modules.bar as Bar

Region {
    id: root

    required property Bar.BarWrapper bar
    required property Panels panels
    required property var win

    readonly property real borderThickness: win.contentItem.Config.border.thickness
    readonly property real clampedThickness: win.contentItem.Config.border.clampedThickness

    x: (win.barSide === "left" ? bar.clampedWidth : clampedThickness) + win.dragMaskPadding // desktop-extras-was:    x: bar.clampedWidth + win.dragMaskPadding
    y: (win.barSide === "top" ? bar.clampedWidth : clampedThickness) + win.dragMaskPadding // desktop-extras-was:    y: clampedThickness + win.dragMaskPadding
    width: win.width - (win.barHoriz ? clampedThickness : bar.clampedWidth) - clampedThickness - win.dragMaskPadding * 2 // desktop-extras-was:    width: win.width - bar.clampedWidth - clampedThickness - win.dragMaskPadding * 2
    height: win.height - (win.barHoriz ? bar.clampedWidth : clampedThickness) - clampedThickness - win.dragMaskPadding * 2 // desktop-extras-was:    height: win.height - clampedThickness * 2 - win.dragMaskPadding * 2
    intersection: Intersection.Xor

    R {
        panel: root.panels.dashboard
        x: root.ex(panel, root.panels.dashEdge, root.panels.dashboard.offsetScale); y: root.ey(panel, root.panels.dashEdge, root.panels.dashboard.offsetScale); width: root.ew(panel, root.panels.dashEdge, root.panels.dashboard.offsetScale) // desktop-extras-was:        y: 0
        height: root.eh(panel, root.panels.dashEdge, root.panels.dashboard.offsetScale) // desktop-extras-was:        height: panel.height * (1 - root.panels.dashboard.offsetScale) + root.borderThickness
    }

    R {
        panel: root.panels.launcher
        x: root.ex(panel, root.panels.launcherEdge, root.panels.launcher.offsetScale); y: root.ey(panel, root.panels.launcherEdge, root.panels.launcher.offsetScale); width: root.ew(panel, root.panels.launcherEdge, root.panels.launcher.offsetScale) // desktop-extras-was:        y: root.win.height - height
        height: root.eh(panel, root.panels.launcherEdge, root.panels.launcher.offsetScale) // desktop-extras-was:        height: panel.height * (1 - root.panels.launcher.offsetScale) + root.borderThickness
    }

    R {
        panel: root.panels.phone
        x: root.ex(panel, root.panels.phoneEdge, root.panels.phone.offsetScale); y: root.ey(panel, root.panels.phoneEdge, root.panels.phone.offsetScale); width: root.ew(panel, root.panels.phoneEdge, root.panels.phone.offsetScale) // desktop-extras-was:        y: root.win.height - height
        height: root.eh(panel, root.panels.phoneEdge, root.panels.phone.offsetScale) // desktop-extras-was:        height: panel.height * (1 - root.panels.phone.offsetScale) + root.borderThickness
    }

    R {
        id: sessionRegion

        panel: root.panels.sessionWrapper
        x: root.win.width - width
        width: panel.width * (1 - root.panels.session.offsetScale) + root.win.insetR + sidebarRegion.width // desktop-extras-was:        width: panel.width * (1 - root.panels.session.offsetScale) + root.borderThickness + sidebarRegion.width
    }

    R {
        id: sidebarRegion

        panel: root.panels.sidebar
        x: root.win.width - width
        width: panel.width * (1 - root.panels.sidebar.offsetScale) + root.win.insetR // desktop-extras-was:        width: panel.width * (1 - root.panels.sidebar.offsetScale) + root.borderThickness
    }

    R {
        panel: root.panels.osdWrapper
        x: root.win.width - width
        width: panel.width * (1 - root.panels.osd.offsetScale) + root.win.insetR + sessionRegion.width // desktop-extras-was:        width: panel.width * (1 - root.panels.osd.offsetScale) + root.borderThickness + sessionRegion.width
    }

    R {
        panel: root.panels.notifications
        y: 0
        height: panel.height + root.win.insetT // desktop-extras-was:        height: panel.height + root.borderThickness
    }

    R {
        panel: root.panels.utilities
        x: root.ex(panel, root.panels.utilEdge, root.panels.utilities.offsetScale); y: root.ey(panel, root.panels.utilEdge, root.panels.utilities.offsetScale); width: root.ew(panel, root.panels.utilEdge, root.panels.utilities.offsetScale) // desktop-extras-was:        y: root.win.height - height
        height: root.eh(panel, root.panels.utilEdge, root.panels.utilities.offsetScale) // desktop-extras-was:        height: panel.height * (1 - root.panels.utilities.offsetScale) + root.borderThickness
    }

    R {
        panel: root.panels.popoutsWrapper
        width: panel.width * (root.win.barHoriz ? 1 : 1 - root.panels.popoutsWrapper.offsetScale); height: panel.height * (root.win.barHoriz ? 1 - root.panels.popoutsWrapper.offsetScale : 1) // desktop-extras-was:        width: panel.width * (1 - root.panels.popoutsWrapper.offsetScale)
    }

// >>> desktop-extras
    function ew(p: Item, e: string, o: real): real {
        return e === "left" ? p.width * (1 - o) + win.insetL : e === "right" ? p.width * (1 - o) + win.insetR : p.width;
    }
    function eh(p: Item, e: string, o: real): real {
        return e === "top" ? p.height * (1 - o) + win.insetT : e === "bottom" ? p.height * (1 - o) + win.insetB : p.height;
    }
    function ex(p: Item, e: string, o: real): real {
        return e === "left" ? 0 : e === "right" ? win.width - ew(p, e, o) : p.x + win.insetL;
    }
    function ey(p: Item, e: string, o: real): real {
        return e === "top" ? 0 : e === "bottom" ? win.height - eh(p, e, o) : p.y + win.insetT;
    }

// <<< desktop-extras
    component R: Region {
        required property Item panel

        x: panel.x + root.win.insetL // desktop-extras-was:        x: panel.x + root.bar.implicitWidth
        y: panel.y + root.win.insetT // desktop-extras-was:        y: panel.y + root.borderThickness
        width: panel.width
        height: panel.height
        intersection: Intersection.Subtract
    }
}
