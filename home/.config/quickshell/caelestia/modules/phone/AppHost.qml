// A small Wayland display of the phone's own, running inside the shell. Apps
// started from the phone connect to it, so they draw inside the phone screen.
pragma ComponentBehavior: Bound

import QtQuick
import QtTest
import QtWayland.Compositor
import QtWayland.Compositor.XdgShell
import Quickshell

Item {
    id: root

    property string socket
    property size appSize: Qt.size(316, 560)
    property var apps: [] // {surface, toplevel}

    signal opened(var app)

    function resize(app: var): void {
        if (appSize.width > 0 && appSize.height > 0)
            app.toplevel.sendMaximized(appSize);
    }

    onAppSizeChanged: apps.forEach(resize)

    WaylandCompositor {
        id: compositor

        socketName: root.socket
        // US layout minus the numpad twins Qt would otherwise pick for - / = .
        defaultSeat.keymap.layout: "caelestia_phone"

        WaylandOutput {
            compositor: compositor
            window: root.Window.window
            sizeFollowsWindow: true
        }

        XdgShell {
            onToplevelCreated: (toplevel, xdgSurface) => {
                const app = {
                    pid: xdgSurface.surface.client?.processId ?? 0, surface: xdgSurface, // desktop-extras-was:                    surface: xdgSurface,
                    toplevel: toplevel
                };
                xdgSurface.surface.surfaceDestroyed.connect(() => root.apps = root.apps.filter(a => a !== app));
                root.resize(app);
                root.apps = [...root.apps, app];
                root.opened(app);
            }
        }

        // No title bars or borders: the phone is the frame
        XdgDecorationManagerV1 {
            preferredMode: XdgToplevel.ServerSideDecoration
        }

        // Tells us when a text box is being typed in
        TextInputManager {}
        TextInputManagerV3 {}
    }

    // ---- Typing from the on-screen keyboard ----
    readonly property string plain: "`1234567890-=[]\\;',./"
    readonly property string shifted: "~!@#$%^&*()_+{}|:\"<>?"

    TestEvent {
        id: events
    }

    function textBox(item: Item): bool {
        return item.inputMethodQuery(Qt.ImEnabled, 0) === true;
    }

    function type(item: Item, c: string): void {
        if (c.length !== 1)
            return;
        item.forceActiveFocus();
        item.takeFocus();
        const seat = compositor.defaultSeat;
        if (textBox(item) && seat.sendUnicodeKeyPressEvent !== undefined) {
            seat.sendUnicodeKeyPressEvent(c.charCodeAt(0));
            seat.sendUnicodeKeyReleaseEvent(c.charCodeAt(0));
            return;
        }
        // A real key event, so Qt applies Shift. (keyClickChar: keyClick
        // aborts on keys it has no character for.)
        const i = shifted.indexOf(c);
        if (i >= 0)
            events.keyClickChar(plain[i], Qt.ShiftModifier, -1);
        else
            events.keyClickChar(c.toLowerCase(), c !== c.toLowerCase() ? Qt.ShiftModifier : Qt.NoModifier, -1);
    }

    function press(item: Item, key: int): void {
        item.forceActiveFocus();
        item.takeFocus();
        if (textBox(item)) {
            compositor.defaultSeat.sendKeyEvent(key, true);
            compositor.defaultSeat.sendKeyEvent(key, false);
        } else {
            events.keyClick(key, Qt.NoModifier, -1);
        }
    }

    // ---- Starting apps ----
    function launch(entry: var): void {
        const id = String(entry.id).replace(/[^A-Za-z0-9._-]/g, "_");
        const profile = `${Quickshell.env("HOME")}/.local/share/caelestia-phone/${id}`;
        const command = [...entry.command];
        const name = `${command[0].split("/").pop()} ${id}`.toLowerCase();
        const wayland = ["--ozone-platform=wayland", "--enable-wayland-ime", "--wayland-text-input-version=3"];

        // Browsers hand new windows to the copy already running, so the phone gets its own profile
        if (/chrom|brave|vivaldi|msedge|microsoft-edge|opera|thorium/.test(name))
            command.splice(1, 0, ...wayland, "--disable-gpu", "--no-first-run", `--user-data-dir=${profile}`);
        else if (/firefox|librewolf|zen|floorp|waterfox/.test(name))
            command.splice(1, 0, "--no-remote", "--profile", profile);
        else if (/discord|vesktop|code|codium|obsidian|spotify|slack|element/.test(name))
            command.splice(1, 0, ...wayland);

        const options = {
            command: ["sh", "-c", 'mkdir -p "$1" && shift && exec "$@"', "sh", profile, ...command],
            environment: {
                WAYLAND_DISPLAY: socket,
                DISPLAY: null,
                HYPRLAND_INSTANCE_SIGNATURE: null,
                GTK_IM_MODULE: null,
                QT_IM_MODULE: null,
                GDK_BACKEND: "wayland",
                QT_QPA_PLATFORM: "wayland",
                QT_WAYLAND_DISABLE_WINDOWDECORATION: "1",
                SDL_VIDEODRIVER: "wayland",
                MOZ_ENABLE_WAYLAND: "1",
                ELECTRON_OZONE_PLATFORM_HINT: "wayland"
            }
        };
        if (entry.workingDirectory)
            options.workingDirectory = entry.workingDirectory;
        Quickshell.execDetached(options);
    }
}
