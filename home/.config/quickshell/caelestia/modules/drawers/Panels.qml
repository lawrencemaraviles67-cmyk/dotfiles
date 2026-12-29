import QtQuick
import Quickshell
import Caelestia.Config
import qs.components
// >>> desktop-extras
import qs.services
// <<< desktop-extras
import qs.modules.bar as Bar
import qs.modules.dashboard as Dashboard
import qs.modules.launcher as Launcher
import qs.modules.notifications as Notifications
import qs.modules.osd as Osd
import qs.modules.phone as Phone
import qs.modules.session as Session
import qs.modules.sidebar as Sidebar
import qs.modules.utilities as Utilities
import qs.modules.bar.popouts as BarPopouts
import qs.modules.utilities.toasts as Toasts

Item {
    id: root

    required property ShellScreen screen
    required property ScreenState screenState
    required property Bar.BarWrapper bar
    required property real borderThickness
// >>> desktop-extras
    readonly property string barSide: ExtrasState.barSide
    readonly property bool barHoriz: barSide === "top" || barSide === "bottom"
    readonly property real insetL: barSide === "left" ? bar.thickness : borderThickness
    readonly property real insetR: barSide === "right" ? bar.thickness : borderThickness
    readonly property real insetT: barSide === "top" ? bar.thickness : borderThickness
    readonly property real insetB: barSide === "bottom" ? bar.thickness : borderThickness
    function edgeOf(p: string): string {
        if (p === "left" || p === "right")
            return p;
        return p.startsWith("top") ? "top" : "bottom";
    }
    function edgeX(edge: string, p: string, w: real, off: real): real {
        if (edge === "left")
            return -(w + 5) * off;
        if (edge === "right")
            return width - w + (w + 5) * off;
        return p.endsWith("-left") ? 0 : p.endsWith("-right") ? width - w : Math.round((width - w) / 2);
    }
    function edgeY(edge: string, h: real, off: real): real {
        if (edge === "top")
            return -(h + 5) * off;
        if (edge === "bottom")
            return height - h + (h + 5) * off;
        return Math.round((height - h) / 2);
    }
    readonly property string dashEdge: edgeOf(ExtrasState.dashPos)
    readonly property string utilPos: screenState.sidebar ? "bottom-right" : ExtrasState.utilPos
    readonly property string utilEdge: edgeOf(utilPos)
// <<< desktop-extras

    readonly property alias osd: osd
    readonly property alias osdWrapper: osdWrapper
    readonly property alias notifications: notifications
    readonly property alias session: session
    readonly property alias sessionWrapper: sessionWrapper
    readonly property alias launcher: launcher
// >>> desktop-extras
    readonly property string launcherPos: ExtrasState.caelPos
    readonly property string launcherEdge: edgeOf(launcherPos)
// <<< desktop-extras
    readonly property alias phone: phone
// >>> desktop-extras
    readonly property string phonePos: ExtrasState.phonePos
    readonly property string phoneEdge: edgeOf(phonePos)
    function phoneX(w: real, off: real): real {
        if (phoneEdge === "left")
            return -(w + 30) * off;
        if (phoneEdge === "right")
            return width - w + (w + 30) * off;
        return edgeX(phoneEdge, phonePos, w, 0);
    }
    function phoneY(h: real, off: real): real {
        if (phoneEdge === "top")
            return -(h + 30) * off;
        if (phoneEdge === "bottom")
            return height - h + (h + 30) * off;
        return Math.round((height - h) / 2);
    }
    // Dashboard and utilities step aside (along their edge) when the phone is out and in the way
    readonly property bool phoneUp: phone.offsetScale < 0.5
    function shiftFor(edge: string, pos: string, w: real, h: real): real {
        if (!phoneUp)
            return 0;
        const horiz = edge === "top" || edge === "bottom";
        const x0 = edgeX(edge, pos, w, 0), y0 = edgeY(edge, h, 0);
        const pw = phone.width, ph = phone.height;
        const px = phoneX(pw, 0), py = phoneY(ph, 0);
        if (x0 >= px + pw || x0 + w <= px || y0 >= py + ph || y0 + h <= py)
            return 0;
        const a0 = horiz ? x0 : y0, size = horiz ? w : h, total = horiz ? width : height;
        const p0 = horiz ? px : py, psize = horiz ? pw : ph;
        const after = p0 + psize + 12, before = p0 - size - 12;
        const preferAfter = a0 + size / 2 >= p0 + psize / 2;
        const fits = v => v >= 0 && v + size <= total;
        const target = preferAfter ? (fits(after) ? after : before) : (fits(before) ? before : after);
        return Math.max(0, Math.min(total - size, target)) - a0;
    }
// <<< desktop-extras
    readonly property alias dashboard: dashboard
    readonly property alias popouts: popoutsWrapper.content
    readonly property alias popoutsWrapper: popoutsWrapper
    readonly property alias utilities: utilities
    readonly property alias toasts: toasts
    readonly property alias sidebar: sidebar

    anchors.fill: parent
    anchors.margins: borderThickness
    anchors.leftMargin: insetL; anchors.rightMargin: insetR; anchors.topMargin: insetT; anchors.bottomMargin: insetB // desktop-extras-was:    anchors.leftMargin: bar.implicitWidth

    Item {
        id: osdWrapper

        anchors.verticalCenter: parent.verticalCenter
        anchors.right: parent.right
        anchors.rightMargin: sessionWrapper.anchors.rightMargin + session.width * (1 - session.offsetScale)
        clip: sidebar.visible || session.visible

        implicitWidth: osd.implicitWidth * (1 - osd.offsetScale)
        implicitHeight: osd.implicitHeight

        Osd.Wrapper {
            id: osd

            screen: root.screen
            screenState: root.screenState
            sidebarOrSessionVisible: sidebar.visible || session.visible

            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
        }
    }

    Notifications.Wrapper {
        id: notifications

        screenState: root.screenState
        sidebarPanel: sidebar
        osdPanel: osdWrapper
        sessionPanel: sessionWrapper
        utilitiesPanel: utilities

        anchors.top: parent.top
        anchors.right: parent.right
    }

    Item {
        id: sessionWrapper

        anchors.verticalCenter: parent.verticalCenter
        anchors.right: parent.right
        anchors.rightMargin: sidebar.width * (1 - sidebar.offsetScale)
        clip: sidebar.visible

        implicitWidth: session.implicitWidth * (1 - session.offsetScale)
        implicitHeight: session.implicitHeight

        Session.Wrapper {
            id: session

            screenState: root.screenState
            sidebarVisible: sidebar.visible

            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
        }
    }

    Launcher.Wrapper {
        id: launcher

        screen: root.screen
        screenState: root.screenState
        panels: root

        x: root.edgeX(root.launcherEdge, root.launcherPos, width, offsetScale) // desktop-extras-was:        anchors.horizontalCenter: parent.horizontalCenter
        y: root.edgeY(root.launcherEdge, height, offsetScale) // desktop-extras-was:        anchors.bottom: parent.bottom
    }

    Phone.Wrapper {
        id: phone

        screen: root.screen
        screenState: root.screenState

        x: root.phoneX(width, offsetScale) // desktop-extras-was:        anchors.left: parent.left
        y: root.phoneY(height, offsetScale) // desktop-extras-was:        anchors.bottom: parent.bottom
    }

    Dashboard.Wrapper {
        id: dashboard

        screenState: root.screenState

        x: root.edgeX(root.dashEdge, ExtrasState.dashPos, width, offsetScale) + (root.dashEdge === "top" || root.dashEdge === "bottom" ? root.shiftFor(root.dashEdge, ExtrasState.dashPos, width, height) : 0) // desktop-extras-was:        anchors.horizontalCenter: parent.horizontalCenter
        y: root.edgeY(root.dashEdge, height, offsetScale) + (root.dashEdge === "left" || root.dashEdge === "right" ? root.shiftFor(root.dashEdge, ExtrasState.dashPos, width, height) : 0) // desktop-extras-was:        anchors.top: parent.top
    }

    BarPopouts.ClipWrapper {
        id: popoutsWrapper

        screen: root.screen
        borderThickness: root.borderThickness
    }

    Utilities.Wrapper {
        id: utilities

        screenState: root.screenState
        sidebar: sidebar
        popouts: popoutsWrapper.content

        y: root.edgeY(root.utilEdge, height, offsetScale) + (root.utilEdge === "left" || root.utilEdge === "right" ? root.shiftFor(root.utilEdge, root.utilPos, width, height) : 0) // desktop-extras-was:        anchors.bottom: parent.bottom
        x: root.edgeX(root.utilEdge, root.utilPos, width, offsetScale) + (root.utilEdge === "top" || root.utilEdge === "bottom" ? root.shiftFor(root.utilEdge, root.utilPos, width, height) : 0) // desktop-extras-was:        anchors.right: parent.right
    }

    Toasts.Toasts {
        id: toasts

        anchors.bottom: sidebar.visible || root.utilPos !== "bottom-right" ? parent.bottom : utilities.top // desktop-extras-was:        anchors.bottom: sidebar.visible ? parent.bottom : utilities.top
        anchors.right: sidebar.left
        anchors.margins: Tokens.padding.medium
    }

    Sidebar.Wrapper {
        id: sidebar

        screenState: root.screenState

        anchors.top: notifications.bottom
        anchors.bottom: root.utilPos !== "bottom-right" ? parent.bottom : utilities.top // desktop-extras-was:        anchors.bottom: utilities.top
        anchors.right: parent.right
        anchors.topMargin: -notifications.anchors.topMargin
    }
}
