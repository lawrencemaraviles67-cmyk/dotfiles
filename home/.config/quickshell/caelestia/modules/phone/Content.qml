pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Services.UPower
import Quickshell.Wayland
import Quickshell.Widgets
import Caelestia
import Caelestia.Config
import Caelestia.Services
import qs.components
import qs.components.controls
import qs.components.effects
import qs.services
import qs.utils
import qs.modules.nexus
import qs.modules.launcher.services

Item {
    id: root

    required property Item wrapper

    // Swipe-down dashboard: 0 = home screen, 1 = fully pulled down
    property real shade: 0
    property bool swiping
    property bool recents
    property bool webcam
    property bool bluetooth
    property bool wifi
    property bool calc

    // An app running inside the phone's screen
    readonly property var app: wrapper.currentApp
    readonly property bool appOpen: app !== null && !recents && !webcam && !bluetooth && !wifi && !calc && !locked && shade === 0
    property bool appKeys // keyboard asked for by hand
    property bool keysDismissed
    readonly property bool appWantsKeys: appView.item?.wantsKeyboard ?? false

    onAppChanged: appKeys = false
    onRecentsChanged: if (recents) {
        appKeys = false;
        forceActiveFocus(); // leaving the text field slides the keyboard away
    }
    onAppWantsKeysChanged: appWantsKeys ? undismiss.stop() : undismiss.restart() // desktop-extras-was:    onAppWantsKeysChanged: keysDismissed = false
// >>> desktop-extras

    Timer {
        id: undismiss

        interval: 600
        onTriggered: root.keysDismissed = false
    }
// <<< desktop-extras

    Connections {
        function onAppOpened(): void {
            root.shade = 0;
            root.recents = false;
            root.webcam = false;
            root.bluetooth = false;
            root.wifi = false;
            root.calc = false;
        }

        target: root.wrapper
    }

    function openCalc(): void {
        wrapper.pinned = true;
        shade = 0;
        recents = false;
        webcam = false;
        bluetooth = false;
        wifi = false;
        calc = true;
    }
    property var pending: null // the question waiting on "Are you sure?"

    readonly property var activeWs: Hypr.monitorFor(wrapper.screen)?.activeWorkspace ?? null
    readonly property var wsWindows: Hypr.toplevels.values.filter(t => t.workspace && t.workspace.id === activeWs?.id)

    // Phone lock screen, switched on in Caelestia settings > Panels
    property bool unlocked
    property bool padOpen
    property string entry
    property string firstEntry
    property string lockMessage
    readonly property bool locked: PhoneSettings.lockEnabled && !unlocked

    Binding {
        target: root.wrapper
        property: "locked"
        value: root.locked
        restoreMode: Binding.RestoreNone
    }

    function openBluetooth(): void {
        calc = false;
        wrapper.pinned = true;
        shade = 0;
        recents = false;
        webcam = false;
        wifi = false;
        bluetooth = true;
    }

    function openWifi(): void {
        calc = false;
        wrapper.pinned = true;
        shade = 0;
        recents = false;
        webcam = false;
        bluetooth = false;
        wifi = true;
    }

    function relock(): void {
        calc = false;
        unlocked = false;
        webcam = false;
        bluetooth = false;
        wifi = false;
        padOpen = false;
        entry = "";
        firstEntry = "";
        lockMessage = "";
    }

    function press(digit: string): void {
        if (entry.length >= 4)
            return;
        entry += digit;
        lockMessage = "";
        if (entry.length < 4)
            return;

        if (PhoneSettings.pinHash) {
            if (Qt.md5(entry) === PhoneSettings.pinHash) {
                unlocked = true;
            } else {
                lockMessage = "Wrong PIN";
                shake.restart();
            }
        } else if (!firstEntry) {
            firstEntry = entry;
        } else if (firstEntry === entry) {
            PhoneSettings.pinHash = Qt.md5(entry);
            unlocked = true;
        } else {
            firstEntry = "";
            lockMessage = "PINs didn't match";
            shake.restart();
        }
        entry = "";
    }

    Connections {
        function onPhoneChanged(): void {
            if (!root.wrapper.screenState.phone)
                root.relock();
        }

        target: root.wrapper.screenState
        ignoreUnknownSignals: true
    }

    // System stats, refreshed while the phone is out
    property var stats: ({})
    property var lastSample: null
    readonly property var battery: UPower.displayDevice

    function readStats(text: string): void {
        const next = {};
        const now = Date.now();
        let cpu = null, net = null;
        for (const line of text.trim().split("\n")) {
            const f = line.trim().split(/\s+/);
            if (f[0] === "uptime") {
                const up = Math.floor(Number(f[1]));
                const d = Math.floor(up / 86400), h = Math.floor(up % 86400 / 3600), m = Math.floor(up % 3600 / 60);
                next.uptime = d ? `${d}d ${h}h` : h ? `${h}h ${m}m` : `${m}m`;
            } else if (f[0] === "cpu") {
                const v = f.slice(1, 9).map(Number);
                cpu = {
                    total: v.reduce((a, b) => a + b, 0),
                    idle: v[3] + v[4]
                };
            } else if (f[0] === "mem") {
                next.memUsed = Number(f[1]);
                next.memTotal = Number(f[2]);
            } else if (f[0] === "disk") {
                next.diskUsed = Number(f[1]);
                next.diskTotal = Number(f[2]);
            } else if (f[0] === "net") {
                net = {
                    rx: Number(f[1]),
                    tx: Number(f[2])
                };
            } else if (f[0] === "cputemp" && f[1]) {
                next.cpuTemp = Math.round(Number(f[1]) / 1000);
            } else if (f[0] === "cpuname" || f[0] === "gpuname") {
                next[f[0] === "cpuname" ? "cpuName" : "gpuName"] = f.slice(1).join(" ");
            } else if (f[0] === "gpu") {
                next.gpu = Number(f[1]);
                next.gpuTemp = Number(f[2]) || undefined;
            } else if (f[0] === "gpusleep") {
                next.gpuAsleep = true;
            }
        }
        // Rates need two samples to compare
        if (lastSample && cpu) {
            const total = cpu.total - lastSample.cpu.total;
            if (total > 0)
                next.cpu = Math.round(100 * (1 - (cpu.idle - lastSample.cpu.idle) / total));
            const secs = (now - lastSample.time) / 1000;
            if (net && lastSample.net && secs > 0) {
                next.down = Math.max(0, net.rx - lastSample.net.rx) / secs;
                next.up = Math.max(0, net.tx - lastSample.net.tx) / secs;
            }
        }
        lastSample = {
            cpu: cpu,
            net: net,
            time: now
        };
        stats = next;
    }

    function bothUnits(celsius: var): string {
        if (celsius === undefined || celsius === null || isNaN(celsius))
            return "--";
        return `${Math.round(celsius)}°C · ${Math.round(celsius * 9 / 5 + 32)}°F`;
    }

    function formatSize(bytes: real): string {
        const units = ["B", "KB", "MB", "GB", "TB"];
        let i = 0;
        while (bytes >= 1024 && i < units.length - 1) {
            bytes /= 1024;
            i++;
        }
        return `${bytes.toFixed(i > 1 ? 1 : 0)} ${units[i]}`;
    }

    Process {
        id: statsProc

        command: ["sh", Quickshell.shellPath("modules/phone/stats.sh")]
        stdout: StdioCollector {
            onStreamFinished: root.readStats(text)
        }
    }

    Timer {
        running: root.wrapper.screenState?.phone ?? true
        interval: 2000
        repeat: true
        triggeredOnStart: true
        onTriggered: statsProc.running = true
    }

    function clock(seconds: real): string {
        const s = Math.floor(seconds);
        return `${Math.floor(s / 60)}:${String(s % 60).padStart(2, "0")}`;
    }

    Component.onCompleted: {
        Weather.reload();
        Recorder.refCount++;
    }
    Component.onDestruction: Recorder.refCount--

    // Favourites from Caelestia's launcher settings, else some usual suspects
    readonly property var dockApps: {
        const all = Apps.search("");
        const favourites = GlobalConfig.launcher.favouriteApps;
        let picked = all.filter(a => Strings.testRegexList(favourites, a.id));
        if (picked.length === 0) {
            const usual = [/firefox|zen|chrom/i, /kitty|foot|alacritty/i, /thunar|nautilus|dolphin/i, /discord|vesktop/i, /spotify/i];
            picked = usual.map(r => all.find(a => r.test(a.id ?? a.name))).filter(a => a);
        }
        return picked.slice(0, 5);
    }

    // Newest four
    readonly property var recentNotifs: [...Notifs.notClosed].sort((a, b) => b.time - a.time).slice(0, 4)

    function ask(message: string, label: string, run: var): void {
        pending = {
            message: message,
            label: label,
            run: run
        };
    }

    // Ask first, unless that confirmation is switched off
    function confirm(wanted: bool, message: string, label: string, run: var): void {
        if (wanted)
            ask(message, label, run);
        else
            run();
    }

    function clearNotifications(): void {
        for (const notif of Notifs.list.slice())
            notif.close();
    }

    readonly property string wallpaper: {
        const path = Wallpapers.current;
        return path.startsWith("/") ? "file://" + path.split("/").map(encodeURIComponent).join("/") : path;
    }
    readonly property bool hasWallpaper: backdrop.status === Image.Ready

    function openRecents(): void {
        calc = false;
        wrapper.pinned = true;
        shade = 0;
        webcam = false;
        bluetooth = false;
        wifi = false;
        recents = true;
    }

    function hyprCommand(lua: string, legacy: string): void {
        const useLua = Hypr.usingLua ?? true; // hypr-default
        Hypr.dispatch(useLua ? lua : legacy);
    }

    function focusWindow(win: var): void {
// >>> desktop-extras
        if (win.toplevel) {
            recents = false;
            wrapper.show(win);
            return;
        }
// <<< desktop-extras
        hyprCommand(`hl.dsp.focus({ window = "address:0x${win.address}" })`, `focuswindow address:0x${win.address}`);
        wrapper.close();
    }

    function closeWindow(win: var): void {
// >>> desktop-extras
        // closed with a button or a menu: slide the card up and fade it, like a swipe, then close
        if (ExtrasState.phoneCloseAnim && overview.visible && !carousel.clearing) {
            const c = carousel.cardFor(win);
            if (c && !c.flying) {
                c.flying = true;
                softClose.card = c;
                softClose.win = win;
                softClose.restart();
                return;
            }
        }
// <<< desktop-extras
// >>> desktop-extras
        if (win.toplevel) {
            wrapper.closeApp(win);
            return;
        }
// <<< desktop-extras
        hyprCommand(`hl.dsp.window.close({ window = "address:0x${win.address}" })`, `closewindow address:0x${win.address}`);
    }

    function closeAll(): void {
// >>> desktop-extras
        for (const a of [...wrapper.apps])
            wrapper.closeApp(a);
// <<< desktop-extras
        for (const win of [...Hypr.toplevels.values])
            closeWindow(win);
        recents = false;
    }

    function openWebcam(): void {
        calc = false;
        wrapper.pinned = true;
        shade = 0;
        recents = false;
        bluetooth = false;
        wifi = false;
        webcam = true;
    }

    function lockPhone(): void {
        PhoneSettings.lockEnabled = true; // turns "Lock phone" on if it was off
        shade = 0;
        recents = false;
        relock();
    }

    function lock(): void {
        wrapper.close();
        Quickshell.execDetached(["qs", "ipc", "--pid", String(Quickshell.processId), "call", "lock", "lock"]);
    }

    // What the visualiser listens to: "Universal" is any sound, otherwise the media player
    readonly property var vizTags: PhoneSettings.vizTags.split(",").filter(t => t)

    function appTag(node: var): string {
        const p = node?.properties ?? {};
        const name = `${p["application.process.binary"] ?? ""} ${p["application.name"] ?? ""} ${p["application.id"] ?? ""}`.toLowerCase();
        const media = (p["media.name"] ?? "").toLowerCase();
        if (/foot|kitty|alacritty|wezterm|konsole|ghostty|xterm|terminal|tilix|st-256/.test(name))
            return "terminal";
        if (/code|codium|jetbrains|idea|pycharm|clion|webstorm|zed|nvim|neovide|cursor|sublime|emacs/.test(name))
            return "coding";
        if (/steam|lutris|heroic|wine|proton|gamescope|retroarch|minecraft|dolphin-emu|yuzu|ryujinx|godot|unity|game/.test(name))
            return "gaming";
        if (/discord|vesktop|telegram|signal|whatsapp|slack|element|teams|zoom|skype|instagram|tiktok|facebook|twitter|reddit/.test(name + " " + media))
            return "social";
        if (/anki|zeal|obsidian|zotero|calibre|okular|evince|coursera|khan|udemy|edx|duolingo|lecture|course|tutorial|lesson|tedx?\b/.test(name + " " + media))
            return "educational";
        if (/firefox|chrom|brave|vivaldi|zen|librewolf|floorp|waterfox|msedge|opera|thorium|epiphany|falkon|qutebrowser/.test(name))
            return "browser";
        return "other";
    }

    // With tags chosen, only sound from those kinds of app counts
    readonly property bool vizFilterOk: {
        if (vizTags.length === 0)
            return true;
        return Audio.streams.some(n => vizTags.includes(appTag(n)));
    }
    readonly property bool vizSound: vizFilterOk && (PhoneSettings.universalViz || (Players.active?.isPlaying ?? false))

    readonly property var monitor: Brightness.getMonitorForScreen(wrapper.screen)

    // Same built-in lyrics service the shell's dashboard uses
    readonly property var track: {
        const p = Players.active;
        if (p)
            Lyrics.setTrack(p.trackArtist, p.trackTitle, p.trackAlbum, p.length);
        else
            Lyrics.clearTrack();
    }

    // MPRIS doesn't push the position, so ask for it while the lyrics are showing
    Timer {
        running: root.shade > 0 && (Players.active?.isPlaying ?? false)
        interval: 300
        repeat: true
        triggeredOnStart: true
        onTriggered: Players.active?.positionChanged()
    }

    Behavior on shade {
        enabled: !root.swiping

        Spatial {}
    }

    // Passive: notices a click without taking it from the buttons underneath
    PointHandler {
        onActiveChanged: {
            if (active)
                root.wrapper.pinned = true;
        }
    }

    Item {
        id: device
// >>> desktop-extras
        readonly property string flipEdge: {
            const p = ExtrasState.phonePos;
            return p === "left" || p === "right" ? p : p.startsWith("top") ? "top" : "bottom";
        }
        readonly property real flipSign: flipEdge === "bottom" || flipEdge === "left" ? 1 : -1
        property real yaw
        property real pitch
        rotation: ExtrasState.phoneRotation + (ExtrasState.phoneLandscape ? 90 : 0)

        Connections {
            function onOffsetScaleChanged(): void {
                if (root.wrapper.offsetScale >= 1) {
                    device.yaw = 0;
                    device.pitch = 0;
                }
            }

            target: root.wrapper
        }

        // Full 3D: drag to turn the phone. Plain drags only start on parts nothing else uses; Alt+drag works anywhere
        component Spin: DragHandler {
            property point last

            target: null
            enabled: ExtrasState.phone3d
            acceptedButtons: Qt.LeftButton
            onActiveChanged: last = Qt.point(0, 0)
            onTranslationChanged: {
                if (!active)
                    return;
                const k = ExtrasState.phoneSpin;
                device.yaw = Math.max(-80, Math.min(80, device.yaw + (translation.x - last.x) * k));
                device.pitch = Math.max(-60, Math.min(60, device.pitch - (translation.y - last.y) * k));
                last = Qt.point(translation.x, translation.y);
            }
        }

        Spin {
            acceptedModifiers: Qt.NoModifier
            grabPermissions: PointerHandler.CanTakeOverFromHandlersOnly
        }

        Spin {
            acceptedModifiers: Qt.AltModifier
            grabPermissions: PointerHandler.CanTakeOverFromItems | PointerHandler.CanTakeOverFromHandlersOnly | PointerHandler.ApprovesTakeOverByAnything
        }

        TapHandler {
            enabled: ExtrasState.phone3d
            acceptedButtons: Qt.MiddleButton
            onTapped: {
                device.yaw = 0;
                device.pitch = 0;
            }
        }
// <<< desktop-extras

        property real tiltX: tilt.hovered ? tilt.point.position.x / Math.max(1, width) - 0.5 : 0
        property real tiltY: tilt.hovered ? tilt.point.position.y / Math.max(1, height) - 0.5 : 0

        anchors.fill: parent
        anchors.topMargin: 10
        anchors.leftMargin: 8
        anchors.rightMargin: 16
        anchors.bottomMargin: 10

        // Flips up from the edge, then leans toward the mouse
        transform: [
            Rotation {
                origin.x: device.flipEdge === "right" ? device.width : device.flipEdge === "left" ? 0 : device.width / 2 // desktop-extras-was:                origin.x: device.width / 2
                origin.y: device.flipEdge === "top" ? 0 : device.flipEdge === "bottom" ? device.height : device.height / 2 // desktop-extras-was:                origin.y: device.height
                axis {
                    x: device.flipEdge === "left" || device.flipEdge === "right" ? 0 : 1 // desktop-extras-was:                    x: 1
                    y: device.flipEdge === "left" || device.flipEdge === "right" ? 1 : 0 // desktop-extras-was:                    y: 0
                    z: 0
                }
                angle: device.flipSign * 60 * root.wrapper.offsetScale - device.tiltY * 5 + device.pitch // desktop-extras-was:                angle: 60 * root.wrapper.offsetScale - device.tiltY * 5
            },
            Rotation {
                origin.x: device.width / 2
                origin.y: device.height / 2
                axis {
                    x: 0
                    y: 1
                    z: 0
                }
                angle: device.tiltX * 8 + device.yaw // desktop-extras-was:                angle: device.tiltX * 8
            }
        ]

        Behavior on tiltX {
            Smooth {}
        }
        Behavior on tiltY {
            Smooth {}
        }

        HoverHandler {
            id: tilt
        }

        Elevation {
            anchors.fill: parent
            radius: 38
            level: 5
        }

        // Thickness: stacked slices behind the body
        Repeater {
            model: Math.round(ExtrasState.phoneThickness) // desktop-extras-was:            model: 8

            Rectangle {
                required property int index

                x: (ExtrasState.phoneThickness - index) * (1 + device.yaw / 60) // desktop-extras-was:                x: 8 - index
                y: (ExtrasState.phoneThickness - index) * (0.6 - device.pitch / 60) // desktop-extras-was:                y: (8 - index) * 0.6
                width: device.width
                height: device.height
                radius: 38
                color: Qt.darker(Colours.palette.m3outline, 2.6 - index * (1.12 / Math.max(1, ExtrasState.phoneThickness))) // desktop-extras-was:                color: Qt.darker(Colours.palette.m3outline, 2.6 - index * 0.14)
            }
        }

        SideButton {
            y: 110
            height: 44
            onTapped: Audio.incrementVolume(0)
        }

        SideButton {
            y: 162
            height: 44
            onTapped: Audio.decrementVolume(0)
        }

        SideButton {
            y: 240
            height: 60
            onTapped: root.wrapper.close()
        }

        // Metal frame
        Rectangle {
            anchors.fill: parent
            radius: 38

            gradient: Gradient {
                orientation: Gradient.Horizontal

                GradientStop {
                    position: 0
                    color: Qt.lighter(Colours.palette.m3outline, 1.6)
                }
                GradientStop {
                    position: 0.08
                    color: Qt.darker(Colours.palette.m3outline, 1.5)
                }
                GradientStop {
                    position: 0.92
                    color: Colours.palette.m3outline
                }
                GradientStop {
                    position: 1
                    color: Qt.lighter(Colours.palette.m3outline, 1.4)
                }
            }
        }

        // Black bezel
        Rectangle {
            anchors.fill: parent
            anchors.margins: 3
            radius: 35
            color: "black"
        }

        ClippingRectangle {
            id: display

            anchors.fill: parent
            anchors.margins: 8
            radius: 30

                EdgeLight {
                    anchors.fill: parent
                    z: 100
                    running: PhoneSettings.edgeLight && root.wrapper.shouldBeActive
                }
            color: Colours.palette.m3surface

            Image {
                id: backdrop

                anchors.fill: parent
                asynchronous: true
                fillMode: Image.PreserveAspectCrop
                sourceSize.height: 1200
                source: root.wallpaper
            }

            // Dim it so icons and text stay readable
            Rectangle {
                anchors.fill: parent
                visible: root.hasWallpaper
                color: Qt.rgba(0, 0, 0, 0.35)
            }

            // Status bar and system stats: swipe down (or click) for the dashboard
            Item {
                id: status

                readonly property color ink: root.hasWallpaper ? "white" : Colours.palette.m3onSurface

                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: 40

                Item {
                    id: topRow

                    width: parent.width
                    height: 40

                    StyledText {
                        anchors.left: parent.left
                        anchors.leftMargin: 20
                        anchors.verticalCenter: parent.verticalCenter
                        text: Time.timeStr.replace(/:([AP]\.?M\.?)$/i, " $1")
                        font: Tokens.font.body.small
                        color: status.ink
                    }

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.horizontalCenterOffset: -8
                        anchors.verticalCenter: parent.verticalCenter
                        width: Recorder.running ? 76 : 64
                        height: 20
                        radius: 10
                        color: "black"

                        Behavior on width {
                            Spatial {}
                        }

                        Row {
                            anchors.centerIn: parent
                            visible: Recorder.running
                            spacing: 5

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 8
                                height: 8
                                radius: 4
                                color: Recorder.paused ? "#fbbf24" : "#ff4d5e"

                                SequentialAnimation on opacity {
                                    running: Recorder.running && !Recorder.paused
                                    loops: Animation.Infinite
                                    alwaysRunToEnd: true

                                    NumberAnimation {
                                        to: 0.25
                                        duration: 600
                                    }
                                    NumberAnimation {
                                        to: 1
                                        duration: 600
                                    }
                                }
                            }
                            Text {
                                text: root.clock(Recorder.elapsed)
                                color: "white"
                                font.pixelSize: 11
                            }
                        }
                    }

                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4

                        MaterialIcon {
                            visible: Notifs.dnd
                            text: "notifications_off"
                            color: status.ink
                        }
                        MaterialIcon {
                            text: Nmcli.wifiEnabled ? "wifi" : "wifi_off"
                            color: status.ink
                        }
                        MaterialIcon {
                            text: Audio.muted ? "volume_off" : "volume_up"
                            color: status.ink
                        }

                        // Sideways battery
                        Row {
                            visible: root.battery?.isLaptopBattery ?? false
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 1

                            readonly property real level: root.battery?.percentage ?? 0
                            readonly property bool charging: root.battery?.state === UPowerDeviceState.Charging

                            id: batteryIcon

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 34
                                height: 16
                                radius: 5
                                color: "transparent"
                                border.width: 1.5
                                border.color: status.ink

                                Rectangle {
                                    x: 2.5
                                    y: 2.5
                                    width: 29 * batteryIcon.level
                                    height: 11
                                    radius: 3
                                    color: batteryIcon.charging ? "#4ade80" : batteryIcon.level <= 0.2 ? Colours.palette.m3error : Colours.palette.m3primary

                                    Behavior on width {
                                        Spatial {}
                                    }
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: (batteryIcon.charging ? "\u26a1" : "") + Math.round(batteryIcon.level * 100)
                                    font.pixelSize: 9
                                    font.bold: true
                                    color: "white"
                                    style: Text.Outline
                                    styleColor: "#80000000"
                                }
                            }

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 2
                                height: 6
                                radius: 1
                                color: status.ink
                            }
                        }
                    }
                }

                SwipeArea {
                    anchors.fill: parent
                    enabled: !root.locked
                    distance: pages.height
                }
            }

            Item {
                id: pages

                anchors.top: status.bottom
                anchors.bottom: home.top
                anchors.bottomMargin: keys.height * keys.slide
                anchors.left: parent.left
                anchors.right: parent.right
                clip: true

                // Home screen
                Item {
                    anchors.fill: parent
                    opacity: 1 - root.shade
                    enabled: root.shade < 0.5

                    Rectangle {
                        id: running

                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        height: 44
                        radius: 22
                        color: Colours.palette.m3surfaceContainerHigh

                        StyledText {
                            id: wsName

                            anchors.left: parent.left
                            anchors.leftMargin: 14
                            anchors.verticalCenter: parent.verticalCenter
                            text: `WS ${root.activeWs?.id ?? "?"}`
                            font: Tokens.font.label.small
                            color: Colours.palette.m3primary
                        }

                        StyledText {
                            anchors.centerIn: parent
                            visible: root.wsWindows.length === 0 && root.wrapper.apps.length === 0
                            text: "No apps running"
                            font: Tokens.font.label.small
                            color: Colours.palette.m3outline
                        }

                        ListView {
                            anchors.left: wsName.right
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10

                            orientation: ListView.Horizontal
                            clip: true
                            spacing: 4
                            boundsBehavior: Flickable.StopAtBounds
                            model: [...root.wrapper.apps, ...root.wsWindows]

                            populate: Transition {
                                Spatial {
                                    property: "scale"
                                    from: 0
                                    to: 1
                                }
                            }
                            add: Transition {
                                Spatial {
                                    property: "scale"
                                    from: 0
                                    to: 1
                                }
                            }

                            delegate: Item {
                                id: task

                                required property var modelData

                                readonly property var phoneApp: modelData?.toplevel ?? null

                                width: 36
                                height: 44

                                IconImage {
                                    anchors.centerIn: parent
                                    implicitSize: 28
                                    source: Quickshell.iconPath(DesktopEntries.heuristicLookup(task.phoneApp?.appId ?? task.modelData?.wayland?.appId ?? task.modelData?.lastIpcObject?.class ?? "")?.icon, "image-missing")
                                }

                                // Dot under the focused one
                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin: 2
                                    width: 6
                                    height: 4
                                    radius: 2
                                    visible: task.phoneApp ? task.modelData === root.app : task.modelData?.activated ?? false
                                    color: Colours.palette.m3primary
                                }

                                StateLayer {
                                    radius: 10
                                    onClicked: task.phoneApp ? root.wrapper.show(task.modelData) : root.focusWindow(task.modelData)
                                }
                            }
                        }
                    }

                    SearchBar {
                        id: search

                        anchors.top: running.bottom
                        anchors.left: parent.left
                        anchors.right: calcButton.left
                        anchors.margins: 10

                        bg.color: Colours.palette.m3surfaceContainerHigh
                        placeholderText: "Search apps"

                        onTextChanged: grid.currentIndex = 0
                        onAccepted: grid.launch(grid.model[grid.currentIndex])

                        Keys.onEscapePressed: root.wrapper.close()
                        Keys.onUpPressed: grid.moveCurrentIndexUp()
                        Keys.onDownPressed: grid.moveCurrentIndexDown()
                        Keys.onTabPressed: grid.moveCurrentIndexRight()
                        Keys.onBacktabPressed: grid.moveCurrentIndexLeft()
                    }

                    RoundButton {
                        id: camera

                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.verticalCenter: search.verticalCenter

                        icon: "photo_camera"
                        onTapped: root.wrapper.takePhoto()
                    }

                    RoundButton {
                        id: webcamButton

                        anchors.right: camera.left
                        anchors.rightMargin: 6
                        anchors.verticalCenter: search.verticalCenter

                        icon: "camera_front"
                        onTapped: root.openWebcam()
                    }

                    RoundButton {
                        id: calcButton

                        anchors.right: webcamButton.left
                        anchors.rightMargin: 6
                        anchors.verticalCenter: search.verticalCenter

                        icon: "calculate"
                        onTapped: root.openCalc()
                    }

                    GridView {
                        id: grid

                        function launch(entry: DesktopEntry): void {
                            if (!entry)
                                return;
                            if (PhoneSettings.appsInPhone && !entry.runInTerminal) {
                                forceActiveFocus(); // puts the keyboard away
                                root.wrapper.openApp(entry);
                                return;
                            }
                            Apps.launch(entry);
                            root.wrapper.close();
                        }

                        anchors.top: search.bottom
                        anchors.bottom: homeBrightness.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.margins: 8

                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        cellWidth: Math.floor(width / 4)
                        cellHeight: 80
                        model: Apps.search(search.text)

                        populate: Transition {
                            id: enter

                            SequentialAnimation {
                                PropertyAction {
                                    property: "opacity"
                                    value: 0
                                }
                                PropertyAction {
                                    property: "scale"
                                    value: 0.5
                                }
                                PauseAnimation {
                                    duration: Math.min(enter.ViewTransition.index, 15) * 22
                                }
                                ParallelAnimation {
                                    Smooth {
                                        property: "opacity"
                                        to: 1
                                    }
                                    Spatial {
                                        property: "scale"
                                        to: 1
                                    }
                                }
                            }
                        }

                        delegate: Item {
                            id: app

                            required property DesktopEntry modelData

                            width: grid.cellWidth
                            height: grid.cellHeight

                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: 2
                                radius: 16
                                scale: appTap.pressed ? 0.85 : appTap.containsMouse ? 1.07 : 1

                                Behavior on scale {
                                    Spatial {}
                                }
                                color: search.text && app.GridView.isCurrentItem ? Colours.palette.m3secondaryContainer : "transparent"

                                StateLayer {
                                    id: appTap

                                    onClicked: grid.launch(app.modelData)
                                }

                                // Raised 3D tile under each icon
                                Rectangle {
                                    id: tileEdge

                                    anchors.top: parent.top
                                    anchors.topMargin: 7
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: 48
                                    height: 48
                                    radius: 14
                                    color: Colours.palette.m3outlineVariant

                                    Rectangle {
                                        width: 48
                                        height: 44
                                        radius: 14
                                        color: Colours.palette.m3surfaceContainerHighest

                                        IconImage {
                                            anchors.centerIn: parent
                                            asynchronous: true
                                            implicitSize: 34
                                            source: Quickshell.iconPath(app.modelData?.icon, "image-missing")
                                        }
                                    }
                                }

                                StyledText {
                                    anchors.top: tileEdge.bottom
                                    anchors.topMargin: 3
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                    text: app.modelData?.name ?? ""
                                    color: root.hasWallpaper ? "white" : Colours.palette.m3onSurface
                                    font: Tokens.font.label.small
                                }
                            }
                        }
                    }

                    SliderRow {
                        id: homeBrightness

                        iconColour: root.hasWallpaper ? "white" : Colours.palette.m3onSurface

                        anchors.bottom: homeVolume.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        anchors.bottomMargin: 6

                        icon: "brightness_6"
                        value: root.monitor?.brightness ?? 0
                        onMoved: v => root.monitor?.setBrightness(v)
                    }

                    SliderRow {
                        id: homeVolume

                        iconColour: root.hasWallpaper ? "white" : Colours.palette.m3onSurface

                        anchors.bottom: dock.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.margins: 14
                        anchors.bottomMargin: 8

                        icon: Audio.muted ? "volume_off" : "volume_up"
                        value: Audio.volume
                        onMoved: v => Audio.setVolume(v)
                    }

                    // Favourite apps
                    Rectangle {
                        id: dock

                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: parent.width - 20
                        height: root.dockApps.length ? 62 : 0
                        visible: height > 0
                        radius: 26
                        color: Colours.palette.m3surfaceContainerHigh

                        Row {
                            anchors.centerIn: parent
                            spacing: 10

                            Repeater {
                                model: root.dockApps

                                delegate: Rectangle {
                                    id: fav

                                    required property var modelData

                                    width: 46
                                    height: 46
                                    radius: favTap.pressed ? 14 : 23
                                    color: Colours.palette.m3secondaryContainer
                                    scale: favTap.pressed ? 0.85 : favTap.containsMouse ? 1.15 : 1

                                    Behavior on scale {
                                        Spatial {}
                                    }
                                    Behavior on radius {
                                        Spatial {}
                                    }

                                    IconImage {
                                        anchors.centerIn: parent
                                        implicitSize: 30
                                        source: Quickshell.iconPath(fav.modelData?.icon, "image-missing")
                                    }

                                    StateLayer {
                                        id: favTap

                                        radius: fav.radius
                                        onClicked: grid.launch(fav.modelData)
                                    }
                                }
                            }
                        }
                    }
                }

                // Pull-down dashboard
                Rectangle {
                    width: parent.width
                    height: parent.height
                    y: -height * (1 - root.shade)
                    visible: root.shade > 0
                    color: Colours.palette.m3surfaceContainerLow

                    // Keeps clicks and scrolling off the home screen
                    MouseArea {
                        anchors.fill: parent
                        onWheel: wheel => wheel.accepted = true
                    }

                    Flickable {
                        anchors.fill: parent
                        anchors.margins: 10
                        anchors.bottomMargin: 26
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        contentHeight: dashboard.height

                        Column {
                            id: dashboard

                            width: parent.width
                            spacing: 9
                            opacity: root.shade
                            transform: Translate {
                                y: (1 - root.shade) * 60
                            }
                            move: Transition {
                                Spatial {
                                    property: "y"
                                }
                            }

                            Grid {
                                id: toggles

                                readonly property real cell: Math.floor((width - columnSpacing * 4) / 5)

                                width: parent.width
                                columns: 5
                                columnSpacing: 3
                                rowSpacing: 8

                                Tile {
                                    width: toggles.cell
                                    icon: "wifi"
                                    label: Nmcli.wifiEnabled ? (Nmcli.active?.ssid ?? "Wi-Fi") : "Wi-Fi"
                                    on: Nmcli.wifiEnabled
                                    onTapped: root.openWifi()
                                }
                                Tile {
                                    width: toggles.cell
                                    icon: "bluetooth"
                                    label: "Bluetooth"
                                    on: Bluetooth.defaultAdapter?.enabled ?? false
                                    onTapped: root.openBluetooth()
                                }
                                Tile {
                                    width: toggles.cell
                                    icon: "notifications_off"
                                    label: "DND"
                                    on: Notifs.dnd
                                    onTapped: Notifs.dnd = !Notifs.dnd
                                }
                                Tile {
                                    width: toggles.cell
                                    icon: "gamepad"
                                    label: "Game"
                                    on: GameMode.enabled
                                    onTapped: GameMode.enabled = !GameMode.enabled
                                }
                                Tile {
                                    width: toggles.cell
                                    icon: Audio.sourceMuted ? "mic_off" : "mic"
                                    label: "Mic"
                                    on: !Audio.sourceMuted
                                    onTapped: {
                                        if (Audio.source?.audio)
                                            Audio.source.audio.muted = !Audio.sourceMuted;
                                    }
                                }
                                Tile {
                                    width: toggles.cell
                                    icon: Audio.muted ? "volume_off" : "volume_up"
                                    label: "Sound"
                                    on: !Audio.muted
                                    onTapped: {
                                        if (Audio.sink?.audio)
                                            Audio.sink.audio.muted = !Audio.muted;
                                    }
                                }
                                Tile {
                                    width: toggles.cell
                                    icon: "settings"
                                    label: "Settings"
                                    onTapped: {
                                        root.wrapper.close();
                                        WindowFactory.create();
                                    }
                                }
                                Tile {
                                    width: toggles.cell
                                    icon: "camera_front"
                                    label: "Webcam"
                                    onTapped: root.openWebcam()
                                }
                                Tile {
                                    width: toggles.cell
                                    icon: "lock"
                                    label: "Lock PC"
                                    onTapped: root.lock()
                                }
                                Tile {
                                    width: toggles.cell
                                    icon: "phonelink_lock"
                                    label: "Lock"
                                    onTapped: root.lockPhone()
                                }
                                Tile {
                                    width: toggles.cell
                                    icon: "power_settings_new"
                                    label: "Power"
                                    onTapped: {
                                        const state = root.wrapper.screenState;
                                        root.wrapper.close();
                                        state.session = true;
                                    }
                                }
                            }

                            // Screen recording
                            Rectangle {
                                width: parent.width
                                height: recordCard.height + 28
                                radius: 28
                                color: Recorder.running ? Colours.palette.m3errorContainer : Colours.palette.m3surfaceContainerHigh

                                Behavior on color {
                                    ColorAnimation {
                                        duration: 250
                                    }
                                }

                                Column {
                                    id: recordCard

                                    readonly property real half: (width - spacing) / 2

                                    x: 14
                                    y: 14
                                    width: parent.width - 28
                                    spacing: 8

                                    Stat {
                                        icon: "videocam"
                                        value: !Recorder.running ? "Record screen" : `${Recorder.paused ? "Paused" : "Recording"}  ${root.clock(Recorder.elapsed)}`
                                    }

                                    Row {
                                        visible: !Recorder.running
                                        spacing: recordCard.spacing

                                        PillButton {
                                            width: recordCard.half
                                            text: "Silent"
                                            onTapped: root.wrapper.record([])
                                        }
                                        PillButton {
                                            width: recordCard.half
                                            text: "Sound"
                                            onTapped: root.wrapper.record(["-s"])
                                        }
                                    }

                                    Stat {
                                        visible: !Recorder.running
                                        icon: "crop"
                                        value: "Record region"
                                    }

                                    Row {
                                        visible: !Recorder.running
                                        spacing: recordCard.spacing

                                        PillButton {
                                            width: recordCard.half
                                            text: "Silent"
                                            onTapped: root.wrapper.record(["-r"])
                                        }
                                        PillButton {
                                            width: recordCard.half
                                            text: "With sound"
                                            onTapped: root.wrapper.record(["-sr"])
                                        }
                                    }

                                    Row {
                                        visible: Recorder.running
                                        spacing: recordCard.spacing

                                        PillButton {
                                            width: recordCard.half
                                            text: Recorder.paused ? "Resume" : "Pause"
                                            onTapped: Recorder.togglePause()
                                        }
                                        PillButton {
                                            width: recordCard.half
                                            text: "Stop"
                                            danger: true
                                            onTapped: Recorder.stop()
                                        }
                                    }
                                }
                            }

                            // Weather
                            Rectangle {
                                width: parent.width
                                height: 76
                                radius: 28
                                color: Colours.palette.m3primaryContainer

                                MaterialIcon {
                                    id: sky

                                    x: 18
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: Weather.icon
                                    scale: 1.8
                                    color: Colours.palette.m3onPrimaryContainer
                                }

                                Column {
                                    anchors.left: sky.right
                                    anchors.right: degrees.left
                                    anchors.margins: 14
                                    anchors.verticalCenter: parent.verticalCenter

                                    StyledText {
                                        width: parent.width
                                        elide: Text.ElideRight
                                        text: Weather.city || "Weather"
                                        font: Tokens.font.body.medium
                                        color: Colours.palette.m3onPrimaryContainer
                                    }
                                    StyledText {
                                        width: parent.width
                                        elide: Text.ElideRight
                                        text: Weather.cc ? `${Weather.description} · ${Weather.humidity}% humid` : Weather.description
                                        font: Tokens.font.label.small
                                        color: Colours.palette.m3onPrimaryContainer
                                    }
                                }

                                Column {
                                    id: degrees

                                    anchors.right: parent.right
                                    anchors.rightMargin: 20
                                    anchors.verticalCenter: parent.verticalCenter

                                    StyledText {
                                        anchors.right: parent.right
                                        text: Weather.cc ? `${Math.round(Weather.cc.tempC)}°C` : "--"
                                        font.pointSize: 18
                                        color: Colours.palette.m3onPrimaryContainer
                                    }
                                    StyledText {
                                        anchors.right: parent.right
                                        text: Weather.cc ? `${Math.round(Weather.cc.tempC * 9 / 5 + 32)}°F` : ""
                                        font: Tokens.font.body.small
                                        color: Colours.palette.m3onPrimaryContainer
                                    }
                                }
                            }

                            // Memory, storage and network
                            Rectangle {
                                width: parent.width
                                height: system.height + 24
                                radius: 28
                                color: Colours.palette.m3surfaceContainerHigh

                                Column {
                                    id: system

                                    x: 16
                                    y: 12
                                    width: parent.width - 32
                                    spacing: 10

                                    Stat {
                                        icon: "schedule"
                                        value: `Uptime  ${root.stats.uptime ?? "--"}`
                                    }
                                    Meter {
                                        width: parent.width
                                        icon: "memory"
                                        label: "CPU"
                                        detail: root.stats.cpuName ?? ""
                                        used: root.stats.cpu ?? 0
                                        total: 100
                                        caption: root.bothUnits(root.stats.cpuTemp)
                                    }
                                    Meter {
                                        width: parent.width
                                        icon: "developer_board"
                                        label: "GPU"
                                        detail: root.stats.gpuName ?? ""
                                        used: root.stats.gpu ?? 0
                                        total: 100
                                        caption: root.stats.gpuAsleep ? "asleep" : root.bothUnits(root.stats.gpuTemp)
                                    }
                                    Meter {
                                        width: parent.width
                                        icon: "dns"
                                        label: "Memory"
                                        used: (root.stats.memUsed ?? 0) * 1024
                                        total: (root.stats.memTotal ?? 0) * 1024
                                        caption: `${root.formatSize(used)} / ${root.formatSize(total)}`
                                    }
                                    Meter {
                                        width: parent.width
                                        icon: "storage"
                                        label: "Storage"
                                        used: (root.stats.diskUsed ?? 0) * 1024
                                        total: (root.stats.diskTotal ?? 0) * 1024
                                        caption: `${root.formatSize(used)} / ${root.formatSize(total)}`
                                    }
                                    Row {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        spacing: 26

                                        Stat {
                                            icon: "download"
                                            value: `${root.formatSize(root.stats.down ?? 0)}/s`
                                        }
                                        Stat {
                                            icon: "upload"
                                            value: `${root.formatSize(root.stats.up ?? 0)}/s`
                                        }
                                    }
                                }
                            }

                            // Recent notifications
                            Rectangle {
                                width: parent.width
                                height: notifColumn.height + 16
                                radius: 22
                                color: Colours.palette.m3surfaceContainerHigh

                                Column {
                                    id: notifColumn

                                    x: 8
                                    y: 8
                                    width: parent.width - 16
                                    spacing: 6

                                    Item {
                                        width: parent.width
                                        height: 32

                                        StyledText {
                                            anchors.left: parent.left
                                            anchors.leftMargin: 8
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: Notifs.notClosed.length === 0 ? "No notifications" : `Recent (${Notifs.notClosed.length})`
                                            font: Tokens.font.body.small
                                        }

                                        PillButton {
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            visible: Notifs.notClosed.length > 0
                                            text: "Clear all"
                                            onTapped: root.confirm(PhoneSettings.confirmNotif, "Clear all notifications?", "Clear all", () => root.clearNotifications())
                                        }
                                    }

                                    Repeater {
                                        model: root.recentNotifs

                                        delegate: Rectangle {
                                            id: note

                                            required property var modelData
                                            property bool expanded

                                            Behavior on height {
                                                Spatial {}
                                            }
                                            NumberAnimation on opacity {
                                                from: 0
                                                to: 1
                                                duration: 300
                                            }
                                            Spatial on scale {
                                                from: 0.85
                                                to: 1
                                            }
                                            clip: true

                                            width: notifColumn.width
                                            height: noteText.height + 14
                                            radius: 16
                                            color: Colours.palette.m3surfaceContainerHighest

                                            IconImage {
                                                id: noteIcon

                                                x: 8
                                                y: 9
                                                implicitSize: 28
                                                source: {
                                                    const icon = note.modelData?.appIcon ?? "";
                                                    if (icon.startsWith("/"))
                                                        return "file://" + icon;
                                                    if (icon.startsWith("file:"))
                                                        return icon;
                                                    return Quickshell.iconPath(icon || DesktopEntries.heuristicLookup(note.modelData?.appName ?? "")?.icon, "dialog-information");
                                                }
                                            }

                                            Column {
                                                id: noteText

                                                anchors.left: noteIcon.right
                                                anchors.right: parent.right
                                                anchors.leftMargin: 10
                                                anchors.rightMargin: 34
                                                y: 7

                                                StyledText {
                                                    width: parent.width
                                                    elide: Text.ElideRight
                                                    text: `${note.modelData?.appName || "App"} · ${note.modelData?.timeStr ?? ""}`
                                                    font: Tokens.font.label.small
                                                    color: Colours.palette.m3outline
                                                }
                                                StyledText {
                                                    width: parent.width
                                                    elide: Text.ElideRight
                                                    textFormat: Text.PlainText
                                                    text: note.modelData?.summary ?? ""
                                                    font: Tokens.font.body.small
                                                }
                                                StyledText {
                                                    width: parent.width
                                                    visible: text !== ""
                                                    wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                                                    maximumLineCount: note.expanded ? 8 : 1
                                                    elide: Text.ElideRight
                                                    textFormat: Text.PlainText
                                                    text: note.modelData?.body ?? ""
                                                    font: Tokens.font.label.small
                                                    color: Colours.palette.m3onSurfaceVariant
                                                }
                                            }

                                            StateLayer {
                                                radius: 16
                                                onClicked: note.expanded = !note.expanded
                                            }

                                            MaterialIcon {
                                                anchors.right: parent.right
                                                anchors.top: parent.top
                                                anchors.margins: 8

                                                text: "close"
                                                color: Colours.palette.m3primary

                                                MouseArea {
                                                    anchors.fill: parent
                                                    anchors.margins: -7
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        const notif = note.modelData;
                                                        root.confirm(PhoneSettings.confirmNotif, "Clear this notification?", "Clear", () => notif?.close());
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    StyledText {
                                        width: parent.width
                                        visible: Notifs.notClosed.length > root.recentNotifs.length
                                        horizontalAlignment: Text.AlignHCenter
                                        text: `+${Notifs.notClosed.length - root.recentNotifs.length} more`
                                        font: Tokens.font.label.small
                                        color: Colours.palette.m3outline
                                    }
                                }
                            }

                            SliderRow {
                                width: parent.width
                                icon: "brightness_6"
                                value: root.monitor?.brightness ?? 0
                                onMoved: v => root.monitor?.setBrightness(v)
                            }

                            SliderRow {
                                width: parent.width
                                icon: Audio.muted ? "volume_off" : "volume_up"
                                value: Audio.volume
                                onMoved: v => Audio.setVolume(v)
                            }

                            SliderRow {
                                width: parent.width
                                icon: Audio.sourceMuted ? "mic_off" : "mic"
                                value: Audio.sourceVolume
                                onMoved: v => Audio.setSourceVolume(v)
                            }

                            // Media player
                            Rectangle {
                                width: parent.width
                                height: 124
                                radius: 22
                                color: Colours.palette.m3surfaceContainerHigh

                                Visualiser {
                                    anchors.bottom: parent.bottom
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.leftMargin: 18
                                    anchors.rightMargin: 18
                                    anchors.bottomMargin: 6
                                    height: 64
                                    opacity: PhoneSettings.brightViz ? 1 : 0.55
                                    running: root.shade > 0 && root.wrapper.offsetScale < 1 && !root.locked && root.vizSound
                                }

                                ClippingRectangle {
                                    id: art

                                    x: 12
                                    y: 12
                                    width: 58
                                    height: 58
                                    radius: 14
                                    color: Colours.palette.m3surfaceContainerHighest

                                    MaterialIcon {
                                        anchors.centerIn: parent
                                        text: "music_note"
                                    }
                                    Image {
                                        anchors.fill: parent
                                        asynchronous: true
                                        fillMode: Image.PreserveAspectCrop
                                        source: Players.getArtUrl(Players.active)
                                    }
                                }

                                Column {
                                    anchors.left: art.right
                                    anchors.right: parent.right
                                    anchors.verticalCenter: art.verticalCenter
                                    anchors.margins: 12

                                    StyledText {
                                        width: parent.width
                                        elide: Text.ElideRight
                                        text: Players.active?.trackTitle || "Nothing playing"
                                        font: Tokens.font.body.medium
                                    }
                                    StyledText {
                                        width: parent.width
                                        elide: Text.ElideRight
                                        text: Players.active?.trackArtist ?? ""
                                        font: Tokens.font.body.small
                                        color: Colours.palette.m3outline
                                    }
                                }

                                Row {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin: 8
                                    spacing: 24

                                    RoundButton {
                                        icon: "skip_previous"
                                        onTapped: Players.active?.previous()
                                    }
                                    RoundButton {
                                        icon: Players.active?.isPlaying ? "pause" : "play_arrow"
                                        onTapped: Players.active?.togglePlaying()
                                    }
                                    RoundButton {
                                        icon: "skip_next"
                                        onTapped: Players.active?.next()
                                    }
                                }
                            }

                            // Lyrics
                            Rectangle {
                                width: parent.width
                                height: 110
                                radius: 22
                                color: Colours.palette.m3surfaceContainerHigh

                                StyledText {
                                    anchors.centerIn: parent
                                    visible: !Lyrics.hasLyrics
                                    text: Lyrics.loading ? "Loading lyrics..." : "No lyrics"
                                    color: Colours.palette.m3outline
                                }

                                ListView {
                                    id: lyrics

                                    anchors.fill: parent
                                    anchors.margins: 12
                                    visible: Lyrics.hasLyrics
                                    clip: true
                                    interactive: false
                                    spacing: 6
                                    model: Lyrics.lyrics
                                    currentIndex: {
                                        model; // refresh when the song changes
                                        return Lyrics.indexForTime(Players.active?.position ?? 0);
                                    }

                                    highlightRangeMode: ListView.ApplyRange
                                    highlightMoveDuration: 300
                                    highlightMoveVelocity: -1
                                    preferredHighlightBegin: height / 2 - 14
                                    preferredHighlightEnd: height / 2 + 14

                                    delegate: StyledText {
                                        id: line

                                        required property string modelData
                                        required property int index

                                        width: ListView.view.width
                                        horizontalAlignment: Text.AlignHCenter
                                        wrapMode: Text.WordWrap
                                        text: modelData || ". . ."
                                        color: ListView.isCurrentItem ? Colours.palette.m3primary : Colours.palette.m3outline
                                        scale: ListView.isCurrentItem ? 1.1 : 0.95

                                        Behavior on scale {
                                            Spatial {}
                                        }
                                        font: Tokens.font.body.medium

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                if (Players.active)
                                                    Players.active.position = Lyrics.timeForIndex(line.index);
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Swipe up to go back
                    Item {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: 26

                        Rectangle {
                            anchors.centerIn: parent
                            width: 44
                            height: 5
                            radius: 3
                            color: Colours.palette.m3outline
                        }

                        SwipeArea {
                            anchors.fill: parent
                            distance: pages.height
                        }
                    }
                }
            }

            // The app running inside the phone
            Rectangle {
                id: appPage

                anchors.fill: pages
                visible: root.appOpen
                color: Colours.palette.m3surfaceContainerLow

                Binding {
                    target: root.wrapper
                    property: "appSize"
                    value: Qt.size(Math.round(appPage.width), Math.round(appPage.height))
                    when: !keys.sliding && appPage.width > 100 && appPage.height > 100
                    restoreMode: Binding.RestoreNone
                }

                MouseArea {
                    anchors.fill: parent
                    onWheel: wheel => wheel.accepted = true
                }

                Loader {
                    id: appView

                    anchors.fill: parent

                    // Loaded by name so a missing Qt package can't break the rest of the phone
                    function sync(): void {
                        if (root.app && !root.locked) {
                            if (!item)
                                setSource(Qt.resolvedUrl("AppView.qml"), {
                                    app: root.app
                                });
                            else
                                item.app = root.app;
                        } else {
                            source = "";
                        }
                    }

                    Component.onCompleted: sync()

                    Connections {
                        function onAppChanged(): void {
                            appView.sync();
                        }
                        function onLockedChanged(): void {
                            appView.sync();
                        }

                        target: root
                    }
                }
            }

            Loader {
                anchors.fill: pages
                active: root.calc && !root.locked

                sourceComponent: Calculator {
                    onClosed: root.calc = false
                }
            }

            Loader {
                anchors.fill: pages
                active: root.webcam

                sourceComponent: Webcam {
                    folder: `${Quickshell.env("HOME")}/Pictures/Webcam`
                    onCaptured: root.wrapper.doFlash()
                    onClosed: root.webcam = false

                    NumberAnimation on opacity {
                        from: 0
                        to: 1
                        duration: 250
                    }
                    Spatial on scale {
                        from: 0.85
                        to: 1
                    }
                }
            }

            // Wi-Fi: list, connect, forget. Talks to NetworkManager through nmcli
            Rectangle {
                id: wifiPage

                property var nets: []
                property string picked // network waiting for its password
                property string password
                property bool reveal
                property string busy // network being worked on
                property string doing

                // nmcli's terse output separates with ":" and escapes it with a backslash
                function fields(line: string): var {
                    const out = [""];
                    for (let i = 0; i < line.length; i++) {
                        if (line[i] === "\\" && i + 1 < line.length)
                            out[out.length - 1] += line[++i];
                        else if (line[i] === ":")
                            out.push("");
                        else
                            out[out.length - 1] += line[i];
                    }
                    return out;
                }

                function parse(text: string): void {
                    const parts = text.split("\n---\n");
                    if (parts.length < 2)
                        return;
                    const saved = parts[0].split("\n").map(l => fields(l)).filter(f => f[1] === "802-11-wireless").map(f => f[0]);
                    const found = {};
                    for (const line of parts[1].split("\n")) {
                        const [inUse, signal, security, ssid] = fields(line);
                        if (!ssid)
                            continue;
                        const net = {
                            ssid: ssid,
                            signal: Number(signal),
                            security: security === "--" ? "" : security,
                            active: inUse === "*",
                            saved: saved.includes(ssid)
                        };
                        const old = found[ssid];
                        if (!old || net.active || !old.active && net.signal > old.signal)
                            found[ssid] = net;
                    }
                    nets = Object.values(found).sort((a, b) => (b.active - a.active) || (b.saved - a.saved) || (b.signal - a.signal));
                }

                function refresh(): void {
                    if (root.wifi && Nmcli.wifiEnabled && !scanner.running)
                        scanner.running = true;
                }

                function run(ssid: string, what: string, command: var): void {
                    if (action.running)
                        return;
                    busy = ssid;
                    doing = what;
                    picked = "";
                    action.command = command;
                    action.running = true;
                }

                function join(net: var): void {
                    if (net.saved) {
                        run(net.ssid, "Connecting...", ["nmcli", "--wait", "30", "connection", "up", "id", net.ssid]);
                    } else if (/802\.1X/.test(net.security)) {
                        Toaster.toast("Needs a username", "Set up this network in Settings first", "wifi_lock");
                    } else if (!net.security) {
                        run(net.ssid, "Connecting...", ["nmcli", "--wait", "30", "device", "wifi", "connect", net.ssid]);
                    } else {
                        password = "";
                        reveal = false;
                        picked = picked === net.ssid ? "" : net.ssid;
                    }
                }

                // A wrong password must not leave a broken saved network behind
                function joinWithPassword(ssid: string): void {
                    if (password.length < 8 && password.length !== 5)
                        return;
                    run(ssid, "Connecting...", ["sh", "-c", 'nmcli --wait 30 device wifi connect "$1" password "$2" || { nmcli connection delete id "$1" >/dev/null 2>&1; exit 1; }', "sh", ssid, password]);
                    password = "";
                }

                anchors.fill: pages
                visible: opacity > 0
                enabled: root.wifi
                opacity: root.wifi ? 1 : 0
                color: Colours.palette.m3surfaceContainerLow

                transform: Translate {
                    y: root.wifi ? 0 : 80

                    Behavior on y {
                        Spatial {}
                    }
                }

                Behavior on opacity {
                    Smooth {}
                }

                Connections {
                    function onWifiChanged(): void {
                        wifiPage.picked = "";
                        wifiPage.password = "";
                        wifiPage.refresh();
                    }

                    target: root
                }

                Process {
                    id: scanner

                    command: ["sh", "-c", "export LC_ALL=C; nmcli -t -f NAME,TYPE connection show; echo ---; nmcli -t -f IN-USE,SIGNAL,SECURITY,SSID device wifi list --rescan yes"]
                    stdout: StdioCollector {
                        onStreamFinished: wifiPage.parse(text)
                    }
                }

                Process {
                    id: action

                    onExited: code => {
                        if (code !== 0)
                            Toaster.toast(`Couldn't finish: ${wifiPage.busy}`, "Check the password or signal", "wifi_off");
                        wifiPage.busy = "";
                        wifiPage.refresh();
                    }
                }

                // Not while typing a password, or the field would jump
                Timer {
                    interval: 8000
                    repeat: true
                    running: root.wifi && !wifiPage.picked
                    onTriggered: wifiPage.refresh()
                }

                MouseArea {
                    anchors.fill: parent
                    onWheel: wheel => wheel.accepted = true
                }

                Flickable {
                    id: wifiScroll

                    anchors.fill: parent
                    anchors.margins: 10
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    contentHeight: wifiColumn.height

                    function show(item: Item): void {
                        const bottom = item.y + item.height;
                        if (bottom > contentY + height)
                            contentY = bottom - height;
                    }

                    Column {
                        id: wifiColumn

                        width: parent.width
                        spacing: 8

                        Item {
                            width: parent.width
                            height: 40

                            RoundButton {
                                id: wifiBack

                                anchors.verticalCenter: parent.verticalCenter
                                icon: "arrow_back"
                                onTapped: root.wifi = false
                            }

                            StyledText {
                                anchors.left: wifiBack.right
                                anchors.leftMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Wi-Fi"
                                font: Tokens.font.body.medium
                            }

                            PillButton {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: Nmcli.wifiEnabled ? "On" : "Off"
                                onTapped: Nmcli.toggleWifi()
                            }
                        }

                        PillButton {
                            width: parent.width
                            visible: Nmcli.wifiEnabled
                            text: scanner.running ? "Searching..." : "Search for networks"
                            onTapped: wifiPage.refresh()
                        }

                        StyledText {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            visible: !Nmcli.wifiEnabled
                            text: "Turn Wi-Fi on to see networks"
                            color: Colours.palette.m3outline
                        }

                        Repeater {
                            model: Nmcli.wifiEnabled ? wifiPage.nets : []

                            Rectangle {
                                id: net

                                required property var modelData

                                readonly property bool asking: wifiPage.picked === modelData.ssid
                                readonly property bool known: modelData.saved || modelData.active

                                width: parent.width
                                height: asking || known ? 96 : 52
                                radius: 20
                                color: modelData.active ? Colours.palette.m3primaryContainer : Colours.palette.m3surfaceContainerHigh

                                Behavior on height {
                                    Spatial {}
                                }

                                // Once the row and keyboard have finished moving
                                Timer {
                                    interval: 500
                                    running: net.asking
                                    onTriggered: wifiScroll.show(net)
                                }

                                StateLayer {
                                    radius: net.radius
                                    enabled: !net.known
                                    onClicked: wifiPage.join(net.modelData)
                                }

                                MaterialIcon {
                                    x: 14
                                    y: 15
                                    text: net.modelData.signal > 70 ? "wifi" : net.modelData.signal > 40 ? "network_wifi_2_bar" : "network_wifi_1_bar"
                                }

                                MaterialIcon {
                                    anchors.right: parent.right
                                    anchors.rightMargin: 14
                                    y: 15
                                    visible: net.modelData.security !== ""
                                    text: "lock"
                                    color: Colours.palette.m3outline
                                }

                                Column {
                                    x: 48
                                    y: 9
                                    width: parent.width - 90

                                    StyledText {
                                        width: parent.width
                                        elide: Text.ElideRight
                                        text: net.modelData.ssid
                                        font: Tokens.font.body.small
                                    }

                                    StyledText {
                                        text: wifiPage.busy === net.modelData.ssid ? wifiPage.doing : net.modelData.active ? "Connected" : net.modelData.saved ? "Saved" : net.modelData.security ? "Secured" : "Open"
                                        font: Tokens.font.label.small
                                        color: Colours.palette.m3outline
                                    }
                                }

                                Row {
                                    visible: net.known
                                    anchors.right: parent.right
                                    anchors.bottom: parent.bottom
                                    anchors.margins: 10
                                    spacing: 8

                                    PillButton {
                                        visible: net.modelData.saved
                                        text: "Forget"
                                        onTapped: {
                                            const ssid = net.modelData.ssid;
                                            root.ask(`Forget ${ssid}?`, "Forget", () => wifiPage.run(ssid, "Forgetting...", ["nmcli", "connection", "delete", "id", ssid]));
                                        }
                                    }
                                    PillButton {
                                        text: net.modelData.active ? "Disconnect" : "Connect"
                                        onTapped: {
                                            if (net.modelData.active)
                                                wifiPage.run(net.modelData.ssid, "Disconnecting...", ["nmcli", "connection", "down", "id", net.modelData.ssid]);
                                            else
                                                wifiPage.join(net.modelData);
                                        }
                                    }
                                }

                                // Password
                                Rectangle {
                                    visible: net.asking
                                    x: 12
                                    y: 52
                                    width: parent.width - joinButton.width - 32
                                    height: 32
                                    radius: 16
                                    color: Colours.palette.m3surface

                                    TextInput {
                                        id: pass

                                        anchors.fill: parent
                                        anchors.leftMargin: 12
                                        anchors.rightMargin: 34
                                        verticalAlignment: TextInput.AlignVCenter
                                        clip: true
                                        color: Colours.palette.m3onSurface
                                        echoMode: wifiPage.reveal ? TextInput.Normal : TextInput.Password
                                        inputMethodHints: Qt.ImhSensitiveData
                                        onTextChanged: wifiPage.password = text
                                        onAccepted: wifiPage.joinWithPassword(net.modelData.ssid)
                                        onVisibleChanged: if (visible)
                                            forceActiveFocus()
                                        Component.onCompleted: if (net.asking) {
                                            text = wifiPage.password;
                                            forceActiveFocus();
                                        }
                                    }

                                    StyledText {
                                        x: 12
                                        anchors.verticalCenter: parent.verticalCenter
                                        visible: !pass.text
                                        text: "Password"
                                        color: Colours.palette.m3outline
                                    }

                                    MaterialIcon {
                                        anchors.right: parent.right
                                        anchors.rightMargin: 10
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: wifiPage.reveal ? "visibility_off" : "visibility"
                                        color: Colours.palette.m3outline

                                        MouseArea {
                                            anchors.fill: parent
                                            anchors.margins: -6
                                            onClicked: wifiPage.reveal = !wifiPage.reveal
                                        }
                                    }
                                }

                                PillButton {
                                    id: joinButton

                                    visible: net.asking
                                    anchors.right: parent.right
                                    anchors.rightMargin: 12
                                    y: 52
                                    text: "Join"
                                    onTapped: wifiPage.joinWithPassword(net.modelData.ssid)
                                }
                            }
                        }
                    }
                }
            }

            // Bluetooth: search, pair, connect
            Rectangle {
                id: btPage

                property var pairingDevice: null
                readonly property var adapter: Bluetooth.defaultAdapter
                readonly property var devices: visible ? [...Bluetooth.devices.values] : []

                function scan(on: bool): void {
                    if (adapter && adapter.enabled)
                        adapter.discovering = on;
                }

                anchors.fill: pages
                visible: opacity > 0
                enabled: root.bluetooth
                opacity: root.bluetooth ? 1 : 0
                color: Colours.palette.m3surfaceContainerLow

                transform: Translate {
                    y: root.bluetooth ? 0 : 80

                    Behavior on y {
                        Spatial {}
                    }
                }

                Behavior on opacity {
                    Smooth {}
                }

                // Search while the page is open, stop when it is left
                Connections {
                    function onBluetoothChanged(): void {
                        btPage.scan(root.bluetooth);
                    }

                    target: root
                }

                Component.onDestruction: if (root.bluetooth)
                    scan(false)

                Connections {
                    function onPairedChanged(): void {
                        const device = btPage.pairingDevice;
                        if (!device?.paired)
                            return;
                        btPage.pairingDevice = null;
                        device.trusted = true;
                        device.connect();
                    }

                    function onPairingChanged(): void {
                        const device = btPage.pairingDevice;
                        if (device && !device.pairing && !device.paired) {
                            btPage.pairingDevice = null;
                            Toaster.toast("Pairing failed", device.name, "bluetooth_disabled");
                        }
                    }

                    target: btPage.pairingDevice
                    ignoreUnknownSignals: true
                }

                MouseArea {
                    anchors.fill: parent
                    onWheel: wheel => wheel.accepted = true
                }

                Flickable {
                    anchors.fill: parent
                    anchors.margins: 10
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    contentHeight: btColumn.height

                    Column {
                        id: btColumn

                        width: parent.width
                        spacing: 8

                        Item {
                            width: parent.width
                            height: 40

                            RoundButton {
                                id: btBack

                                anchors.verticalCenter: parent.verticalCenter
                                icon: "arrow_back"
                                onTapped: root.bluetooth = false
                            }

                            StyledText {
                                anchors.left: btBack.right
                                anchors.leftMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Bluetooth"
                                font: Tokens.font.body.medium
                            }

                            PillButton {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: btPage.adapter?.enabled ? "On" : "Off"
                                onTapped: {
                                    if (btPage.adapter)
                                        btPage.adapter.enabled = !btPage.adapter.enabled;
                                }
                            }
                        }

                        PillButton {
                            width: parent.width
                            visible: btPage.adapter?.enabled ?? false
                            text: btPage.adapter?.discovering ? "Searching...  tap to stop" : "Search for devices"
                            onTapped: btPage.scan(!btPage.adapter.discovering)
                        }

                        StyledText {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            visible: !(btPage.adapter?.enabled ?? false)
                            text: btPage.adapter ? "Turn Bluetooth on to find devices" : "No Bluetooth adapter found"
                            color: Colours.palette.m3outline
                        }

                        StyledText {
                            visible: myDevices.count > 0
                            text: "My devices"
                            font: Tokens.font.label.small
                            color: Colours.palette.m3primary
                        }

                        Repeater {
                            id: myDevices

                            model: ScriptModel {
                                values: btPage.devices.filter(d => d.paired || d.connected).sort((a, b) => (b.connected - a.connected) || a.name.localeCompare(b.name))
                            }

                            BtRow {
                                required property var modelData

                                device: modelData
                                mine: true
                            }
                        }

                        StyledText {
                            visible: found.count > 0
                            text: "Available devices"
                            font: Tokens.font.label.small
                            color: Colours.palette.m3primary
                        }

                        Repeater {
                            id: found

                            model: ScriptModel {
                                values: btPage.devices.filter(d => !d.paired && !d.connected && d.deviceName).sort((a, b) => a.name.localeCompare(b.name))
                            }

                            BtRow {
                                required property var modelData

                                device: modelData
                                onPicked: {
                                    btPage.pairingDevice = modelData;
                                    modelData.pair();
                                }
                            }
                        }
                    }
                }
            }

            // App overview: every window on every workspace, as a stack of cards
            Item {
                id: overview

                anchors.fill: pages
                visible: opacity > 0
                enabled: root.recents
                opacity: root.recents ? 1 : 0
                clip: true

                property bool searching
                property bool menuOpen

                transform: Translate {
                    y: root.recents ? 0 : 80

                    Behavior on y {
                        Spatial {}
                    }
                }

                Behavior on opacity {
                    Smooth {}
                }

                Connections {
                    function onRecentsChanged(): void {
                        overview.searching = false;
                        overview.menuOpen = false;
                        recentSearch.text = "";
                        if (root.recents)
                            carousel.pos = 0;
                    }

                    target: root
                }

                // Blurred wallpaper
                Rectangle {
                    anchors.fill: parent
                    color: Colours.palette.m3surfaceContainerLow
                }

                Image {
                    anchors.fill: parent
                    asynchronous: true
                    fillMode: Image.PreserveAspectCrop
                    sourceSize.height: 600
                    source: root.wallpaper

                    layer.enabled: overview.visible
                    layer.effect: MultiEffect {
                        autoPaddingEnabled: false
                        blurEnabled: true
                        blur: 1
                        blurMax: 48
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    color: Qt.rgba(0, 0, 0, 0.3)
                }

                // Drag or scroll to flip through, tap to switch, flick a card up to close it
                MouseArea {
                    id: flick

                    property real startX
                    property real startY
                    property real startPos
                    property string axis
                    property var card: null

                    function cardAt(x: real, y: real): var {
                        let best = null;
                        for (let i = 0; i < cards.count; i++) {
                            const item = cards.itemAt(i);
                            if (item && item.visible && item.contains(mapToItem(item, x, y)) && (!best || item.z > best.z))
                                best = item;
                        }
                        return best;
                    }

                    anchors.fill: parent
                    preventStealing: true

                    onPressed: e => {
                        startX = e.x;
                        startY = e.y;
                        startPos = carousel.pos;
                        axis = "";
                        card = cardAt(e.x, e.y);
                        overview.menuOpen = false;
                    }
                    onPositionChanged: e => {
                        const dx = e.x - startX;
                        const dy = e.y - startY;
                        if (!axis && Math.max(Math.abs(dx), Math.abs(dy)) > 8) {
                            axis = Math.abs(dx) > Math.abs(dy) ? "x" : "y";
                            carousel.dragging = true;
                        }
                        if (axis === "x")
                            carousel.pos = Math.max(-0.25, Math.min(carousel.list.length - 0.75, startPos + dx / (carousel.cardWidth * 0.7)));
                        else if (axis === "y" && card)
                            card.lift = Math.min(0, dy);
                    }
                    onReleased: e => {
                        carousel.dragging = false;
                        if (axis === "x") {
                            let next = Math.round(carousel.pos);
                            const dx = e.x - startX;
                            if (next === Math.round(startPos) && Math.abs(dx) > 30)
                                next += dx > 0 ? 1 : -1;
                            carousel.go(next);
                        } else if (axis === "y" && card) {
                            if (card.lift < -70)
                                carousel.askClose(card);
                            if (!card.flying)
                                card.lift = 0;
                        } else if (!axis && card) {
                            root.focusWindow(card.modelData);
                        }
                    }
                    onCanceled: {
                        carousel.dragging = false;
                        if (card)
                            card.lift = 0;
                        carousel.go(Math.round(carousel.pos));
                    }
                    onWheel: wheel => {
                        wheel.accepted = true;
                        const step = wheel.angleDelta.y || wheel.angleDelta.x;
                        if (step)
                            carousel.go(Math.round(carousel.pos) + (step < 0 ? 1 : -1));
                    }
                }

                Item {
                    id: carousel

// >>> desktop-extras
                    function phoneCards(query: string): var {
                        return [...root.wrapper.apps].reverse().filter(a => !query || `${a.toplevel.title} ${a.toplevel.appId}`.toLowerCase().includes(query));
                    }

// <<< desktop-extras
                    // Most recently used first
                    readonly property var list: {
                        if (!overview.visible)
                            return [];
                        const query = recentSearch.text.trim().toLowerCase();
                        return [...phoneCards(query), ...[...Hypr.toplevels.values].filter(t => !query || `${t.title} ${t.wayland?.appId ?? t.lastIpcObject?.class ?? ""}`.toLowerCase().includes(query)).sort((a, b) => (a.lastIpcObject?.focusHistoryID ?? 999) - (b.lastIpcObject?.focusHistoryID ?? 999))]; // desktop-extras-was:                        return [...Hypr.toplevels.values].filter(t => !query || `${t.title} ${t.wayland?.appId ?? t.lastIpcObject?.class ?? ""}`.toLowerCase().includes(query)).sort((a, b) => (a.lastIpcObject?.focusHistoryID ?? 999) - (b.lastIpcObject?.focusHistoryID ?? 999));
                    }
                    property real pos: 0 // which card is in the middle
                    property bool dragging
                    readonly property real cardWidth: Math.round(width * 0.66)

                    function go(index: int): void {
                        pos = Math.max(0, Math.min(list.length - 1, index));
                    }

                    property bool clearing // every card is flying off

                    function askClose(card: var): void {
                        const win = card.modelData;
                        root.confirm(PhoneSettings.confirmClose, `Close ${card.appClass || "this window"}?`, "Close", () => {
                            card.flying = true;
                            closeLater.card = card;
                            closeLater.win = win;
                            closeLater.restart();
                        });
                    }

// >>> desktop-extras
                    function cardFor(win: var): var {
                        for (let i = 0; i < cards.count; i++) {
                            const it = cards.itemAt(i);
                            if (it && it.modelData === win)
                                return it;
                        }
                        return null;
                    }

                    Timer {
                        id: softClose

                        property var card
                        property var win

                        interval: 260
                        onTriggered: {
                            root.closeWindow(win);
                            comeBack.card = card;
                            comeBack.restart();
                        }
                    }

// <<< desktop-extras
                    // Let the card leave before the window goes
                    Timer {
                        id: closeLater

                        property var card
                        property var win

                        interval: 260
                        onTriggered: {
                            root.closeWindow(win);
                            comeBack.card = card;
                            comeBack.restart();
                        }
                    }

                    // Still open (say it asked to save)? Bring its card back
                    Timer {
                        id: comeBack

                        property var card

                        interval: 900
                        onTriggered: if (card)
                            card.flying = false
                    }

                    Timer {
                        id: clearLater

                        interval: 520
                        onTriggered: {
                            root.closeAll();
                            carousel.clearing = false;
                        }
                    }

                    function clearAll(): void {
                        clearing = true;
                        clearLater.restart();
                    }

                    onListChanged: if (pos > list.length - 1)
                        go(list.length - 1)

                    anchors.top: parent.top
                    anchors.topMargin: 50
                    anchors.bottom: closeAllButton.top
                    anchors.bottomMargin: 12
                    anchors.left: parent.left
                    anchors.right: parent.right

                    Behavior on pos {
                        enabled: !carousel.dragging

                        Spatial {}
                    }

                    Repeater {
                        id: cards

                        model: ScriptModel {
                            values: carousel.list
                        }

                        Item {
                            id: card

                            required property var modelData
                            required property int index

                            readonly property string appClass: modelData?.toplevel?.appId ?? modelData?.wayland?.appId ?? modelData?.lastIpcObject?.class ?? "" // desktop-extras-was:                            readonly property string appClass: modelData?.wayland?.appId ?? modelData?.lastIpcObject?.class ?? ""
                            readonly property real depth: index - carousel.pos // 0 front, > 0 behind on the left
                            property real lift
                            property bool flying
                            onFlyingChanged: if (!flying)
                                lift = 0
                            property real gone: flying || carousel.clearing ? 1 : 0

                            width: carousel.cardWidth
                            height: carousel.height - 62
                            x: (carousel.width - width) / 2 + (depth > 0 ? -depth * width * 0.3 : -depth * (width + 24))
                            y: 30 + lift * (1 - gone) - gone * (height + 120)
                            opacity: (1 - gone) * (1 - Math.min(0.8, -lift / (height * 0.7)))
                            z: 100 - depth
                            scale: 1 - 0.1 * Math.max(0, Math.min(4, depth))
                            visible: depth > -1.5 && depth < 3.5

                            // Close all: the front card leaves first, the rest follow
                            Behavior on gone {
                                SequentialAnimation {
                                    PauseAnimation {
                                        duration: carousel.clearing ? Math.max(0, Math.min(4, Math.round(card.depth) + 1)) * 45 : 0
                                    }
                                    NumberAnimation {
                                        duration: 260
                                        easing.type: Easing.InCubic
                                    }
                                }
                            }

                            Behavior on lift {
                                enabled: !carousel.dragging

                                Spatial {}
                            }

                            ClippingRectangle {
                                anchors.fill: parent
                                radius: 26
                                color: Colours.palette.m3surfaceContainerHigh

                                IconImage {
                                    anchors.centerIn: parent
                                    visible: !shot.hasContent
                                    implicitSize: 72
                                    source: appIcon.source
                                }

                                // Live picture of the window, filling the card
                                ScreencopyView {
                                    id: shot

                                    readonly property real fill: hasContent && sourceSize.width > 0 ? Math.max(card.width / sourceSize.width, card.height / sourceSize.height) : 0

                                    anchors.centerIn: parent
                                    width: fill ? sourceSize.width * fill : card.width
                                    height: fill ? sourceSize.height * fill : card.height
                                    captureSource: card.visible ? card.modelData?.wayland ?? null : null
                                    live: Math.abs(card.depth) < 0.5
                                }

                                // Cards further back are dimmed
                                Rectangle {
                                    anchors.fill: parent
                                    color: "black"
                                    opacity: Math.max(0, Math.min(0.5, card.depth * 0.25))
                                }
                            }

                            // App icon sitting on the top edge
                            IconImage {
                                id: appIcon

                                anchors.horizontalCenter: parent.horizontalCenter
                                y: -30
                                implicitSize: 56
                                source: Quickshell.iconPath(DesktopEntries.heuristicLookup(card.appClass)?.icon, "image-missing")
                            }

                            Rectangle {
                                anchors.top: parent.top
                                anchors.right: parent.right
                                anchors.margins: 10
                                width: 30
                                height: 30
                                radius: closeTap.pressed ? 9 : 15
                                color: Colours.palette.m3surface
                                opacity: Math.max(0, 1 - Math.abs(card.depth) * 2)
                                visible: opacity > 0
                                scale: closeTap.pressed ? 0.8 : closeTap.containsMouse ? 1.15 : 1

                                Behavior on scale {
                                    Spatial {}
                                }

                                MaterialIcon {
                                    anchors.centerIn: parent
                                    text: "close"
                                    color: Colours.palette.m3primary
                                }

                                MouseArea {
                                    id: closeTap

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: carousel.askClose(card)
                                }
                            }

                            // Name and workspace of the card in front
                            Column {
                                anchors.top: parent.bottom
                                anchors.topMargin: 6
                                width: parent.width
                                opacity: Math.max(0, 1 - Math.abs(card.depth) * 2)

                                StyledText {
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                    text: card.modelData?.title || card.modelData?.toplevel?.title || card.appClass // desktop-extras-was:                                    text: card.modelData?.title || card.appClass
                                    color: "white"
                                    font: Tokens.font.label.small
                                }

                                StyledText {
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    text: card.modelData?.toplevel ? "In the phone" : `Workspace ${card.modelData?.workspace?.name?.replace("special:", "") ?? "?"}` // desktop-extras-was:                                    text: `Workspace ${card.modelData?.workspace?.name?.replace("special:", "") ?? "?"}`
                                    color: Qt.rgba(1, 1, 1, 0.65)
                                    font: Tokens.font.label.small
                                }
                            }
                        }
                    }
                }

                StyledText {
                    anchors.centerIn: parent
                    visible: carousel.list.length === 0
                    text: recentSearch.text ? "No matching windows" : "No open windows"
                    color: "white"
                }

                // Search field, then the search and menu buttons at the top right
                Rectangle {
                    anchors.left: parent.left
                    anchors.right: searchButton.left
                    anchors.verticalCenter: searchButton.verticalCenter
                    anchors.leftMargin: 12
                    anchors.rightMargin: 6
                    height: 34
                    radius: 17
                    color: Colours.palette.m3surfaceContainerHigh
                    visible: opacity > 0
                    opacity: overview.searching ? 1 : 0

                    Behavior on opacity {
                        Smooth {}
                    }

                    TextInput {
                        id: recentSearch

                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true
                        color: Colours.palette.m3onSurface
                        onTextChanged: carousel.pos = 0
                        onAccepted: {
                            if (carousel.list.length)
                                root.focusWindow(carousel.list[Math.max(0, Math.round(carousel.pos))]);
                        }
                    }
                }

                Item {
                    id: searchButton

                    anchors.top: parent.top
                    anchors.right: menuButton.left
                    anchors.topMargin: 8
                    width: 36
                    height: 36

                    MaterialIcon {
                        anchors.centerIn: parent
                        text: overview.searching ? "close" : "search"
                        color: "white"
                    }

                    StateLayer {
                        radius: 18
                        onClicked: {
                            overview.searching = !overview.searching;
                            overview.menuOpen = false;
                            recentSearch.text = "";
                            if (overview.searching) {
                                root.wrapper.pinned = true;
                                recentSearch.forceActiveFocus();
                            }
                        }
                    }
                }

                Item {
                    id: menuButton

                    anchors.top: searchButton.top
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    width: 36
                    height: 36

                    MaterialIcon {
                        anchors.centerIn: parent
                        text: "more_vert"
                        color: "white"
                    }

                    StateLayer {
                        radius: 18
                        onClicked: overview.menuOpen = !overview.menuOpen
                    }
                }

                PillButton {
                    anchors.top: menuButton.bottom
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    z: 200
                    visible: opacity > 0
                    opacity: overview.menuOpen ? 1 : 0
                    text: "Close this workspace"
                    onTapped: {
                        overview.menuOpen = false;
                        const wins = [...root.wsWindows];
                        if (wins.length)
                            root.confirm(PhoneSettings.confirmClose, `Close ${wins.length === 1 ? "1 window" : `${wins.length} windows`} here?`, "Close", () => wins.forEach(w => root.closeWindow(w)));
                    }

                    Behavior on opacity {
                        Smooth {}
                    }
                }

                // Close all, centred at the bottom
                Rectangle {
                    id: closeAllButton
// >>> desktop-extras
                    FontLoader {
                        id: closeAllFont

                        source: Quickshell.shellPath("assets/google-sans-flex/GoogleSansFlex-VariableFont_GRAD,ROND,opsz,slnt,wdth,wght.ttf")
                    }
// <<< desktop-extras

                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 30
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 170
                    height: 42
                    radius: closeAllTap.pressed ? 12 : 21
                    scale: closeAllTap.pressed ? 0.94 : 1
                    visible: Hypr.toplevels.values.length + root.wrapper.apps.length > 0 // desktop-extras-was:                    visible: Hypr.toplevels.values.length > 0
                    color: Colours.palette.m3primary // desktop-extras-was:                    color: Qt.rgba(0, 0, 0, 0.3)
                    border.width: 0 // desktop-extras-was:                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.3)

                    Behavior on radius {
                        Spatial {}
                    }
                    Behavior on scale {
                        Spatial {}
                    }

                    StyledText {
                        anchors.centerIn: parent
                        text: "Close all"
                        color: Colours.palette.m3onPrimary // desktop-extras-was:                        color: "white"
                        font.family: closeAllFont.status === FontLoader.Ready ? closeAllFont.name : "Google Sans Flex"; font.pixelSize: 15; font.weight: 600 // desktop-extras-was:                        font: Tokens.font.body.medium
                    }

                    StateLayer {
                        id: closeAllTap

                        radius: closeAllButton.radius
                        onClicked: {
                            const count = Hypr.toplevels.values.length + root.wrapper.apps.length; // desktop-extras-was:                            const count = Hypr.toplevels.values.length;
                            root.confirm(PhoneSettings.confirmClose, count === 1 ? "Close 1 window?" : `Close all ${count} windows?`, "Close all", () => carousel.clearAll());
                        }
                    }
                }
            }

            // On-screen keyboard, for phone text fields and text boxes in apps
            Keyboard {
                id: keys

                // Anything that can have text inserted into it
                readonly property var target: {
                    const item = root.Window.activeFocusItem;
                    return item && item.insert !== undefined && item.visible ? item : null;
                }

                readonly property bool forApp: target === null && root.appOpen && (root.appKeys || root.appWantsKeys && !root.keysDismissed)

                anchors.left: parent.left
                anchors.right: parent.right
                readonly property bool shown: PhoneSettings.keyboard && (target !== null || forApp) && !root.locked
                property real slide: shown ? 1 : 0 // 0 tucked away, 1 up
                readonly property bool sliding: slide !== (shown ? 1 : 0)

                anchors.bottom: home.top
                anchors.bottomMargin: (slide - 1) * height
                height: 200
                visible: slide > 0
                enabled: shown
                opacity: slide

                Behavior on slide {
                    NumberAnimation {
                        duration: 280
                        easing.type: Easing.OutCubic
                    }
                }

                onTyped: text => {
                    if (forApp) {
                        root.wrapper.host.type(appView.item.surface, text);
                        return;
                    }
                    if (target.selectedText)
                        target.remove(target.selectionStart, target.selectionEnd);
                    target.insert(target.cursorPosition, text);
                }
                onBackspace: {
                    if (forApp)
                        root.wrapper.host.press(appView.item.surface, Qt.Key_Backspace);
                    else if (target.selectedText)
                        target.remove(target.selectionStart, target.selectionEnd);
                    else if (target.cursorPosition > 0)
                        target.remove(target.cursorPosition - 1, target.cursorPosition);
                }
                onEnter: {
                    if (forApp)
                        root.wrapper.host.press(appView.item.surface, Qt.Key_Return);
                    else
                        target.accepted();
                }
                onHide: {
                    if (forApp) {
                        root.appKeys = false;
                        root.keysDismissed = true;
                    } else {
                        root.forceActiveFocus(); // leave the text field
                    }
                }
            }

            // Home indicator: back to home screen, or drop the phone
            Item {
                id: home

                anchors.bottom: parent.bottom
                anchors.horizontalCenter: parent.horizontalCenter
                width: PhoneSettings.navIcons ? parent.width * 0.7 : 140
                height: PhoneSettings.navIcons ? 30 : 24

                readonly property color ink: root.recents || root.hasWallpaper && root.shade === 0 ? "white" : Colours.palette.m3onSurfaceVariant

                // Square: overview. Circle: home. Triangle: back.
                Repeater {
                    model: PhoneSettings.navIcons ? ["crop_square", "radio_button_unchecked", "change_history"] : []

                    MaterialIcon {
                        id: navIcon

                        required property string modelData
                        required property int index

                        x: home.width * (0.15 + 0.35 * index) - width / 2
                        anchors.verticalCenter: parent.verticalCenter

                        text: modelData
                        color: home.ink
                        rotation: index === 2 ? -90 : 0
                        scale: homeTap.pressed && Math.floor(homeTap.mouseX / (home.width / 3)) === index ? 0.75 : 1

                        Behavior on scale {
                            Spatial {}
                        }
                    }
                }

                Rectangle {
                    visible: !PhoneSettings.navIcons
                    anchors.centerIn: parent
                    width: homeTap.pressed ? 130 : 100
                    height: 4
                    radius: 2

                    Behavior on width {
                        Spatial {}
                    }
                    color: home.ink
                }

                // One step back: overlay, then app, then put the phone away
                function back(): void {
                    if (root.recents)
                        root.recents = false;
                    else if (root.webcam)
                        root.webcam = false;
                    else if (root.bluetooth)
                        root.bluetooth = false;
                    else if (root.wifi)
                        root.wifi = false;
                    else if (root.calc)
                        root.calc = false;
                    else if (root.shade > 0)
                        root.shade = 0;
                    else if (root.appOpen)
                        root.wrapper.currentApp = null; // home, the app keeps running
                    else
                        root.wrapper.close();
                }

                function goHome(): void {
                    if (!root.recents && !root.webcam && !root.bluetooth && !root.wifi && !root.calc && root.shade === 0 && !root.appOpen) {
                        root.wrapper.close(); // already home
                        return;
                    }
                    root.recents = false;
                    root.webcam = false;
                    root.bluetooth = false;
                    root.wifi = false;
                    root.calc = false;
                    root.shade = 0;
                    root.wrapper.currentApp = null;
                }

                MouseArea {
                    id: homeTap

                    property real startY
                    property bool swiped

                    anchors.fill: parent
                    preventStealing: true
                    cursorShape: Qt.PointingHandCursor
                    onPressed: e => {
                        startY = e.y;
                        swiped = false;
                    }
                    onPositionChanged: e => {
                        if (!swiped && startY - e.y > 25) {
                            swiped = true;
                            if (root.appOpen) {
                                const app = root.app;
                                root.confirm(PhoneSettings.confirmClose, `Close ${root.wrapper.appName(app)}?`, "Close", () => root.wrapper.closeApp(app));
                            } else {
                                root.openRecents();
                            }
                        }
                    }
                    onClicked: e => {
                        if (swiped)
                            return;
                        if (!PhoneSettings.navIcons) {
                            home.back();
                            return;
                        }
                        const button = Math.floor(e.x / (width / 3));
                        if (button <= 0)
                            root.recents ? root.recents = false : root.openRecents();
                        else if (button === 1)
                            home.goHome();
                        else if (keys.shown)
                            keys.hide();
                        else
                            home.back();
                    }
                }
            }

            // Keyboard button for apps that don't ask for one
            MaterialIcon {
                anchors.right: parent.right
                anchors.rightMargin: 28
                anchors.verticalCenter: home.verticalCenter

                visible: root.appOpen && PhoneSettings.keyboard
                text: keys.visible ? "keyboard_hide" : "keyboard"
                color: Colours.palette.m3onSurfaceVariant

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -6
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const show = !keys.visible;
                        root.appKeys = show;
                        root.keysDismissed = !show;
                    }
                }
            }

            // "Are you sure?" for anything that throws something away
            Rectangle {
                id: dialog

                property var shown: null // keeps the text while fading out

                anchors.fill: parent
                visible: opacity > 0
                enabled: root.pending !== null
                opacity: root.pending !== null ? 1 : 0
                color: Qt.rgba(0, 0, 0, 0.6)

                Behavior on opacity {
                    Smooth {}
                }

                Connections {
                    function onPendingChanged(): void {
                        if (root.pending)
                            dialog.shown = root.pending;
                    }

                    target: root
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.pending = null
                    onWheel: wheel => wheel.accepted = true
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width - 40
                    height: 142
                    radius: 28
                    scale: root.pending !== null ? 1 : 0.7

                    Behavior on scale {
                        Spatial {}
                    }
                    color: Colours.palette.m3surfaceContainerHigh

                    MouseArea {
                        anchors.fill: parent
                    }

                    StyledText {
                        y: 20
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "Are you sure?"
                        font: Tokens.font.body.medium
                    }

                    StyledText {
                        y: 50
                        x: 14
                        width: parent.width - 28
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: dialog.shown?.message ?? ""
                        font: Tokens.font.body.small
                        color: Colours.palette.m3outline
                    }

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 16
                        spacing: 14

                        PillButton {
                            text: "Cancel"
                            onTapped: root.pending = null
                        }
                        PillButton {
                            text: dialog.shown?.label ?? ""
                            danger: true
                            onTapped: {
                                const run = root.pending?.run;
                                root.pending = null;
                                if (run)
                                    run();
                            }
                        }
                    }
                }
            }

            // Lock screen
            Item {
                id: lockScreen

                // Google Sans Flex comes with Caelestia
                FontLoader {
                    id: googleSans

                    source: Quickshell.shellPath("assets/google-sans-flex/GoogleSansFlex-VariableFont_GRAD,ROND,opsz,slnt,wdth,wght.ttf")
                }

                anchors.top: status.bottom
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                visible: opacity > 0
                enabled: root.locked
                opacity: root.locked ? 1 : 0
                clip: true

                Behavior on opacity {
                    Smooth {}
                }

                Rectangle {
                    anchors.fill: parent
                    color: Colours.palette.m3surface
                }

                Image {
                    anchors.fill: parent
                    asynchronous: true
                    fillMode: Image.PreserveAspectCrop
                    sourceSize.height: 1200
                    source: root.wallpaper
                }

                Rectangle {
                    anchors.fill: parent
                    color: Qt.rgba(0, 0, 0, root.padOpen ? 0.7 : 0.35)
                }

                // Swipe (or click) to bring up the keypad
                MouseArea {
                    property real startY

                    anchors.fill: parent
                    preventStealing: true
                    onPressed: e => startY = e.y
                    onReleased: e => {
                        if (startY - e.y > 40 || Math.abs(startY - e.y) < 6)
                            root.padOpen = true;
                    }
                    onWheel: wheel => wheel.accepted = true
                }

                Column {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: root.padOpen ? 24 : parent.height * 0.16
                    spacing: 6

                    Behavior on y {
                        Spatial {}
                    }

                    MaterialIcon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "lock"
                        color: "white"
                        scale: 1.4
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Time.timeStr.replace(/:([AP]\.?M\.?)$/i, " $1")
                        color: Colours.palette.m3primary
                        font.family: googleSans.status === FontLoader.Ready ? googleSans.name : "Google Sans Flex"
                        font.pixelSize: root.padOpen ? 34 : 52
                        font.bold: true

                        Behavior on font.pixelSize {
                            Smooth {}
                        }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: {
                            Time.timeStr; // refresh along with the clock
                            return Qt.formatDate(new Date(), "dddd, MMMM d");
                        }
                        color: Colours.palette.m3primary
                        font.family: googleSans.status === FontLoader.Ready ? googleSans.name : "Google Sans Flex"
                        font.pixelSize: 14
                    }
                    Item {
                        width: 1
                        height: 10
                        visible: !root.padOpen
                    }

                    Repeater {
                        model: root.padOpen ? [] : root.recentNotifs

                        delegate: Rectangle {
                            id: lockNote

                            required property var modelData

                            anchors.horizontalCenter: parent.horizontalCenter
                            width: lockScreen.width - 28
                            height: lockText.height + 14
                            radius: 16
                            color: Qt.alpha(Colours.palette.m3surfaceContainerHigh, 0.92)

                            Column {
                                id: lockText

                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.leftMargin: 14
                                anchors.rightMargin: 14
                                y: 7

                                StyledText {
                                    width: parent.width
                                    elide: Text.ElideRight
                                    text: `${lockNote.modelData?.appName || "App"} \u00b7 ${lockNote.modelData?.timeStr ?? ""}`
                                    font: Tokens.font.label.small
                                    color: Colours.palette.m3primary
                                }
                                StyledText {
                                    width: parent.width
                                    elide: Text.ElideRight
                                    textFormat: Text.PlainText
                                    text: lockNote.modelData?.summary || lockNote.modelData?.body || ""
                                    font: Tokens.font.body.small
                                }
                            }
                        }
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: !root.padOpen && Notifs.notClosed.length > root.recentNotifs.length
                        text: `+${Notifs.notClosed.length - root.recentNotifs.length} more`
                        color: "white"
                        font.pixelSize: 12
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 22
                    visible: !root.padOpen
                    text: "Swipe up to unlock"
                    color: "white"
                    font.pixelSize: 13
                }

                PasswordPad {
                    id: passwordPad

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: open ? 14 : -height
                    open: root.padOpen && root.locked && PhoneSettings.userPassword
                    visible: PhoneSettings.userPassword && opacity > 0
                    opacity: open ? 1 : 0
                    enabled: open

                    onUnlocked: root.unlocked = true
                    onClosed: root.padOpen = false

                    Behavior on anchors.bottomMargin {
                        Spatial {}
                    }
                    Behavior on opacity {
                        Smooth {}
                    }
                }

                Column {
                    id: pad

                    visible: !PhoneSettings.userPassword

                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.horizontalCenterOffset: 0
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: root.padOpen ? 28 : -height
                    opacity: root.padOpen ? 1 : 0
                    enabled: root.padOpen
                    spacing: 16

                    Behavior on anchors.bottomMargin {
                        Spatial {}
                    }
                    Behavior on opacity {
                        Smooth {}
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.lockMessage || (PhoneSettings.pinHash ? "Enter PIN" : root.firstEntry ? "Enter it again" : "Create a 4-digit PIN")
                        color: root.lockMessage ? "#ffb4ab" : "white"
                        font.pixelSize: 14
                    }

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 16

                        Repeater {
                            model: 4

                            Item {
                                id: dot

                                required property int index
                                readonly property bool filled: index < root.entry.length

                                width: 28
                                height: 28

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 13
                                    height: 13
                                    radius: 7
                                    visible: !dot.filled || symbol.status !== Loader.Ready
                                    color: dot.filled ? Colours.palette.m3primary : "transparent"
                                    border.width: 2
                                    border.color: Colours.palette.m3primary
                                }

                                // A new random shape for every digit
                                Loader {
                                    id: symbol

                                    anchors.centerIn: parent
                                    // stays loaded while it animates away
                                    property bool keep

                                    source: keep ? "PinShape.qml" : ""
                                    onLoaded: pop.restart()
                                }

                                onFilledChanged: {
                                    pop.stop();
                                    vanish.stop();
                                    if (filled) {
                                        symbol.keep = false; // so it's a fresh shape
                                        symbol.keep = true;
                                    } else if (symbol.keep) {
                                        vanish.start();
                                    }
                                }

                                // Fade, shrink and spin out
                                ParallelAnimation {
                                    id: vanish

                                    onFinished: symbol.keep = false

                                    NumberAnimation {
                                        target: symbol
                                        property: "opacity"
                                        to: 0
                                        duration: 300
                                        easing.type: Easing.InCubic
                                    }
                                    NumberAnimation {
                                        target: symbol
                                        property: "scale"
                                        to: 0
                                        duration: 300
                                        easing.type: Easing.InBack
                                    }
                                    NumberAnimation {
                                        target: symbol
                                        property: "rotation"
                                        to: 150
                                        duration: 300
                                        easing.type: Easing.InCubic
                                    }
                                }

                                ParallelAnimation {
                                    id: pop

                                    NumberAnimation {
                                        target: symbol
                                        property: "opacity"
                                        from: 0
                                        to: 1
                                        duration: 200
                                    }
                                    NumberAnimation {
                                        target: symbol
                                        property: "scale"
                                        from: 0
                                        to: 1
                                        duration: 350
                                        easing.type: Easing.OutBack
                                    }
                                    NumberAnimation {
                                        target: symbol
                                        property: "rotation"
                                        from: -120
                                        to: 0
                                        duration: 350
                                        easing.type: Easing.OutCubic
                                    }
                                }
                            }
                        }
                    }

                    Grid {
                        anchors.horizontalCenter: parent.horizontalCenter
                        columns: 3
                        spacing: 14

                        Repeater {
                            model: ["1", "2", "3", "4", "5", "6", "7", "8", "9", "", "0", "⌫"]

                            Rectangle {
                                id: key

                                required property string modelData

                                width: 62
                                height: 62
                                radius: keyTap.pressed ? 18 : 31
                                scale: keyTap.pressed ? 0.88 : 1
                                opacity: modelData ? 1 : 0
                                enabled: modelData !== ""
                                color: Colours.palette.m3secondaryContainer

                                Behavior on radius {
                                    Spatial {}
                                }
                                Behavior on scale {
                                    Spatial {}
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: key.modelData
                                    color: Colours.palette.m3onSecondaryContainer
                                    font.pixelSize: 22
                                }

                                MouseArea {
                                    id: keyTap

                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (key.modelData === "⌫")
                                            root.entry = root.entry.slice(0, -1);
                                        else
                                            root.press(key.modelData);
                                    }
                                }
                            }
                        }
                    }
                }

                SequentialAnimation {
                    id: shake

                    NumberAnimation {
                        target: pad
                        property: "anchors.horizontalCenterOffset"
                        to: 14
                        duration: 60
                    }
                    NumberAnimation {
                        target: pad
                        property: "anchors.horizontalCenterOffset"
                        to: -14
                        duration: 90
                    }
                    NumberAnimation {
                        target: pad
                        property: "anchors.horizontalCenterOffset"
                        to: 0
                        duration: 60
                    }
                }
            }

            // Glass reflection
            Rectangle {
                anchors.fill: parent
                radius: 30

                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: Qt.rgba(1, 1, 1, 0.07)
                    }
                    GradientStop {
                        position: 0.35
                        color: Qt.rgba(1, 1, 1, 0)
                    }
                }
            }
        }
    }

    // Follows the finger (mouse) and snaps open or closed on release
    component SwipeArea: MouseArea {
        id: swipe

        required property real distance
        property real startY
        property real startShade
        property bool moved

        preventStealing: true
        cursorShape: Qt.PointingHandCursor

        onPressed: e => {
            startY = mapToItem(root, e.x, e.y).y;
            startShade = root.shade;
            moved = false;
            root.swiping = true;
        }
        onPositionChanged: e => {
            const dy = mapToItem(root, e.x, e.y).y - startY;
            if (Math.abs(dy) > 6)
                moved = true;
            if (moved)
                root.shade = Math.max(0, Math.min(1, startShade + dy / Math.max(1, distance)));
        }
        onReleased: {
            root.swiping = false;
            if (!moved)
                root.shade = startShade > 0.5 ? 0 : 1;
            else if (startShade > 0.5)
                root.shade = root.shade < 0.75 ? 0 : 1;
            else
                root.shade = root.shade > 0.25 ? 1 : 0;
        }
        onCanceled: {
            root.swiping = false;
            root.shade = startShade;
        }
    }

    component BtRow: Rectangle {
        id: row

        property var device
        property bool mine
        signal picked

        width: parent?.width ?? 0
        height: mine ? 92 : 52
        radius: 20
        color: device?.connected ? Colours.palette.m3primaryContainer : Colours.palette.m3surfaceContainerHigh

        StateLayer {
            radius: row.radius
            enabled: !row.mine && !(row.device?.pairing ?? false)
            onClicked: row.picked()
        }

        MaterialIcon {
            x: 14
            y: 15
            text: {
                const kind = row.device?.icon ?? "";
                return /audio|head/.test(kind) ? "headphones" : /phone/.test(kind) ? "smartphone" : /mouse/.test(kind) ? "mouse" : /keyboard/.test(kind) ? "keyboard" : /gaming/.test(kind) ? "sports_esports" : "bluetooth";
            }
        }

        Column {
            x: 48
            y: 9
            width: parent.width - 60

            StyledText {
                width: parent.width
                elide: Text.ElideRight
                text: row.device?.name ?? ""
                font: Tokens.font.body.small
            }

            StyledText {
                text: row.device?.pairing ? "Pairing..." : row.device?.connected ? `Connected${row.device.batteryAvailable ? ` \u00b7 ${Math.round(row.device.battery * 100)}%` : ""}` : row.mine ? "Saved" : "Tap to pair"
                font: Tokens.font.label.small
                color: Colours.palette.m3outline
            }
        }

        Row {
            visible: row.mine
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 10
            spacing: 8

            PillButton {
                text: "Forget"
                onTapped: {
                    const device = row.device;
                    root.ask(`Forget ${device.name}?`, "Forget", () => device.forget());
                }
            }
            PillButton {
                text: row.device?.connected ? "Disconnect" : "Connect"
                onTapped: row.device.connected = !row.device.connected
            }
        }
    }

    // Bars that follow whatever is playing, using Caelestia's own cava service
    component Visualiser: Item {
        id: viz

        property bool running
        readonly property int count: 30
        readonly property real gap: 3

        // cava only runs while something here is showing it
        Loader {
            active: viz.running

            sourceComponent: Component {
                Item {
                    ServiceRef {
                        service: Audio.cava
                    }
                }
            }
        }

        Repeater {
            model: viz.count

            Rectangle {
                required property int index

                readonly property real level: {
                    if (!viz.running)
                        return 0;
                    const values = Audio.cava.values;
                    return Math.max(0, Math.min(1, values[Math.floor(index * values.length / viz.count)] || 0));
                }

                x: index * (width + viz.gap)
                y: viz.height - height
                width: (viz.width - (viz.count - 1) * viz.gap) / viz.count
                height: Math.min(viz.height, Math.max(3, level * viz.height))
                radius: Math.min(width, height) / 2

                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: Colours.palette.m3primary
                    }
                    GradientStop {
                        position: 1
                        color: Colours.palette.m3surface
                    }
                }

                Behavior on height {
                    NumberAnimation {
                        duration: 80
                    }
                }
            }
        }
    }

    // Material 3 Expressive motion: springy for movement, calm for fades
    component Spatial: NumberAnimation {
        duration: 450
        easing.type: Easing.BezierSpline
        easing.bezierCurve: [0.38, 1.21, 0.22, 1, 1, 1]
    }

    component Smooth: NumberAnimation {
        duration: 300
        easing.type: Easing.BezierSpline
        easing.bezierCurve: [0.05, 0.7, 0.1, 1, 1, 1]
    }

    component Stat: Row {
        id: stat

        property string icon
        property string value

        spacing: 3

        MaterialIcon {
            anchors.verticalCenter: parent.verticalCenter
            text: stat.icon
            color: Colours.palette.m3primary
        }
        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: stat.value
            font: Tokens.font.label.small
        }
    }

    component Meter: Column {
        id: meter

        property string icon
        property string label
        property string caption
        property string detail // the hardware's name
        property real used
        property real total

        spacing: 4

        Item {
            width: parent.width
            height: title.height

            Stat {
                id: title

                icon: meter.icon
                value: `${meter.label}  ${meter.total ? Math.round(100 * meter.used / meter.total) : 0}%`
            }
            StyledText {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: meter.caption
                font: Tokens.font.label.small
                color: Colours.palette.m3outline
            }
        }

        StyledText {
            width: parent.width
            visible: text !== ""
            elide: Text.ElideRight
            text: meter.detail
            font: Tokens.font.label.small
            color: Colours.palette.m3onSurfaceVariant
        }

        Rectangle {
            width: parent.width
            height: 10
            radius: 5
            color: Colours.palette.m3secondaryContainer

            Rectangle {
                width: meter.total ? parent.width * meter.used / meter.total : 0
                height: parent.height
                radius: 5
                color: Colours.palette.m3primary

                Behavior on width {
                    Spatial {}
                }
            }
        }
    }

    component PillButton: Rectangle {
        id: pill

        property string text
        property bool danger
        signal tapped

        width: pillText.implicitWidth + 30
        height: 32
        radius: pillTap.pressed ? 9 : 16
        scale: pillTap.pressed ? 0.92 : 1

        Behavior on radius {
            Spatial {}
        }
        Behavior on scale {
            Spatial {}
        }
        color: danger ? Colours.palette.m3error : Colours.palette.m3secondaryContainer

        StyledText {
            id: pillText

            anchors.centerIn: parent
            text: pill.text
            color: pill.danger ? Colours.palette.m3onError : Colours.palette.m3onSecondaryContainer
            font: Tokens.font.body.small
        }

        StateLayer {
            id: pillTap

            radius: pill.radius
            onClicked: pill.tapped()
        }
    }

    component SideButton: Rectangle {
        id: side

        signal tapped

        x: parent.width + 5
        width: 7
        radius: 3
        color: press.pressed ? Colours.palette.m3primary : Colours.palette.m3outline

        MouseArea {
            id: press

            anchors.fill: parent
            anchors.margins: -2
            cursorShape: Qt.PointingHandCursor
            onClicked: side.tapped()
        }
    }

    component Tile: Item {
        id: tile

        property string icon
        property string label
        property bool on
        signal tapped

        height: 66

        // The darker lip makes the button look raised
        Rectangle {
            id: lip

            anchors.horizontalCenter: parent.horizontalCenter
            width: 52
            height: 50
            radius: tap.pressed ? 12 : tile.on ? 17 : 25
            color: tile.on ? Qt.darker(Colours.palette.m3primary, 1.6) : Colours.palette.m3outlineVariant
            scale: tap.pressed ? 0.9 : tap.containsMouse ? 1.08 : 1

            Behavior on radius {
                Spatial {}
            }
            Behavior on scale {
                Spatial {}
            }
            Behavior on color {
                ColorAnimation {
                    duration: 250
                }
            }

            Rectangle {
                y: tap.pressed ? 4 : 0
                width: 52
                height: 46
                radius: lip.radius

                Behavior on y {
                    Spatial {}
                }
                Behavior on color {
                    ColorAnimation {
                        duration: 250
                    }
                }
                color: tile.on ? Colours.palette.m3primary : Colours.palette.m3surfaceContainerHighest

                MaterialIcon {
                    anchors.centerIn: parent
                    text: tile.icon
                    color: tile.on ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                }
            }

            MouseArea {
                id: tap

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: tile.tapped()
            }
        }

        StyledText {
            anchors.top: lip.bottom
            anchors.topMargin: 2
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: tile.label
            font: Tokens.font.label.small
        }
    }

    component RoundButton: Rectangle {
        id: button

        property string icon
        signal tapped

        width: 38
        height: 38
        radius: roundTap.pressed || button.icon === "pause" ? 12 : 19
        scale: roundTap.pressed ? 0.88 : 1
        color: Colours.palette.m3secondaryContainer

        Behavior on radius {
            Spatial {}
        }
        Behavior on scale {
            Spatial {}
        }

        StateLayer {
            id: roundTap

            radius: button.radius
            onClicked: button.tapped()
        }

        MaterialIcon {
            anchors.centerIn: parent
            text: button.icon
            color: Colours.palette.m3onSecondaryContainer
        }
    }

    component SliderRow: Item {
        id: row

        property string icon
        property real value
        property color iconColour: Colours.palette.m3onSurface
        signal moved(v: real)

        height: 30

        MaterialIcon {
            id: rowIcon

            anchors.verticalCenter: parent.verticalCenter
            text: row.icon
            color: row.iconColour
        }

        StyledSlider {
            anchors.left: rowIcon.right
            anchors.right: parent.right
            anchors.leftMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            implicitHeight: 16

            value: row.value
            onInteraction: v => row.moved(v)
        }
    }
}
