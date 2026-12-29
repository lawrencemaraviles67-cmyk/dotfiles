pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Caelestia.Config
import qs.components
import qs.services
import qs.modules.launcher.services

// A second launcher next to Caelestia's own: search, filters, favourites, running windows, and a command runner.
// Open it with:  caelestia shell launcher2 toggle   (also: open, close)
Item {
    id: root

    required property ShellScreen screen

    property bool opened
    property bool closing
    property string filter: "all"
    property int current: 0
    property string text: ""
    readonly property bool grid: ExtrasState.launcherView === "grid"
    readonly property bool fxNeeded: ExtrasState.launcherOutline !== "off" || ExtrasState.launcherZoom || ExtrasState.launcherWallGlow || ExtrasState.launcherTextGlow || ExtrasState.launcherViz || ExtrasState.launcherLyrics || ExtrasState.launcherColor === "rainbow"
    readonly property alias fx: audio
    readonly property color accent: {
        const c = ExtrasState.launcherColor;
        if (c === "secondary")
            return Colours.palette.m3secondary;
        if (c === "tertiary")
            return Colours.palette.m3tertiary;
        if (c === "custom")
            return Qt.hsla(ExtrasState.launcherHue, 0.7, 0.68, 1);
        if (c === "rainbow")
            return Qt.hsla((audio.phase * 0.07) % 1, 0.7, 0.68, 1);
        return Colours.palette.m3primary;
    }

    LauncherAudio {
        id: audio

        active: root.opened && root.fxNeeded
    }
    readonly property bool mine: Hypr.focusedMonitor?.name === screen.name
    readonly property bool commandMode: root.text.startsWith(">") || filter === "run"
    readonly property var favourites: {
        try {
            return JSON.parse(ExtrasState.favApps || "[]");
        } catch (e) {
            return [];
        }
    }
    readonly property var categories: ({
            internet: ["Network", "WebBrowser", "Email"],
            media: ["AudioVideo", "Audio", "Video", "Graphics"],
            dev: ["Development", "IDE"],
            games: ["Game"],
            system: ["System", "Settings", "Utility"]
        })

    readonly property var uses: {
        try {
            return JSON.parse(ExtrasState.appUses || "{}");
        } catch (e) {
            return {};
        }
    }

    function bump(id: string): void {
        const u = Object.assign({}, uses);
        u[id] = (u[id] ?? 0) + 1;
        ExtrasState.appUses = JSON.stringify(u);
    }

    function isFav(id: string): bool {
        return favourites.includes(id);
    }

    function toggleFav(id: string): void {
        const f = favourites.filter(x => x !== id);
        if (f.length === favourites.length)
            f.push(id);
        ExtrasState.favApps = JSON.stringify(f);
    }

    Timer {
        id: closeT

        onTriggered: root.closing = false
    }

    function open(): void {
        closing = false;
        closeT.stop();
        opened = true;
        root.text = "";
        blocked = false;
        filter = ExtrasState.launcherStart;
        current = 0;
    }

    function close(): void {
        if (!opened)
            return;
        opened = false;
        if (ExtrasState.launcherAnimOut !== "none" && ExtrasState.launcherAnim !== "none") {
            closing = true;
            closeT.interval = ExtrasState.launcherAnimMs + 120;
            closeT.restart();
        }
    }

    // opens straight on the wallpaper picker, or closes if it is already showing
    function toggleWalls(): void {
        if (opened && filter === "walls") {
            close();
            return;
        }
        open();
        if (ExtrasState.wpPicker)
            filter = "walls";
    }

    function openIfFocused(): void {
        if (mine)
            open();
    }

    function dispatch(lua: string, legacy: string): void {
        Hypr.dispatch((Hypr.usingLua ?? true) ? lua : legacy);
    }

    readonly property var items: {
        const q = root.text.startsWith(">") ? "" : root.text.trim();
        if (commandMode || filter === "walls")
            return [];
        if (filter === "running") {
            const ql = q.toLowerCase();
            return [...Hypr.toplevels.values].filter(t => !ql || `${t.title} ${t.lastIpcObject?.class ?? ""}`.toLowerCase().includes(ql)).map(t => ({
                        kind: "window",
                        win: t,
                        name: t.title || t.lastIpcObject?.class || "window",
                        sub: t.lastIpcObject?.class ?? "",
                        icon: DesktopEntries.heuristicLookup(t.lastIpcObject?.class ?? "")?.icon ?? "",
                        id: t.address
                    }));
        }
        let apps = Apps.search(q);
        if (filter === "fav")
            apps = apps.filter(a => isFav(a.id));
        else if (categories[filter])
            apps = apps.filter(a => (a.categories ?? []).some(c => categories[filter].includes(c)));
        else if (filter === "all" && !q)
            apps = [...apps].sort((a, b) => (isFav(b.id) ? 1 : 0) - (isFav(a.id) ? 1 : 0));
        // the more you launch an app, the higher it goes
        if (ExtrasState.launcherMostUsed && !q)
            apps = [...apps].sort((a, b) => (uses[b.id] ?? 0) - (uses[a.id] ?? 0) || (isFav(b.id) ? 1 : 0) - (isFav(a.id) ? 1 : 0));
        return apps.map(a => ({
                    kind: "app",
                    entry: a,
                    name: a.name,
                    sub: (ExtrasState.launcherMostUsed && uses[a.id] ? "Launched " + uses[a.id] + "x" + (a.comment ? "  ·  " : "") : "") + (a.comment ?? ""),
                    icon: a.icon ?? "",
                    id: a.id
                }));
    }

    property bool blocked: false

    // sudo, su and friends, and anything that names root. A guard against slips, not a security boundary.
    function isRoot(cmd: string): bool {
        const c = cmd.toLowerCase();
        return /(^|[\s;&|(`$=\/])(sudo|sudoedit|su|doas|pkexec|run0|gksu|gksudo|kdesu|machinectl|login)(\s|$|;|&|\|)/.test(c) || /(^|[^a-z0-9_-])root([^a-z0-9_-]|$)/.test(c) || /uid=0|--user[= ]0|\buser[= ]0\b/.test(c);
    }

    function activate(): void {
        if (commandMode) {
            const cmd = root.text.startsWith(">") ? root.text.slice(1).trim() : root.text.trim();
            if (ExtrasState.launcherBlockRoot && isRoot(cmd)) {
                blocked = true;
                return;
            }
            if (cmd)
                Quickshell.execDetached(["sh", "-c", cmd]);
            close();
            return;
        }
        const it = items[current];
        if (!it)
            return;
        if (it.kind === "window")
            dispatch(`hl.dsp.focus({ window = "address:0x${it.win.address}" })`, `focuswindow address:0x${it.win.address}`);
        else {
            bump(it.id);
            Apps.launch(it.entry);
        }
        close();
    }

    IpcHandler {
        function toggle(): void {
            root.opened ? root.close() : root.open();
        }
        function open(): void {
            root.open();
        }
        function close(): void {
            root.close();
        }
        // caelestia shell launcher2 wallpaper   (same as toggleWallpaper)
        function wallpaper(): void {
            root.toggleWalls();
        }
        function toggleWallpaper(): void {
            root.toggleWalls();
        }
        // caelestia shell launcher2 external toggle: runs the launcher as its own quickshell process
        function external(action: string): void {
            Quickshell.execDetached(["sh", Quickshell.env("HOME") + "/.config/quickshell/launcher2/toggle.sh", action || "toggle"]);
        }

        enabled: root.mine
        target: "launcher2"
    }

    Component.onCompleted: Qt.callLater(() => Apps)

    LazyLoader {
        active: root.opened || root.closing

        PanelWindow {
            id: win

            screen: root.screen
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "caelestia-launcher2"
            WlrLayershell.keyboardFocus: root.opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            mask: root.opened ? null : emptyMask

            Region {
                id: emptyMask
            }

            anchors.top: true
            anchors.bottom: true
            anchors.left: true
            anchors.right: true

            // a still of what is behind the launcher, taken the moment it opens (before anything of ours is drawn)
            ScreencopyView {
                id: shot

                anchors.fill: parent
                opacity: 0
                live: false
                captureSource: ExtrasState.launcherGlass && ExtrasState.launcherGlassSource === "screen" ? win.screen : null
            }

            // if the still didn't arrive by itself, ask for it
            Timer {
                interval: 250
                running: shot.captureSource !== null
                onTriggered: if (!shot.hasContent)
                    shot.captureFrame()
            }

            ShaderEffectSource {
                id: screenTex

                sourceItem: shot
                live: true
                visible: false
                width: parent.width
                height: parent.height
            }

            Item {
                id: backdrop

                anchors.fill: parent
                opacity: ExtrasState.launcherGlass && ExtrasState.launcherGlassSource === "screen" && !shot.hasContent ? 0 : card.pp

                Image {
                    id: wall

                    anchors.fill: parent
                    visible: false
                    asynchronous: true
                    fillMode: Image.PreserveAspectCrop
                    source: {
                        const p = Wallpapers.current;
                        return p.startsWith("/") ? "file://" + p.split("/").map(encodeURIComponent).join("/") : p;
                    }
                }

                ShaderEffectSource {
                    id: wallTex

                    sourceItem: wall
                    live: true
                    visible: false
                    width: backdrop.width
                    height: backdrop.height
                }

                MultiEffect {
                    anchors.fill: parent
                    source: wall
                    visible: ExtrasState.launcherWall && wall.status === Image.Ready
                    scale: 1 + (ExtrasState.launcherZoom ? (ExtrasState.launcherZoomBeat ? audio.beat : Math.min(1, audio.bass * ExtrasState.launcherZoomSens)) * ExtrasState.launcherZoomAmt : 0)
                    blurEnabled: ExtrasState.launcherWallBlur > 0.01
                    blur: ExtrasState.launcherWallBlur
                    blurMax: 48
                    brightness: -ExtrasState.launcherWallDim + (ExtrasState.launcherWallGlow ? audio.bass * 0.35 : 0)
                    saturation: ExtrasState.launcherWallGlow ? audio.bass * 0.5 : 0
                }

                Rectangle {
                    anchors.fill: parent
                    color: ExtrasState.launcherNoShadow ? "transparent" : Qt.rgba(0, 0, 0, ExtrasState.launcherWall ? 0.12 : 0.32)
                }

                // the wallpaper glows with the beat
                Rectangle {
                    anchors.fill: parent
                    visible: ExtrasState.launcherWallGlow
                    opacity: audio.bass * 0.5
                    gradient: Gradient {
                        GradientStop { position: 0; color: Qt.alpha(root.accent, 0.0) }
                        GradientStop { position: 1; color: Qt.alpha(root.accent, 0.55) }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.close()
                }

                HoverHandler {
                    id: cursor
                }
            }

            Rectangle {
                id: card

                readonly property string pos: ExtrasState.launcherPos
                width: Math.min(ExtrasState.launcherWidth, parent.width - 40)
                height: Math.min(parent.height - 80, 560)
                x: pos === "left" ? 40 : pos === "right" ? parent.width - width - 40 : (parent.width - width) / 2
                y: pos === "top" ? 60 : pos === "bottom" ? parent.height - height - 60 : (parent.height - height) / 2
                readonly property real tiltX: ExtrasState.launcher3d ? Math.max(-1, Math.min(1, (cursor.point.position.x - (x + width / 2)) / (parent.width / 2))) : 0
                readonly property real tiltY: ExtrasState.launcher3d ? Math.max(-1, Math.min(1, (cursor.point.position.y - (y + height / 2)) / (parent.height / 2))) : 0
                radius: ExtrasState.launcherRadius
                readonly property bool glassOn: glass.visible && glass.status !== ShaderEffect.Error
                color: glassOn ? "transparent" : Qt.alpha(Colours.palette.m3surfaceContainer, ExtrasState.launcherOpacity)
                border.width: 1
                border.color: glassOn ? Qt.rgba(1, 1, 1, 0.3) : Qt.alpha(root.accent, 0.35)
                transform: [
                    Translate {
                        x: card.kind === "glitch" ? card.jx : card.kind === "slide" && (card.pos === "left" || card.pos === "right") ? (card.pos === "left" ? -1 : 1) * (1 - card.prog) * 120 : 0
                        y: card.kind === "slide" && card.pos !== "left" && card.pos !== "right" ? (card.pos === "top" ? -1 : 1) * (1 - card.prog) * 110 : 0
                    },
                    Scale {
                        origin.x: card.width / 2
                        origin.y: card.height / 2
                        xScale: card.kind === "collapse" ? 0.55 + 0.45 * card.prog : card.kind === "fluid" ? 1 + 0.1 * Math.sin(card.prog * Math.PI * 3) * (1 - card.pp) : 1
                        yScale: card.kind === "collapse" ? Math.max(0.02, card.prog) : card.kind === "fluid" ? 1 - 0.1 * Math.sin(card.prog * Math.PI * 3) * (1 - card.pp) : 1
                    },
                    Rotation {
                        origin.x: card.width / 2
                        origin.y: card.height / 2
                        axis { x: 0; y: 1; z: 0 }
                        angle: card.tiltX * ExtrasState.launcher3dTilt

                        Behavior on angle {
                            NumberAnimation { duration: 140 }
                        }
                    },
                    Rotation {
                        origin.x: card.width / 2
                        origin.y: card.height / 2
                        axis { x: 1; y: 0; z: 0 }
                        angle: -card.tiltY * ExtrasState.launcher3dTilt

                        Behavior on angle {
                            NumberAnimation { duration: 140 }
                        }
                    }
                ]
                // ----- open animation
                property real prog: 0
                property real jx: 0
                property bool flick: false
                readonly property string kind: root.opened || ExtrasState.launcherAnimOut === "same" ? ExtrasState.launcherAnim : ExtrasState.launcherAnimOut
                readonly property real pp: Math.max(0, Math.min(1, prog))
                scale: kind === "fluid" ? 0.55 + 0.45 * prog : kind === "popin" ? 0.7 + 0.3 * prog : kind === "explode" ? 1.5 - 0.5 * prog : kind === "fade" ? 0.97 + 0.03 * pp : 1
                opacity: kind === "fluid" ? Math.min(1, pp * 3) : kind === "glitch" ? (pp < 0.6 && flick ? 0.25 : Math.min(1, pp * 3)) : kind === "collapse" ? Math.min(1, pp * 4) : kind === "popin" ? Math.min(1, pp * 2.5) : pp
                Component.onCompleted: {
                    if (kind === "none")
                        prog = 1;
                    else
                        openAnim.start();
                    field.forceActiveFocus();
                }

                Connections {
                    function onOpenedChanged(): void {
                        if (root.opened) {
                            closeAnim.stop();
                            card.prog = 0;
                            if (card.kind === "none")
                                card.prog = 1;
                            else
                                openAnim.restart();
                            field.forceActiveFocus();
                        } else {
                            openAnim.stop();
                            if (card.kind === "none")
                                card.prog = 0;
                            else
                                closeAnim.restart();
                        }
                    }

                    target: root
                }

                NumberAnimation {
                    id: closeAnim

                    target: card
                    property: "prog"
                    to: 0
                    duration: ExtrasState.launcherAnimMs
                    easing.type: card.kind === "popin" ? Easing.InBack : card.kind === "fluid" ? Easing.InOutCubic : Easing.InCubic
                }

                NumberAnimation {
                    id: openAnim

                    target: card
                    property: "prog"
                    from: 0
                    to: 1
                    duration: ExtrasState.launcherAnimMs
                    easing.type: card.kind === "fluid" ? Easing.OutElastic : card.kind === "popin" ? Easing.OutBack : card.kind === "explode" ? Easing.OutCubic : card.kind === "collapse" ? Easing.OutElastic : card.kind === "slide" ? Easing.OutQuint : Easing.OutCubic
                    easing.overshoot: 1.6
                    easing.amplitude: card.kind === "fluid" ? 0.9 : 1
                    easing.period: card.kind === "fluid" ? 0.5 : 0.3
                }

                Timer {
                    interval: 45
                    repeat: true
                    running: card.kind === "glitch" && card.prog < 1
                    onTriggered: {
                        card.jx = (Math.random() - 0.5) * 60 * (1 - card.pp);
                        card.flick = Math.random() < 0.5;
                        strip1.y = Math.random() * card.height;
                        strip1.height = 4 + Math.random() * 26;
                        strip2.y = Math.random() * card.height;
                        strip2.height = 4 + Math.random() * 18;
                    }
                }

                Rectangle {
                    id: strip1

                    visible: card.kind === "glitch" && card.prog < 1
                    width: parent.width
                    color: Qt.alpha(Colours.palette.m3primary, 0.45)
                    x: card.jx
                    z: 50
                }
                Rectangle {
                    id: strip2

                    visible: card.kind === "glitch" && card.prog < 1
                    width: parent.width
                    color: Qt.alpha(Colours.palette.m3tertiary, 0.45)
                    x: -card.jx
                    z: 50
                }

                // explode: a ring that bursts outwards
                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width
                    height: parent.height
                    radius: card.radius
                    color: "transparent"
                    border.width: 3
                    border.color: root.accent
                    visible: card.kind === "explode" && card.prog < 1
                    scale: 1 + card.pp * 0.6
                    opacity: 1 - card.pp
                    z: 50
                }

                MouseArea {
                    anchors.fill: parent
                }

                // liquid glass: the wallpaper bent and frosted through the card
                ShaderEffect {
                    id: glass

                    anchors.fill: parent
                    readonly property bool useScreen: ExtrasState.launcherGlassSource === "screen"
                    visible: ExtrasState.launcherGlass && (useScreen ? shot.hasContent : wall.status === Image.Ready)
                    property variant src: useScreen ? screenTex : wallTex
                    property real radius: card.radius
                    property real refraction: ExtrasState.launcherGlassRefract
                    property real frost: ExtrasState.launcherGlassFrost
                    property real tint: ExtrasState.launcherGlassTint
                    property real bass: audio.bass
                    property vector2d size: Qt.vector2d(width, height)
                    property vector2d off: Qt.vector2d(card.x, card.y)
                    property vector2d win: Qt.vector2d(backdrop.width, backdrop.height)
                    property vector2d light: Qt.vector2d(-0.6 - card.tiltX * 0.6, -0.8 - card.tiltY * 0.6)
                    property color tintCol: Colours.palette.m3surfaceContainer
                    fragmentShader: Qt.resolvedUrl("glass.frag.qsb")
                }

                LauncherDraw {
                    anchors.fill: parent
                    card: card
                    fx: audio
                }

                // light that follows the cursor in 3D mode
                Rectangle {
                    anchors.fill: parent
                    radius: card.radius
                    visible: ExtrasState.launcher3d
                    opacity: 0.12
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: Math.max(0, Math.min(1, 0.5 + card.tiltX * 0.5 - 0.3)); color: "transparent" }
                        GradientStop { position: Math.max(0.01, Math.min(1, 0.5 + card.tiltX * 0.5)); color: "white" }
                        GradientStop { position: Math.max(0.02, Math.min(1, 0.5 + card.tiltX * 0.5 + 0.3)); color: "transparent" }
                    }
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 12
                    clip: true

                    // Search bar
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 52
                        radius: 26
                        color: Qt.alpha(Colours.palette.m3surfaceContainerHigh, ExtrasState.launcherSearchOp)

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 18
                            anchors.rightMargin: 18
                            spacing: 12

                            MaterialIcon {
                                text: root.commandMode ? "terminal" : "search"
                                color: root.accent
                                fontStyle: Tokens.font.icon.size(18).build()
                            }

                            TextInput {
                                id: field

                                Layout.fillWidth: true
                                color: Colours.palette.m3onSurface
                                font.pointSize: 14
                                selectionColor: Colours.palette.m3primary
                                clip: true
                                onTextChanged: {
                                    root.text = text;
                                    root.blocked = false;
                                    root.current = 0;
                                }
                                Keys.onEscapePressed: root.close()
                                Keys.onReturnPressed: root.filter === "walls" ? pickerLoader.item?.activate() : root.activate()
                                Keys.onEnterPressed: root.filter === "walls" ? pickerLoader.item?.activate() : root.activate()
                                Keys.onDownPressed: root.filter === "walls" ? pickerLoader.item?.move(0, 1) : root.current = (ExtrasState.launcherWrap && root.current >= root.items.length - 1) ? 0 : Math.min(root.items.length - 1, root.current + (root.grid ? list.cols : 1))
                                Keys.onUpPressed: root.filter === "walls" ? pickerLoader.item?.move(0, -1) : root.current = Math.max(0, root.current - (root.grid ? list.cols : 1))
                                Keys.onLeftPressed: e => root.filter === "walls" ? pickerLoader.item?.move(-1, 0) : root.grid ? root.current = Math.max(0, root.current - 1) : (e.accepted = false)
                                Keys.onRightPressed: e => root.filter === "walls" ? pickerLoader.item?.move(1, 0) : root.grid ? root.current = Math.min(root.items.length - 1, root.current + 1) : (e.accepted = false)

                                Text {
                                    visible: !root.text
                                    anchors.fill: parent
                                    verticalAlignment: Text.AlignVCenter
                                    color: Colours.palette.m3onSurfaceVariant
                                    font: field.font
                                    text: root.filter === "walls" ? "Search wallpapers" : root.filter === "running" ? "Search windows" : root.filter === "run" ? "Run a command" : "Search apps  (start with > to run a command)"
                                }
                            }
                        }
                    }

                    // Filters
                    Flickable {
                        Layout.fillWidth: true
                        visible: ExtrasState.launcherChips
                        implicitHeight: 36
                        contentWidth: chips.implicitWidth
                        clip: true
                        flickableDirection: Flickable.HorizontalFlick
                        boundsBehavior: Flickable.StopAtBounds

                        Row {
                            id: chips

                            spacing: 8

                            Repeater {
                                model: {
                                    const b = ExtrasState.launcherCats ? [["all", "All", "apps"], ["fav", "Favourites", "star"], ["running", "Running", "window"], ["run", "Run", "terminal"], ["internet", "Internet", "language"], ["media", "Media", "movie"], ["dev", "Develop", "code"], ["games", "Games", "sports_esports"], ["system", "System", "settings"]] : [["all", "All", "apps"], ["fav", "Favourites", "star"], ["running", "Running", "window"], ["run", "Run", "terminal"]];
                                    if (ExtrasState.wpPicker)
                                        b.splice(4, 0, ["walls", "Wallpapers", "wallpaper"]);
                                    return b;
                                }

                                Rectangle {
                                    id: chip

                                    required property var modelData
                                    readonly property bool on: root.filter === modelData[0]

                                    implicitHeight: 34
                                    implicitWidth: chipRow.implicitWidth + 26
                                    radius: 17
                                    color: on ? Qt.alpha(root.accent, 0.28) : "transparent"
                                    border.width: on ? 0 : 1
                                    border.color: Colours.palette.m3outlineVariant

                                    Row {
                                        id: chipRow

                                        anchors.centerIn: parent
                                        spacing: 6

                                        MaterialIcon {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: chip.modelData[2]
                                            fontStyle: Tokens.font.icon.size(13).build()
                                            color: chip.on ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurfaceVariant
                                        }

                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: chip.modelData[1]
                                            font.pointSize: 10
                                            color: chip.on ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurfaceVariant
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            root.filter = chip.modelData[0];
                                            root.current = 0;
                                            field.forceActiveFocus();
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Results
                    Loader {
                        id: pickerLoader

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        active: ExtrasState.wpPicker && root.filter === "walls"
                        visible: active

                        sourceComponent: WallPicker {
                            query: root.text
                            accent: root.accent
                            onApplied: root.close()
                        }
                    }

                    GridView {
                        id: list

                        visible: root.filter !== "walls"

                        readonly property real cellMin: root.grid ? ExtrasState.launcherIcon * 2.1 + 20 : width
                        readonly property int cols: root.grid ? Math.max(1, Math.floor(width / cellMin)) : 1

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        cellWidth: width / cols
                        cellHeight: root.grid ? ExtrasState.launcherIcon * 1.7 + 62 : Math.max(60, ExtrasState.launcherIcon + 24)
                        model: root.items
                        currentIndex: root.current
                        boundsBehavior: Flickable.StopAtBounds
                        onCurrentIndexChanged: positionViewAtIndex(currentIndex, GridView.Contain)
                        highlightFollowsCurrentItem: true
                        highlightMoveDuration: ExtrasState.launcherSelAnim ? ExtrasState.launcherSelMs : 0
                        highlight: Rectangle {
                            visible: ExtrasState.launcherSelAnim && root.filter !== "walls"
                            radius: 18
                            color: Qt.alpha(root.accent, 0.24)
                            border.width: 1
                            border.color: Qt.alpha(root.accent, 0.5)
                            width: list.cellWidth - 4
                            height: list.cellHeight - 4
                        }
                        layer.enabled: ExtrasState.launcherTextGlow
                        layer.effect: MultiEffect {
                            shadowEnabled: true
                            shadowColor: root.accent
                            shadowBlur: 0.5 + audio.bass * 0.5
                            shadowOpacity: 0.3 + audio.bass * 0.7
                            shadowScale: 1 + audio.bass * 0.04
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: root.commandMode || list.count === 0
                            horizontalAlignment: Text.AlignHCenter
                            color: Colours.palette.m3onSurfaceVariant
                            font.pointSize: 12
                            text: root.blocked ? "Blocked: sudo, su and root commands aren't allowed here" : root.commandMode ? (root.text.replace(/^>/, "").trim() ? "Press Enter to run  " + root.text.replace(/^>/, "").trim() : "Type a command, then press Enter") : root.filter === "fav" ? "No favourites yet. Star an app to add it." : "Nothing found"
                        }

                        delegate: Item {
                            id: cell

                            required property var modelData
                            required property int index
                            readonly property bool sel: index === root.current

                            width: list.cellWidth
                            height: list.cellHeight

                            Rectangle {
                                id: row

                                property alias modelData: cell.modelData
                                readonly property bool sel: cell.sel

                                anchors.fill: parent
                                anchors.margins: 2
                                radius: 18
                                color: sel && !ExtrasState.launcherSelAnim ? Qt.alpha(root.accent, 0.24) : "transparent"
                                border.width: sel && !ExtrasState.launcherSelAnim ? 1 : 0
                                border.color: Qt.alpha(root.accent, 0.5)

                                MouseArea {
                                    id: ma

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    property real lx: -1
                                    property real ly: -1
                                    onPositionChanged: m => {
                                        if (Math.abs(m.x - lx) + Math.abs(m.y - ly) > 2 && lx >= 0)
                                            root.current = cell.index;
                                        lx = m.x;
                                        ly = m.y;
                                    }
                                    onExited: lx = -1
                                    onClicked: root.activate()
                                }

                                // magnified when the cursor is on it
                                readonly property real mag: ma.containsMouse || sel ? ExtrasState.launcherMagnify : 1
                                readonly property real isz: ExtrasState.launcherIcon

                                Image {
                                    id: icon

                                    x: root.grid ? (row.width - width) / 2 : 12 + (Math.max(1, ExtrasState.launcherMagnify) * row.isz - row.isz) / 2
                                    y: root.grid ? 10 + (ExtrasState.launcherMagnify * row.isz - row.isz) / 2 : (row.height - height) / 2
                                    width: row.isz
                                    height: row.isz
                                    sourceSize: Qt.size(row.isz * 2, row.isz * 2)
                                    asynchronous: true
                                    scale: row.mag
                                    transformOrigin: Item.Center
                                    z: 5
                                    source: Quickshell.iconPath(row.modelData.icon, "image-missing")
                                    layer.enabled: ExtrasState.launcherRecolor
                                    layer.effect: MultiEffect {
                                        colorization: ExtrasState.iconRecolorAmt
                                        colorizationColor: ExtrasState.iconRecolorMode === "secondary" ? Colours.palette.m3secondary : ExtrasState.iconRecolorMode === "tertiary" ? Colours.palette.m3tertiary : ExtrasState.iconRecolorMode === "text" ? Colours.palette.m3onSurface : Colours.palette.m3primary
                                        brightness: 0.05
                                    }

                                    Behavior on scale {
                                        NumberAnimation { duration: 170; easing.type: Easing.OutBack; easing.overshoot: 2 }
                                    }
                                }

                                Column {
                                    anchors.verticalCenter: root.grid ? undefined : parent.verticalCenter
                                    x: root.grid ? 6 : 12 + row.isz * Math.max(1, ExtrasState.launcherMagnify) + 14
                                    y: root.grid ? 10 + row.isz * ExtrasState.launcherMagnify + 6 : 0

                                    Text {
                                        width: root.grid ? row.width - 12 : row.width - row.isz * Math.max(1, ExtrasState.launcherMagnify) - 80
                                        horizontalAlignment: root.grid ? Text.AlignHCenter : Text.AlignLeft
                                        elide: Text.ElideRight
                                        text: row.modelData.name
                                        font.pointSize: root.grid ? 10 : 12
                                        font.weight: Font.Medium
                                        color: Colours.palette.m3onSurface
                                    }

                                    Text {
                                        width: root.grid ? row.width - 12 : row.width - row.isz * Math.max(1, ExtrasState.launcherMagnify) - 80
                                        visible: !root.grid && text !== ""
                                        elide: Text.ElideRight
                                        text: row.modelData.sub
                                        font.pointSize: 9
                                        color: Colours.palette.m3onSurfaceVariant
                                    }
                                }

                                MaterialIcon {
                                    visible: row.modelData.kind === "app"
                                    anchors.right: parent.right
                                    anchors.rightMargin: root.grid ? 8 : 16
                                    anchors.top: root.grid ? parent.top : undefined
                                    anchors.topMargin: 8
                                    anchors.verticalCenter: root.grid ? undefined : parent.verticalCenter
                                    text: "star"
                                    fontStyle: Tokens.font.icon.size(root.grid ? 14 : 18).build()
                                    color: root.isFav(row.modelData.id) ? root.accent : Colours.palette.m3outline

                                    MouseArea {
                                        anchors.fill: parent
                                        anchors.margins: -8
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.toggleFav(row.modelData.id)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
