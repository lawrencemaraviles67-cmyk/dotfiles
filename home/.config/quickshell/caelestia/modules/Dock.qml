pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Caelestia.Config
import qs.components
import qs.services
import qs.modules.launcher

// A dock with rounded corners, pinned and running apps, an outline that moves with the music, and icons you can recolour.
// qs ipc call dock toggle / show / hide
Scope {
    id: root

    readonly property bool on: ExtrasState.dock && !ExtrasState.ultraPerf
    property bool forced: false
    readonly property string pos: ExtrasState.dockPos
    readonly property bool horiz: pos === "bottom" || pos === "top"
    readonly property real isz: ExtrasState.dockIcon
    readonly property real cell: isz + 14
    readonly property var pinned: ExtrasState.dockApps.split(",").map(s => s.trim()).filter(s => s)

    function pin(id: string): void {
        const l = pinned.slice();
        const i = l.findIndex(x => x.toLowerCase() === id.toLowerCase());
        if (i >= 0)
            l.splice(i, 1);
        else
            l.push(id);
        ExtrasState.dockApps = l.join(",");
    }

    function dispatch(lua: string, legacy: string): void {
        Hypr.dispatch((Hypr.usingLua ?? true) ? lua : legacy);
    }

    readonly property var items: {
        const tl = [...Hypr.toplevels.values];
        const cls = t => (t.lastIpcObject?.class ?? "").toLowerCase();
        const used = new Set();
        const out = [];
        for (const id of pinned) {
            const e = DesktopEntries.heuristicLookup(id);
            const keys = [id.toLowerCase(), (e?.id ?? "").toLowerCase(), (e?.startupClass ?? "").toLowerCase()].filter(k => k);
            const wins = tl.filter(t => keys.includes(cls(t)));
            wins.forEach(w => used.add(w));
            out.push({key: id, name: e?.name ?? id, icon: e?.icon ?? id, entry: e, wins: wins, pinned: true});
        }
        if (ExtrasState.dockRunning) {
            const groups = {};
            for (const t of tl) {
                if (used.has(t))
                    continue;
                const c = cls(t);
                if (!c)
                    continue;
                (groups[c] = groups[c] ?? []).push(t);
            }
            for (const c of Object.keys(groups)) {
                const e = DesktopEntries.heuristicLookup(c);
                out.push({key: c, name: e?.name ?? c, icon: e?.icon ?? c, entry: e, wins: groups[c], pinned: false});
            }
        }
        return out;
    }

    function activate(it: var, fresh: bool): void {
        if (it.wins.length && !fresh) {
            const act = Hyprland.activeToplevel?.address;
            const i = it.wins.findIndex(w => w.address === act);
            const w = it.wins[(i + 1) % it.wins.length];
            dispatch(`hl.dsp.focus({ window = "address:0x${w.address}" })`, `focuswindow address:0x${w.address}`);
        } else if (it.entry) {
            it.entry.execute();
        }
    }

    // how strongly an icon magnifies (0 to 1) when it is f of the way into the magnify radius (1 = right under the cursor)
    function magShape(f: real): real {
        if (f <= 0)
            return 0;
        if (f >= 1)
            return 1;
        switch (ExtrasState.dockMagStyle) {
        case "sine":
            return -(Math.cos(Math.PI * f) - 1) / 2;
        case "expo":
            return f <= 0 ? 0 : Math.pow(2, 10 * f - 10);
        case "ease":
            return f < 0.5 ? 4 * f * f * f : 1 - Math.pow(-2 * f + 2, 3) / 2;
        case "elastic":
            return Math.pow(2, -10 * f) * Math.sin((f * 10 - 0.75) * (2 * Math.PI / 3)) + 1;
        case "custom": {
            const c = (ExtrasState.dockMagCurve || "0.25,0.1,0.25,1").split(",").map(Number);
            const x1 = c[0] ?? 0.25, y1 = c[1] ?? 0.1, x2 = c[2] ?? 0.25, y2 = c[3] ?? 1;
            const bx = u => 3 * (1 - u) * (1 - u) * u * x1 + 3 * (1 - u) * u * u * x2 + u * u * u;
            const by = u => 3 * (1 - u) * (1 - u) * u * y1 + 3 * (1 - u) * u * u * y2 + u * u * u;
            let lo = 0, hi = 1;
            for (let i = 0; i < 20; i++) {
                const mid = (lo + hi) / 2;
                if (bx(mid) < f)
                    lo = mid;
                else
                    hi = mid;
            }
            return by((lo + hi) / 2);
        }
        }
        return f;
    }

    IpcHandler {
        function toggle(): void {
            root.forced = !root.forced;
            ExtrasState.dock = true;
        }
        function show(): void {
            ExtrasState.dock = true;
        }
        function hide(): void {
            ExtrasState.dock = false;
        }

        target: "dock"
    }

    LauncherAudio {
        id: audio

        active: root.on && (ExtrasState.dockOutline !== "off" || ExtrasState.dockGlow)
    }

    // keeps room for the dock so windows do not sit under it
    Variants {
        model: root.on && ExtrasState.dockReserve && !ExtrasState.dockAutoHide ? Quickshell.screens : []

        PanelWindow {
            required property var modelData

            screen: modelData
            color: "transparent"
            mask: Region {}
            exclusionMode: ExclusionMode.Normal
            exclusiveZone: root.cell + 20 + ExtrasState.dockMargin
            implicitWidth: root.horiz ? 0 : root.cell + 20 + ExtrasState.dockMargin
            implicitHeight: root.horiz ? root.cell + 20 + ExtrasState.dockMargin : 0
            WlrLayershell.namespace: "caelestia-dock-space"

            anchors {
                bottom: root.pos === "bottom" || root.pos === "left" || root.pos === "right"
                top: root.pos === "top" || root.pos === "left" || root.pos === "right"
                left: root.pos === "left" || root.pos === "top" || root.pos === "bottom"
                right: root.pos === "right" || root.pos === "top" || root.pos === "bottom"
            }
        }
    }

    Variants {
        model: root.on ? Quickshell.screens : []

        PanelWindow {
            id: win

            required property var modelData

            screen: modelData
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: ExtrasState.dockAbove ? WlrLayer.Top : WlrLayer.Bottom
            WlrLayershell.namespace: "caelestia-dock"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region {
                item: pill
                Region {
                    item: edge
                }
            }

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            readonly property bool shown: !ExtrasState.dockAutoHide || hov.hovered || edgeHov.hovered || keep.running || root.forced

            // the strip you point at to bring the dock back
            Item {
                id: edge

                width: root.horiz ? Math.max(pill.width, 200) : 6
                height: root.horiz ? 6 : Math.max(pill.height, 200)
                x: root.pos === "left" ? 0 : root.pos === "right" ? win.width - 6 : (win.width - width) / 2
                y: root.pos === "top" ? 0 : root.pos === "bottom" ? win.height - 6 : (win.height - height) / 2

                HoverHandler {
                    id: edgeHov
                }
            }

            Timer {
                id: keep

                interval: ExtrasState.dockHideMs
            }

            Connections {
                function onHoveredChanged(): void {
                    if (!hov.hovered)
                        keep.restart();
                }

                target: hov
            }

            RectangularShadow {
                readonly property real lvl: Math.min(1, audio.bass * 0.9 + audio.mid * 0.6 + audio.beat * 0.4)

                visible: ExtrasState.dockGlow && pill.vis > 0.02
                x: pill.x
                y: pill.y
                width: pill.width
                height: pill.height
                radius: pill.radius
                blur: 14 + ExtrasState.dockGlowStr * 46 * (0.35 + lvl)
                spread: ExtrasState.dockGlowStr * 10 * lvl
                color: Qt.alpha(Colours.palette.m3primary, Math.min(1, ExtrasState.dockGlowInt * (0.25 + lvl * 1.1)))
            }

            Rectangle {
                id: pill

                readonly property real slide: win.shown ? 0 : -1
                property real vis: win.shown ? 1 : 0

                width: root.horiz ? row.implicitWidth + 20 : root.cell + 20
                height: root.horiz ? root.cell + 20 : row.implicitHeight + 20
                radius: Math.min(ExtrasState.dockRadius, Math.min(width, height) / 2)
                color: Qt.alpha(Colours.palette.m3surfaceContainer, ExtrasState.dockOpacity)
                border.width: ExtrasState.dockBorder ? 1 : 0
                border.color: Qt.alpha(Colours.palette.m3outlineVariant, 0.8)
                x: root.pos === "left" ? ExtrasState.dockMargin - (1 - vis) * (width + ExtrasState.dockMargin - 6) : root.pos === "right" ? win.width - width - ExtrasState.dockMargin + (1 - vis) * (width + ExtrasState.dockMargin - 6) : (win.width - width) / 2
                y: root.pos === "top" ? ExtrasState.dockMargin - (1 - vis) * (height + ExtrasState.dockMargin - 6) : root.pos === "bottom" ? win.height - height - ExtrasState.dockMargin + (1 - vis) * (height + ExtrasState.dockMargin - 6) : (win.height - height) / 2

                Behavior on vis {
                    NumberAnimation { duration: 360; easing.type: Easing.OutCubic }
                }
                Behavior on width {
                    NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
                }
                Behavior on height {
                    NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
                }

                HoverHandler {
                    id: hov

                    // far away when the cursor is not on the dock, so nothing magnifies
                    readonly property real cursorAxis: hovered ? (root.horiz ? point.position.x : point.position.y) : -100000
                }

                LauncherDraw {
                    anchors.fill: parent
                    card: pill
                    fx: audio
                    styleOverride: ExtrasState.dockOutline
                    thickOverride: ExtrasState.dockOutlineSize
                    inside: false
                }

                Grid {
                    id: row

                    anchors.centerIn: parent
                    columns: root.horiz ? 1000 : 1
                    spacing: ExtrasState.dockSpacing

                    Repeater {
                        model: root.items

                        Item {
                            id: cellItem

                            required property var modelData
                            readonly property bool open: modelData.wins.length > 0
                            readonly property bool focused: modelData.wins.some(w => w.address === Hyprland.activeToplevel?.address)

                            width: root.cell
                            height: root.cell
                            // where this icon's middle is along the dock, in the same units as the cursor
                            readonly property real axisC: root.horiz ? row.x + x + width / 2 : row.y + y + height / 2

                            Image {
                                id: ico

                                anchors.centerIn: parent
                                width: root.isz
                                height: root.isz
                                sourceSize: Qt.size(root.isz * 2, root.isz * 2)
                                asynchronous: true
                                source: Quickshell.iconPath(cellItem.modelData.icon, "image-missing")
                                scale: 1 + (ExtrasState.dockMagnify - 1) * root.magShape(1 - Math.abs(cellItem.axisC - hov.cursorAxis) / Math.max(20, ExtrasState.dockMagRadius))
                                transformOrigin: root.pos === "bottom" ? Item.Bottom : root.pos === "top" ? Item.Top : root.pos === "left" ? Item.Left : Item.Right
                                layer.enabled: ExtrasState.dockRecolor
                                layer.effect: MultiEffect {
                                    colorization: ExtrasState.iconRecolorAmt
                                    colorizationColor: ExtrasState.iconRecolorMode === "secondary" ? Colours.palette.m3secondary : ExtrasState.iconRecolorMode === "tertiary" ? Colours.palette.m3tertiary : ExtrasState.iconRecolorMode === "text" ? Colours.palette.m3onSurface : Colours.palette.m3primary
                                    brightness: 0.05
                                }

                                Behavior on scale {
                                    NumberAnimation { duration: 70 }
                                }
                            }

                            // an app that is running gets a dot, the one you are in gets a longer one
                            Rectangle {
                                visible: cellItem.open
                                width: cellItem.focused ? 16 : 5
                                height: 5
                                radius: 2.5
                                color: Colours.palette.m3primary
                                x: root.horiz ? (parent.width - width) / 2 : root.pos === "left" ? 1 : parent.width - width - 1
                                y: root.horiz ? (root.pos === "bottom" ? parent.height - 6 : 1) : (parent.height - height) / 2

                                Behavior on width {
                                    NumberAnimation { duration: 180 }
                                }
                            }

                            MouseArea {
                                id: ma

                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: m => {
                                    if (m.button === Qt.RightButton)
                                        root.pin(cellItem.modelData.key);
                                    else
                                        root.activate(cellItem.modelData, m.button === Qt.MiddleButton);
                                }
                            }

                            Rectangle {
                                visible: ma.containsMouse
                                z: 20
                                width: tip.implicitWidth + 18
                                height: tip.implicitHeight + 10
                                radius: height / 2
                                color: Colours.palette.m3inverseSurface
                                x: root.horiz ? (parent.width - width) / 2 : root.pos === "left" ? parent.width + 12 : -width - 12
                                y: root.horiz ? (root.pos === "bottom" ? -height - 16 : parent.height + 16) : (parent.height - height) / 2

                                Text {
                                    id: tip

                                    anchors.centerIn: parent
                                    text: cellItem.modelData.name + (cellItem.modelData.pinned ? "" : "   (right click to pin)")
                                    color: Colours.palette.m3inverseOnSurface
                                    font.pixelSize: 12
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
