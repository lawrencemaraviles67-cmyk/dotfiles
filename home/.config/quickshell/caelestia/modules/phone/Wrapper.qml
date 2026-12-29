pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Caelestia
import Caelestia.Config
import qs.components
import qs.services
import qs.modules.launcher.services

Item {
    id: root

    required property ShellScreen screen
    required property ScreenState screenState

    readonly property bool shouldBeActive: screenState.phone && PhoneSettings.phoneEnabled // desktop-extras-was:    readonly property bool shouldBeActive: screenState.phone
// >>> desktop-extras
    readonly property bool allowed: PhoneSettings.phoneEnabled
    onAllowedChanged: if (!allowed)
        close()
// <<< desktop-extras
    property bool hovered
    property bool pinned // set once you click inside; then only an outside click or Esc closes it

    property real offsetScale: shouldBeActive ? 0 : 1

    // The bar's hover popups share this corner
    readonly property var popouts: parent?.popouts ?? null

    z: 1 // a popup fading out stays behind the phone instead of drawing over it

    Connections {
        function onHasCurrentChanged(): void {
            if (root.popouts.hasCurrent)
                root.close();
            else if (root.hovered)
                root.screenState.phone = true;
        }

        target: root.popouts
    }

    function close(): void {
        closeDelay.stop();
        screenState.phone = false;
    }

    // ---- Apps inside the phone ----
    // The phone runs its own little Wayland display (AppHost.qml). Apps started
    // from it draw inside the phone screen: no desktop window, no borders.
    readonly property var host: hostLoader.item
    readonly property var apps: host?.apps ?? []
    property var currentApp: null // the one on screen
    property string currentId // app ids arrive a moment after the window does
    readonly property string shownId: currentApp?.toplevel?.appId ?? ""
    onShownIdChanged: if (shownId)
        currentId = shownId
    property size appSize: Qt.size(316, 560)

    signal appOpened

    Loader {
        id: hostLoader
    }

    Binding {
        target: root.host
        property: "appSize"
        value: root.appSize
        when: root.host !== null
    }

    Connections {
        function onOpened(app: var): void {
            launchTimeout.stop();
            root.show(app);
        }
        function onAppsChanged(): void {
            // The one on screen closed: show another of its windows, or go home
            if (root.currentApp && !root.apps.includes(root.currentApp))
                root.currentApp = root.apps.find(a => a.toplevel.appId === root.currentId) ?? null;
        }

        target: root.host
    }

    Timer {
        id: launchTimeout

        interval: 20000
        onTriggered: Toaster.toast("No window appeared in the phone", "It may already be open on the desktop, or can't run on Wayland", "error")
    }

    function show(app: var): void {
        currentApp = app;
        pinned = true;
        appOpened();
    }

    function appName(app: var): string {
        const id = app?.toplevel.appId ?? "";
        return DesktopEntries.heuristicLookup(id)?.name || app?.toplevel.title || "app";
    }

    function openApp(entry: var): void {
        const open = apps.find(a => DesktopEntries.heuristicLookup(a.toplevel.appId)?.id === entry.id);
        if (open) {
            show(open);
            return;
        }
        if (!host)
            hostLoader.setSource(Qt.resolvedUrl("AppHost.qml"), {
                socket: `caelestia-phone-${screen.name}`
            });
        if (!host) {
            Toaster.toast("Can't open apps in the phone", "Install it with: sudo pacman -S qt6-wayland qt6-declarative", "error");
            return;
        }
        currentApp = null;
        pinned = true;
        launchTimeout.restart();
        host.launch(entry);
        Toaster.toast("Opening in the phone", entry.name ?? "", "smartphone");
    }

// >>> desktop-extras
    // Apps that ignore the polite close request (tray apps) get killed after a moment
    property var dying: []

    Timer {
        id: reaper

        interval: 2500
        onTriggered: {
            for (const a of root.dying)
                if (root.apps.includes(a) && a.pid > 0)
                    Quickshell.execDetached(["kill", "-9", String(a.pid)]);
            root.dying = [];
        }
    }

// <<< desktop-extras
    function closeApp(app: var): void {
        if (apps.includes(app))
            { app.toplevel.sendClose(); dying = [...dying, app]; reaper.restart(); } // desktop-extras-was:            app.toplevel.sendClose();
    }

    property real flash

    // Drop the phone first so it isn't in the picture
    property var recordArgs: []

    function record(args: var): void {
        recordArgs = args;
        close();
        recordDelay.restart();
    }

    Timer {
        id: recordDelay

        interval: 700
        onTriggered: Recorder.start(root.recordArgs)
    }

    function doFlash(): void {
        flashAnim.restart();
    }

    function takePhoto(): void {
        close();
        shutter.restart();
    }

    visible: offsetScale < 1
    anchors.bottomMargin: (-implicitHeight - 30) * offsetScale
    implicitWidth: 356
    implicitHeight: Math.min(680, screen.height - Config.border.thickness * 2 - 20)

    onHoveredChanged: {
        if (hovered) {
            closeDelay.stop();
            if (!popouts?.hasCurrent)
                screenState.phone = true;
        } else if (!pinned && shouldBeActive) {
            closeDelay.restart();
        }
    }

    // caelestia shell phone toggle   (also: open, close)
    IpcHandler {
        function toggle(): void {
            root.openedByCommand = !root.screenState.phone;
            root.screenState.phone = !root.screenState.phone;
        }
        function open(): void {
            root.openedByCommand = !root.screenState.phone;
            root.screenState.phone = true;
        }
        function close(): void {
            root.screenState.phone = false;
        }

        enabled: PhoneSettings.phoneEnabled && Hypr.focusedMonitor?.name === root.screen.name // desktop-extras-was:        enabled: Hypr.focusedMonitor?.name === root.screen.name // the screen you're on
        target: "phone"
    }

    property bool openedByCommand

    onShouldBeActiveChanged: {
        if (!shouldBeActive) {
            pinned = false;
        } else if (openedByCommand) {
            pinned = true; // opened by the command: stays until you close it
            openedByCommand = false;
        }
    }

    Behavior on offsetScale {
        NumberAnimation {
            duration: 550
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.38, 1.21, 0.22, 1, 1, 1]
        }
    }

    Timer {
        id: shutter

        interval: 700
        onTriggered: capture.running = true
    }

    Process {
        id: capture

        command: ["sh", "-c", 'd="$HOME/Pictures/Screenshots"; mkdir -p "$d" || exit 1; f="$d/phone-$(date +%Y%m%d-%H%M%S).png"; grim -o "$1" "$f" || exit 1; wl-copy < "$f" >/dev/null 2>&1; exit 0', "sh", root.screen.name]
        onExited: code => {
            if (code === 0) {
                flashAnim.restart();
                Toaster.toast("Photo taken", "Saved to Pictures/Screenshots and copied", "photo_camera");
            } else {
                Toaster.toast("Photo failed", "Check that grim is installed", "no_photography");
            }
        }
    }

    SequentialAnimation {
        id: flashAnim

        PropertyAction {
            target: root
            property: "flash"
            value: 1
        }
        PauseAnimation {
            duration: 90
        }
        NumberAnimation {
            target: root
            property: "flash"
            to: 0
            duration: 450
            easing.type: Easing.OutCubic
        }
    }

    // Full-screen white flash that clicks pass straight through
    LazyLoader {
        active: root.flash > 0

        PanelWindow {
            screen: root.screen
            color: Qt.rgba(1, 1, 1, root.flash)
            mask: Region {}
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "phone-flash"

            anchors.top: true
            anchors.bottom: true
            anchors.left: true
            anchors.right: true
        }
    }

    Timer {
        id: closeDelay

        interval: 400
        onTriggered: {
            if (!root.hovered && !root.pinned)
                root.screenState.phone = false;
        }
    }

    Loader {
        anchors.fill: parent
        active: root.shouldBeActive || root.visible

        sourceComponent: Content {
            wrapper: root
        }
    }
}
