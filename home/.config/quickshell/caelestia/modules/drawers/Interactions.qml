import QtQuick
import QtQuick.Controls
import Quickshell
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.modules.bar as Bar
import qs.modules.bar.popouts as BarPopouts

CustomMouseArea {
    id: root

    required property ShellScreen screen
    required property BarPopouts.Wrapper popouts
    required property ScreenState screenState
    required property Panels panels
    required property Bar.BarWrapper bar
    required property real borderThickness
    required property bool fullscreen

    property point dragStart
    property bool dashboardShortcutActive
    property bool osdShortcutActive
    property bool utilitiesShortcutActive

// >>> desktop-extras
    readonly property real insetL: panels.barSide === "left" ? bar.thickness : borderThickness
    readonly property real insetT: panels.barSide === "top" ? bar.thickness : borderThickness
    readonly property bool rightTaken: panels.dashEdge === "right" || panels.utilEdge === "right"

    function inward(edge: string, dx: real, dy: real): real {
        return edge === "left" ? dx : edge === "right" ? -dx : edge === "top" ? dy : -dy;
    }

    function inBar(x: real, y: real, t: real): bool {
        const side = panels.barSide;
        return side === "left" ? x < t : side === "right" ? x > width - t : side === "top" ? y < t : y > height - t;
    }

    function inRightX(x: real, panel: Item): bool {
        if (panels.barSide !== "right")
            return x > Math.min(width - Config.border.minThickness, insetL + panel.x);
        const edge = width - bar.thickness;
        return x <= edge && x > Math.min(edge - 8, insetL + panel.x);
    }

    function inPopoutHold(panel: Item, x: real, y: real): bool {
        const side = panels.barSide;
        if (side === "top")
            return y < insetT + panel.y + panel.height && withinPanelWidth(panel, x, y);
        if (side === "bottom")
            return y > insetT + panel.y && withinPanelWidth(panel, x, y);
        return (side === "right" ? x > insetL + panel.x : x < insetL + panel.x + panel.width) && withinPanelHeight(panel, x, y);
    }

    function withinEdge(panel: Item, edge: string, x: real, y: real): bool {
        return edge === "left" || edge === "right" ? withinPanelHeight(panel, x, y) : withinPanelWidth(panel, x, y);
    }

    function inEdge(panel: Item, edge: string, x: real, y: real, corner: real): bool {
        if (!withinEdge(panel, edge, x, y))
            return false;
        const size = (edge === "left" || edge === "right" ? panel.width : panel.height) * (1 - (panel.offsetScale ?? 0)); // qmllint disable missing-property
        const depth = edge === "left" ? x : edge === "right" ? width - x : edge === "top" ? y : height - y;
        if (panels.barSide === edge)
            return depth >= bar.thickness && depth < bar.thickness + Math.max(8, size) + corner;
        return depth < Math.max(Config.border.minThickness, Config.border.thickness + size) + corner;
    }

    function inPhoneZone(x: real, y: real, open: bool): bool {
        const e = panels.phoneEdge;
        const pos = panels.phonePos;
        const w = panels.phone.width, h = panels.phone.height;
        const px = insetL + panels.edgeX(e, pos, w, 0), py = insetT + panels.edgeY(e, h, 0);
        const r = Config.border.rounding;
        if (open) {
            const x0 = Math.max(e === "left" ? 0 : px - r, insetL), x1 = e === "right" ? width : px + w + r;
            const y0 = e === "top" ? 0 : py - r, y1 = e === "bottom" ? height : py + h + r;
            return x >= x0 && x <= x1 && y >= y0 && y <= y1;
        }
        const edge = Math.max(Config.border.minThickness, Config.border.thickness) + 2;
        const depth = e === "left" ? x : e === "right" ? width - x : e === "top" ? y : height - y;
        const t = panels.barSide === e ? bar.thickness : 0;
        if (depth < t || depth >= t + edge)
            return false;
        const horiz = e === "top" || e === "bottom";
        const v = horiz ? x : y, lo = horiz ? insetL : insetT, hi = horiz ? width : height;
        const corner = pos.endsWith("-left") ? lo : pos.endsWith("-right") ? hi - 90 : (lo + hi) / 2 - 45;
        return v >= corner && v < corner + 90;
    }

    function inDash(x: real, y: real): bool {
        return inEdge(panels.dashboard, panels.dashEdge, x, y, 0);
    }

    function inLaunch(x: real, y: real): bool {
        return inEdge(panels.launcher, panels.launcherEdge, x, y, 0);
    }

    function inUtil(x: real, y: real, corner = false): bool {
        return inEdge(panels.utilities, panels.utilEdge, x, y, corner ? Config.border.rounding : 0);
    }

// <<< desktop-extras
    function withinPanelHeight(panel: Item, x: real, y: real): bool {
        const panelY = root.insetT + panel.y; // desktop-extras-was:        const panelY = root.borderThickness + panel.y;
        return y >= panelY - Config.border.rounding && y <= panelY + panel.height + Config.border.rounding;
    }

    function withinPanelWidth(panel: Item, x: real, y: real): bool {
        const panelX = root.insetL + panel.x; // desktop-extras-was:        const panelX = bar.implicitWidth + panel.x;
        return x >= panelX - Config.border.rounding && x <= panelX + panel.width + Config.border.rounding;
    }

    function inLeftPanel(panel: Item, x: real, y: real): bool {
        return inPopoutHold(panel, x, y); // desktop-extras-was:        return x < bar.implicitWidth + panel.x + panel.width && withinPanelHeight(panel, x, y);
    }

    function inRightPanel(panel: Item, x: real, y: real): bool {
        return inRightX(x, panel) && withinPanelHeight(panel, x, y); // desktop-extras-was:        return x > Math.min(width - Config.border.minThickness, bar.implicitWidth + panel.x) && withinPanelHeight(panel, x, y);
    }

    function inTopPanel(panel: Item, x: real, y: real): bool {
        const panelHeight = panel.height * (1 - (panel.offsetScale ?? 0)); // qmllint disable missing-property
        return inEdge(panel, "top", x, y, 0); // desktop-extras-was:        return y < Math.max(Config.border.minThickness, Config.border.thickness + panelHeight) && withinPanelWidth(panel, x, y);
    }

    function inBottomPanel(panel: Item, x: real, y: real, isCorner = false): bool {
        const panelHeight = panel.height * (1 - (panel.offsetScale ?? 0)); // qmllint disable missing-property
        return inEdge(panel, "bottom", x, y, isCorner ? Config.border.rounding : 0); // desktop-extras-was:        return y > height - Math.max(Config.border.minThickness, Config.border.thickness + panelHeight) - (isCorner ? Config.border.rounding : 0) && withinPanelWidth(panel, x, y);
    }

    function inPhoneArea(x: real, y: real): bool {
// >>> desktop-extras
        if (!panels.phone.allowed)
            return false;
// <<< desktop-extras
        const left = root.insetL, barB = panels.barSide === "bottom" ? bar.thickness : 0; // desktop-extras-was:        const left = bar.implicitWidth;
        const edge = Math.max(Config.border.minThickness, Config.border.thickness) + 2;
        if (x < left)
            return false;
        if (!screenState.phone)
            return inPhoneZone(x, y, false); // desktop-extras-was:            return x < left + 90 && y > height - edge;
        return inPhoneZone(x, y, true); // desktop-extras-was:        return x <= left + panels.phone.width + Config.border.rounding && y >= height - Config.border.thickness - panels.phone.height - Config.border.rounding;
    }

    function onWheel(event: WheelEvent): void {
        if (fullscreen)
            return;
        if (inBar(event.x, event.y, bar.thickness)) { // desktop-extras-was:        if (event.x < bar.implicitWidth) {
            bar.handleWheel(panels.barHoriz ? event.x : event.y, event.angleDelta); // desktop-extras-was:            bar.handleWheel(event.y, event.angleDelta);
        }
    }

    anchors.fill: parent
    acceptedButtons: fullscreen ? Qt.NoButton : Qt.AllButtons
    hoverEnabled: true

    onPressed: event => dragStart = Qt.point(event.x, event.y)
    onContainsMouseChanged: {
        if (!containsMouse) {
            root.panels.phone.hovered = false;

            // Only hide if not activated by shortcut
            if (!osdShortcutActive) {
                screenState.osd = false;
                root.panels.osd.hovered = false;
            }

            if (!dashboardShortcutActive)
                screenState.dashboard = false;

            if (!utilitiesShortcutActive)
                screenState.utilities = false;

            if (!popouts.currentName.startsWith("traymenu") || ((popouts.current as StackView)?.depth ?? 0) <= 1) {
                popouts.hasCurrent = false;
                bar.closeTray();
            }

            if (Config.bar.showOnHover)
                bar.isHovered = false;

            if (Config.sidebar.showOnHover)
                screenState.sidebar = false;
        }
    }

    onPositionChanged: event => {
        if (popouts.isDetached)
            return;

        const x = event.x;
        const y = event.y;
        const dragX = x - dragStart.x;
        const dragY = y - dragStart.y;

        if (fullscreen) {
            root.panels.osd.hovered = inRightPanel(panels.osdWrapper, x, y);
            return;
        }

        // Show bar in non-exclusive mode on hover
        if (!screenState.bar && Config.bar.showOnHover && inBar(x, y, bar.clampedWidth)) // desktop-extras-was:        if (!screenState.bar && Config.bar.showOnHover && x < bar.clampedWidth)
            bar.isHovered = true;

        // Show/hide bar on drag
        if (pressed && inBar(dragStart.x, dragStart.y, bar.clampedWidth)) { // desktop-extras-was:        if (pressed && dragStart.x < bar.clampedWidth) {
            if (inward(panels.barSide, dragX, dragY) > Config.bar.dragThreshold) // desktop-extras-was:            if (dragX > Config.bar.dragThreshold)
                screenState.bar = true;
            else if (inward(panels.barSide, dragX, dragY) < -Config.bar.dragThreshold) // desktop-extras-was:            else if (dragX < -Config.bar.dragThreshold)
                screenState.bar = false;
        }

        if (panels.sidebar.offsetScale === 1) {
            // Show osd on hover
            const showOsd = !rightTaken && inRightPanel(panels.osdWrapper, x, y); // desktop-extras-was:            const showOsd = inRightPanel(panels.osdWrapper, x, y);

            // Always update visibility based on hover if not in shortcut mode
            if (!osdShortcutActive) {
                screenState.osd = showOsd;
                root.panels.osd.hovered = showOsd;
            } else if (showOsd) {
                // If hovering over OSD area while in shortcut mode, transition to hover control
                osdShortcutActive = false;
                root.panels.osd.hovered = true;
            }

            const showSidebar = pressed && inRightX(dragStart.x, panels.sidebar); // desktop-extras-was:            const showSidebar = pressed && dragStart.x > Math.min(width - Config.border.minThickness, bar.implicitWidth + panels.sidebar.x);

            // Show sidebar on hover (top-right corner, bounded by notification panel height)
            if (Config.sidebar.showOnHover) {
                const sidebarTriggerY = Math.max(Config.sidebar.minHoverThreshold, panels.notifications.y + panels.notifications.height + insetT); // desktop-extras-was:                const sidebarTriggerY = Math.max(Config.sidebar.minHoverThreshold, panels.notifications.y + panels.notifications.height + borderThickness);
                const showSidebarHover = inRightX(x, panels.sidebar) && y <= sidebarTriggerY; // desktop-extras-was:                const showSidebarHover = x > Math.min(width - Config.border.minThickness, bar.implicitWidth + panels.sidebar.x) && y <= sidebarTriggerY;
                if (showSidebarHover && !screenState.sidebar)
                    screenState.sidebar = true;
            }

            // Show/hide session on drag
            if (pressed && inRightPanel(panels.sessionWrapper, dragStart.x, dragStart.y) && withinPanelHeight(panels.sessionWrapper, x, y)) {
                if (dragX < -Config.session.dragThreshold)
                    screenState.session = true;
                else if (dragX > Config.session.dragThreshold)
                    screenState.session = false;

                // Show sidebar on drag if in session area and session is nearly fully visible
                if (showSidebar && panels.session.offsetScale <= 0 && dragX < -Config.sidebar.dragThreshold)
                    screenState.sidebar = true;
            } else if (showSidebar && dragX < -Config.sidebar.dragThreshold) {
                // Show sidebar on drag if not in session area
                screenState.sidebar = true;
            }
        } else {
            const outOfSidebar = x < width - (panels.barSide === "right" ? bar.thickness : 0) - panels.sidebar.width * (1 - panels.sidebar.offsetScale); // desktop-extras-was:            const outOfSidebar = x < width - panels.sidebar.width * (1 - panels.sidebar.offsetScale);
            // Show osd on hover
            const showOsd = !rightTaken && outOfSidebar && inRightPanel(panels.osdWrapper, x, y); // desktop-extras-was:            const showOsd = outOfSidebar && inRightPanel(panels.osdWrapper, x, y);

            // Always update visibility based on hover if not in shortcut mode
            if (!osdShortcutActive) {
                screenState.osd = showOsd;
                root.panels.osd.hovered = showOsd;
            } else if (showOsd) {
                // If hovering over OSD area while in shortcut mode, transition to hover control
                osdShortcutActive = false;
                root.panels.osd.hovered = true;
            }

            // Show/hide session on drag
            if (pressed && outOfSidebar && inRightPanel(panels.sessionWrapper, dragStart.x, dragStart.y) && withinPanelHeight(panels.sessionWrapper, x, y)) {
                if (dragX < -Config.session.dragThreshold)
                    screenState.session = true;
                else if (dragX > Config.session.dragThreshold)
                    screenState.session = false;
            }

            // Show/hide sidebar on hover
            if (Config.sidebar.showOnHover && !pressed) {
                const sidebarTriggerY = Math.max(Config.sidebar.minHoverThreshold, panels.notifications.y + panels.notifications.height + insetT); // desktop-extras-was:                const sidebarTriggerY = Math.max(Config.sidebar.minHoverThreshold, panels.notifications.y + panels.notifications.height + borderThickness);
                const showSidebarHover = inRightX(x, panels.sidebar) && y <= sidebarTriggerY; // desktop-extras-was:                const showSidebarHover = x > Math.min(width - Config.border.minThickness, bar.implicitWidth + panels.sidebar.x) && y <= sidebarTriggerY;
                if (showSidebarHover && !screenState.sidebar) {
                    screenState.sidebar = true;
                } else {
                    const inSidebarArea = inRightPanel(panels.sidebar, x, y) || inRightPanel(panels.sessionWrapper, x, y);
                    if (!inSidebarArea)
                        screenState.sidebar = false;
                }
            }

            // Hide sidebar on drag
            if (pressed && inRightPanel(panels.sidebar, dragStart.x, 0) && dragX > Config.sidebar.dragThreshold)
                screenState.sidebar = false;
        }

        // Phone in the bottom-left corner
        root.panels.phone.hovered = inPhoneArea(x, y);

        // Show launcher on hover, or show/hide on drag if hover is disabled
        if (Config.launcher.showOnHover) {
            if (!screenState.launcher && inLaunch(x, y)) // desktop-extras-was:            if (!screenState.launcher && inBottomPanel(panels.launcher, x, y))
                screenState.launcher = true;
        } else if (pressed && inLaunch(dragStart.x, dragStart.y) && withinEdge(panels.launcher, panels.launcherEdge, x, y)) { // desktop-extras-was:        } else if (pressed && inBottomPanel(panels.launcher, dragStart.x, dragStart.y) && withinPanelWidth(panels.launcher, x, y)) {
            if (inward(panels.launcherEdge, dragX, dragY) > Config.launcher.dragThreshold) // desktop-extras-was:            if (dragY < -Config.launcher.dragThreshold)
                screenState.launcher = true;
            else if (inward(panels.launcherEdge, dragX, dragY) < -Config.launcher.dragThreshold) // desktop-extras-was:            else if (dragY > Config.launcher.dragThreshold)
                screenState.launcher = false;
        }

        // Show dashboard on hover
        const showDashboard = Config.dashboard.showOnHover && inDash(x, y); // desktop-extras-was:        const showDashboard = Config.dashboard.showOnHover && inTopPanel(panels.dashboard, x, y);

        // Always update visibility based on hover if not in shortcut mode
        if (!dashboardShortcutActive) {
            screenState.dashboard = showDashboard;
        } else if (showDashboard) {
            // If hovering over dashboard area while in shortcut mode, transition to hover control
            dashboardShortcutActive = false;
        }

        // Show/hide dashboard on drag (for touchscreen devices)
        if (pressed && inDash(dragStart.x, dragStart.y) && withinEdge(panels.dashboard, panels.dashEdge, x, y)) { // desktop-extras-was:        if (pressed && inTopPanel(panels.dashboard, dragStart.x, dragStart.y) && withinPanelWidth(panels.dashboard, x, y)) {
            if (inward(panels.dashEdge, dragX, dragY) > Config.dashboard.dragThreshold) // desktop-extras-was:            if (dragY > Config.dashboard.dragThreshold)
                screenState.dashboard = true;
            else if (inward(panels.dashEdge, dragX, dragY) < -Config.dashboard.dragThreshold) // desktop-extras-was:            else if (dragY < -Config.dashboard.dragThreshold)
                screenState.dashboard = false;
        }

        // Show utilities on hover
        const showUtilities = inUtil(x, y, true); // desktop-extras-was:        const showUtilities = inBottomPanel(panels.utilities, x, y, true);

        // Always update visibility based on hover if not in shortcut mode
        if (!utilitiesShortcutActive) {
            screenState.utilities = showUtilities;
        } else if (showUtilities) {
            // If hovering over utilities area while in shortcut mode, transition to hover control
            utilitiesShortcutActive = false;
        }

        // Show popouts on hover
        if (inBar(x, y, bar.thickness)) { // desktop-extras-was:        if (x < bar.implicitWidth) {
            bar.checkPopout(panels.barHoriz ? x : y); // desktop-extras-was:            bar.checkPopout(y);
        } else if ((!popouts.currentName.startsWith("traymenu") || ((popouts.current as StackView)?.depth ?? 0) <= 1) && !inLeftPanel(panels.popoutsWrapper, x, y)) {
            popouts.hasCurrent = false;
            bar.closeTray();
        }
    }

    // Monitor individual visibility changes
    Connections {
        function onLauncherChanged() {
            // If launcher is hidden, clear shortcut flags for dashboard and OSD
            if (!root.screenState.launcher) {
                root.dashboardShortcutActive = false;
                root.osdShortcutActive = false;
                root.utilitiesShortcutActive = false;

                // Also hide dashboard and OSD if they're not being hovered
                const inDashboardArea = root.inDash(root.mouseX, root.mouseY); // desktop-extras-was:                const inDashboardArea = root.inTopPanel(root.panels.dashboard, root.mouseX, root.mouseY);
                const inOsdArea = root.inRightPanel(root.panels.osdWrapper, root.mouseX, root.mouseY);

                if (!inDashboardArea) {
                    root.screenState.dashboard = false;
                }
                if (!inOsdArea) {
                    root.screenState.osd = false;
                    root.panels.osd.hovered = false;
                }
            }
        }

        function onDashboardChanged() {
            if (root.screenState.dashboard) {
                // Dashboard became visible, immediately check if this should be shortcut mode
                const inDashboardArea = root.inDash(root.mouseX, root.mouseY); // desktop-extras-was:                const inDashboardArea = root.inTopPanel(root.panels.dashboard, root.mouseX, root.mouseY);
                if (!inDashboardArea) {
                    root.dashboardShortcutActive = true;
                }
            } else {
                // Dashboard hidden, clear shortcut flag
                root.dashboardShortcutActive = false;
            }
        }

        function onOsdChanged() {
            if (root.screenState.osd) {
                // OSD became visible, immediately check if this should be shortcut mode
                const inOsdArea = root.inRightPanel(root.panels.osdWrapper, root.mouseX, root.mouseY);
                if (!inOsdArea) {
                    root.osdShortcutActive = true;
                }
            } else {
                // OSD hidden, clear shortcut flag
                root.osdShortcutActive = false;
            }
        }

        function onUtilitiesChanged() {
            if (root.screenState.utilities) {
                // Utilities became visible, immediately check if this should be shortcut mode
                const inUtilitiesArea = root.inUtil(root.mouseX, root.mouseY); // desktop-extras-was:                const inUtilitiesArea = root.inBottomPanel(root.panels.utilities, root.mouseX, root.mouseY);
                if (!inUtilitiesArea) {
                    root.utilitiesShortcutActive = true;
                }
            } else {
                // Utilities hidden, clear shortcut flag
                root.utilitiesShortcutActive = false;
            }
        }

        target: root.screenState
    }
}
