pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Caelestia.Config
import qs.services

// Icons on the desktop, from your Desktop folder or any folder you pick. Drag them anywhere: when you let go
// they snap to the nearest free spot of an invisible grid, like on KDE or Windows (or stay put if snapping is off).
Scope {
    id: root

    readonly property var py: decodeURIComponent(Qt.resolvedUrl("deskicons.py").toString().replace("file://", ""))
    readonly property real sz: Number(ExtrasState.diSize) * Math.round(Number(ExtrasState.diMult))
    readonly property real cw: Math.round(sz + Math.max(28, sz * 0.5))
    readonly property real ch: Math.round(sz + (ExtrasState.diLabels ? 44 : 20))
    property var items: []
    property bool trashFull: false
    property string binIcon: ""
    property string binFullIcon: ""
    property string lastText: ""
    readonly property var bin: ({"id": "__bin__", "name": "Recycle Bin", "icon": trashFull ? (binFullIcon || "user-trash-full") : (binIcon || "user-trash"), "kind": "bin", "path": "trash:///"})
    readonly property var all: ExtrasState.diBin ? items.concat([bin]) : items
    property var saved: ({})
    property var local: ({})
    property bool dragging: false
    property bool hovering: false
    property bool bounce: false

    // Front mode: windows in the same layer stack in the order they appeared, so the icons are
    // mapped again shortly after start to come back on top of the widgets and visualisers that appeared after them
    Timer {
        interval: 120
        running: root.bounce
        onTriggered: root.bounce = false
    }

    // twice after the shell starts, when the other widgets and visualisers have appeared
    Timer {
        interval: 5000
        running: ExtrasState.diOn && ExtrasState.diFront
        onTriggered: root.bounce = true
    }

    Timer {
        interval: 14000
        running: ExtrasState.diOn && ExtrasState.diFront
        onTriggered: if (!root.dragging && !root.hovering)
            root.bounce = true
    }

    // the free area of the screen, so icons stay clear of the bar and the border
    function inset(side: string): real {
        if (!ExtrasState.diAvoid)
            return Number(ExtrasState.diBarGap);
        const barW = Tokens.sizes.bar.innerWidth + Math.max(Tokens.padding.small, Config.border.thickness);
        return Number(ExtrasState.diBarGap) + (ExtrasState.barSide === side ? barW : Config.border.thickness);
    }

    function clampX(x: real, W: real): real {
        return Math.max(inset("left"), Math.min(W - inset("right") - cw, x));
    }

    function clampY(y: real, H: real): real {
        return Math.max(inset("top"), Math.min(H - inset("bottom") - ch, y));
    }

    function cellOf(p: var, W: real, H: real): var {
        return [Math.max(0, Math.round((p[0] - inset("left")) / cw)), Math.max(0, Math.round((p[1] - inset("top")) / ch))];
    }

    function dims(W: real, H: real): var {
        return [Math.max(1, Math.floor((W - inset("left") - inset("right")) / cw)), Math.max(1, Math.floor((H - inset("top") - inset("bottom")) / ch))];
    }

    // where every icon is: saved spots first (snapped when snapping is on), then the rest fill free cells top down, left to right
    function resolve(W: real, H: real): var {
        const out = {};
        const d = dims(W, H);
        const taken = {};
        const snap = ExtrasState.diSnap;
        const key = (c, r) => c + "," + r;
        for (const it of all) {
            const p = local[it.id] ?? saved[it.id];
            if (!p)
                continue;
            if (!snap) {
                out[it.id] = [clampX(p[0], W), clampY(p[1], H)];
                continue;
            }
            let c = cellOf(p, W, H);
            c = [Math.min(d[0] - 1, c[0]), Math.min(d[1] - 1, c[1])];
            if (taken[key(c[0], c[1])]) {
                let best = null, bd = 1e9;
                for (let cc = 0; cc < d[0]; cc++)
                    for (let rr = 0; rr < d[1]; rr++) {
                        if (taken[key(cc, rr)])
                            continue;
                        const dd = (cc - c[0]) * (cc - c[0]) + (rr - c[1]) * (rr - c[1]);
                        if (dd < bd) {
                            bd = dd;
                            best = [cc, rr];
                        }
                    }
                if (best)
                    c = best;
            }
            taken[key(c[0], c[1])] = true;
            out[it.id] = [inset("left") + c[0] * cw, inset("top") + c[1] * ch];
        }
        let col = 0, row = 0;
        for (const it of all) {
            if (out[it.id])
                continue;
            while (taken[key(col, row)]) {
                row++;
                if (row >= d[1]) {
                    row = 0;
                    col++;
                }
            }
            taken[key(col, row)] = true;
            out[it.id] = [inset("left") + col * cw, inset("top") + row * ch];
        }
        return out;
    }

    function refresh(): void {
        if (!lister.running)
            lister.running = true;
    }

    function open(it: var): void {
        if (it.kind === "bin")
            Quickshell.execDetached(["gio", "open", "trash:///"]);
        else if (it.kind === "app")
            Quickshell.execDetached(["gio", "launch", it.path]);
        else
            Quickshell.execDetached(["xdg-open", it.path]);
    }

    Process {
        id: lister

        command: ["python3", root.py, "list", ExtrasState.diFolder, ExtrasState.diPath, ExtrasState.diIconTheme]
        stdout: StdioCollector {
            onStreamFinished: {
                // only when something changed: replacing the list rebuilds every icon, which drops a hover or a drag
                if (text === root.lastText)
                    return;
                try {
                    const j = JSON.parse(text);
                    root.lastText = text;
                    root.trashFull = j.trash === true;
                    root.binIcon = j.binIcon ?? "";
                    root.binFullIcon = j.binFullIcon ?? "";
                    root.items = j.items;
                    root.saved = j.pos;
                    root.local = ({});
                } catch (e) {}
            }
        }
    }

    Timer {
        id: binRefresh

        interval: 700
        onTriggered: root.refresh()
    }

    // one read when the icons start, then again only when a file appears in or leaves the folder (or the trash)
    Timer {
        interval: 300
        running: ExtrasState.diOn && !ExtrasState.ultraPerf
        onTriggered: {
            root.refresh();
            root.startWatch();
        }
    }

    function startWatch(): void {
        watcher.running = false;
        watcher.command = ["python3", root.py, "watch", ExtrasState.diFolder, ExtrasState.diPath];
        watcher.running = ExtrasState.diOn && !ExtrasState.ultraPerf;
    }

    Process {
        id: watcher

        stdout: SplitParser {
            onRead: line => {
                if (!root.dragging)
                    root.refresh();
            }
        }
        onExited: if (ExtrasState.diOn)
            restartWatch.restart()
    }

    Timer {
        id: restartWatch

        interval: 3000
        onTriggered: root.startWatch()
    }

    Connections {
        target: ExtrasState

        function onDiFolderChanged(): void {
            root.lastText = "";
            root.refresh();
            root.startWatch();
        }

        function onDiIconThemeChanged(): void {
            root.lastText = "";
            root.refresh();
        }

        function onDiPathChanged(): void {
            root.lastText = "";
            root.refresh();
            root.startWatch();
        }

        function onDiResetChanged(): void {
            if (!ExtrasState.diReset)
                return;
            Quickshell.execDetached(["python3", root.py, "forget"]);
            root.local = ({});
            root.saved = ({});
            ExtrasState.diReset = false;
        }
    }

    Variants {
        model: ExtrasState.diOn && !root.bounce && !ExtrasState.ultraPerf && Quickshell.screens.length ? [Quickshell.screens[0]] : []

        PanelWindow {
            id: win

            required property var modelData
            readonly property int lz: Math.round(Number(ExtrasState.diLayer))
            readonly property var places: root.resolve(width, height)
            property string selected: ""

            screen: modelData
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: lz <= 3 ? WlrLayer.Bottom : lz === 4 ? WlrLayer.Top : WlrLayer.Overlay
            WlrLayershell.namespace: "caelestia-desktop-icons"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            // only the icons take the mouse, everything else goes to what is underneath
            // while an icon is being dragged the whole screen takes the mouse, so the drag cannot be lost
            // when the pointer leaves the icon's own box
            mask: Region {
                regions: root.dragging ? [fullRegion] : rects.instances
            }

            Region {
                id: fullRegion

                x: 0
                y: 0
                width: win.width
                height: win.height
            }

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            Variants {
                id: rects

                model: root.all

                Region {
                    required property var modelData
                    readonly property var p: win.places[modelData.id] ?? [-1000, -1000]

                    x: p[0]
                    y: p[1]
                    width: root.cw
                    height: root.ch
                }
            }

            Repeater {
                model: root.all

                Item {
                    id: ic

                    required property var modelData
                    readonly property var spot: win.places[modelData.id] ?? [-1000, -1000]
                    onHotChanged: root.hovering = ma.containsMouse
                    readonly property bool overBin: modelData.kind === "bin" && root.dragging
                    readonly property bool hot: ma.containsMouse || overBin || win.selected === modelData.id
                    readonly property real r: root.sz * Number(ExtrasState.diRadius)
                    readonly property string fb: modelData.kind === "dir" ? "folder" : modelData.kind === "bin" ? "user-trash" : modelData.kind === "app" ? "application-x-executable" : "text-x-generic"
                    readonly property string src: modelData.icon.startsWith("/") ? "file://" + modelData.icon : Quickshell.iconPath(modelData.icon, fb)
                    property bool dragging: false
                    property real dx: 0
                    property real dy: 0

                    x: dragging ? dx : spot[0]
                    y: dragging ? dy : spot[1]
                    width: root.cw
                    height: root.ch
                    z: dragging ? 100 : ma.containsMouse ? 50 : 1

                    Behavior on x {
                        enabled: !ic.dragging
                        NumberAnimation { duration: 170; easing.type: Easing.OutCubic }
                    }

                    Behavior on y {
                        enabled: !ic.dragging
                        NumberAnimation { duration: 170; easing.type: Easing.OutCubic }
                    }

                    Item {
                        id: body

                        anchors.fill: parent
                        transformOrigin: Item.Top
                        scale: ma.containsMouse || ic.dragging ? Number(ExtrasState.diMag) : 1

                        Behavior on scale {
                            NumberAnimation { duration: 160; easing.type: Easing.OutBack; easing.overshoot: 1.8 }
                        }

                        // highlight: a rounded plate behind the icon and its name
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 2
                            radius: Math.max(6, ic.r)
                            visible: ExtrasState.diHighlight
                            opacity: ic.hot ? 1 : 0
                            color: Qt.alpha(Colours.palette.m3primary, win.selected === ic.modelData.id ? 0.34 : 0.22)
                            border.width: 1
                            border.color: Qt.alpha(Colours.palette.m3primary, 0.7)

                            Behavior on opacity {
                                NumberAnimation { duration: 120 }
                            }
                        }

                        // optional tile behind the icon
                        Rectangle {
                            x: (parent.width - root.sz) / 2
                            y: 8
                            width: root.sz
                            height: root.sz
                            radius: ic.r
                            visible: ExtrasState.diPlate
                            color: Qt.alpha(Colours.palette.m3surfaceContainerHigh, 0.78)
                        }

                        Item {
                            id: pic

                            x: (parent.width - root.sz) / 2
                            y: 8
                            width: root.sz
                            height: root.sz
                            layer.enabled: ExtrasState.diRadius > 0 && !ExtrasState.diPlate
                            layer.effect: MultiEffect {
                                maskEnabled: true
                                maskSource: maskItem
                                maskThresholdMin: 0.5
                                maskSpreadAtMin: 1.0
                            }

                            Image {
                                anchors.fill: parent
                                anchors.margins: ExtrasState.diPlate ? root.sz * 0.14 : 0
                                source: ic.src
                                sourceSize.width: Math.round(root.sz * 2)
                                sourceSize.height: Math.round(root.sz * 2)
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                                asynchronous: true
                            }
                        }

                        Item {
                            id: maskItem

                            x: pic.x
                            y: pic.y
                            width: root.sz
                            height: root.sz
                            visible: false
                            layer.enabled: true

                            Rectangle {
                                anchors.fill: parent
                                radius: ic.r
                            }
                        }

                        Text {
                            visible: ExtrasState.diLabels
                            x: 3
                            y: pic.y + root.sz + 4
                            width: parent.width - 6
                            height: parent.height - y - 3
                            text: ic.modelData.name
                            color: "white"
                            font.pixelSize: Math.max(11, Math.min(15, Math.round(root.sz * 0.24)))
                            font.family: "Rubik"
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignTop
                            wrapMode: Text.Wrap
                            elide: Text.ElideRight
                            maximumLineCount: 2
                            style: Text.Outline
                            styleColor: "#cc000000"
                        }
                    }

                    // right click the bin for this
                    Rectangle {
                        id: menu

                        property bool shown: false

                        visible: shown && ic.modelData.kind === "bin"
                        x: ic.width / 2 - width / 2
                        y: (ic.height - height) / 2
                        z: 200
                        width: Math.min(root.cw - 4, mt.implicitWidth + 24)
                        height: 34
                        radius: 17
                        color: Colours.palette.m3primaryContainer

                        Text {
                            id: mt

                            anchors.centerIn: parent
                            text: "Empty bin"
                            color: Colours.palette.m3onPrimaryContainer
                            font.pixelSize: 13
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                Quickshell.execDetached(["gio", "trash", "--empty"]);
                                menu.shown = false;
                                root.lastText = "";
                                binRefresh.restart();
                            }
                        }
                    }

                    MouseArea {
                        id: ma

                        property real gx: 0
                        property real gy: 0
                        property bool moved: false

                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: ic.dragging ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                        onPressed: m => {
                            win.selected = ic.modelData.id;
                            const p = mapToItem(win.contentItem, m.x, m.y);
                            gx = p.x - ic.x;
                            gy = p.y - ic.y;
                            moved = false;
                        }
                        onPositionChanged: m => {
                            if (!pressed || ExtrasState.diLock || !(pressedButtons & Qt.LeftButton))
                                return;
                            const p = mapToItem(win.contentItem, m.x, m.y);
                            if (!moved && Math.abs(p.x - gx - ic.x) + Math.abs(p.y - gy - ic.y) < 6)
                                return;
                            if (!moved) {
                                moved = true;
                                ic.dragging = true;
                                root.dragging = true;
                            }
                            ic.dx = root.clampX(p.x - gx, win.width);
                            ic.dy = root.clampY(p.y - gy, win.height);
                        }
                        onReleased: {
                            if (ic.dragging) {
                                const bp = win.places["__bin__"];
                                const cx = ic.dx + root.cw / 2, cy = ic.dy + root.ch / 2;
                                if (ExtrasState.diBin && ic.modelData.kind !== "bin" && bp && cx >= bp[0] && cx <= bp[0] + root.cw && cy >= bp[1] && cy <= bp[1] + root.ch) {
                                    Quickshell.execDetached(["gio", "trash", ic.modelData.path]);
                                    ic.dragging = false;
                                    root.dragging = false;
                                    root.lastText = "";
                                    binRefresh.restart();
                                    return;
                                }
                                const l = Object.assign({}, root.local);
                                l[ic.modelData.id] = [ic.dx, ic.dy];
                                root.local = l;
                                ic.dragging = false;
                                root.dragging = false;
                                // remember the spot it settled on
                                settle.restart();
                            }
                        }
                        onClicked: m => {
                            if (m.button === Qt.RightButton && ic.modelData.kind === "bin") {
                                menu.shown = !menu.shown;
                                return;
                            }
                            if (!moved && ExtrasState.diSingle)
                                root.open(ic.modelData);
                        }
                        onDoubleClicked: if (!ExtrasState.diSingle)
                            root.open(ic.modelData)
                    }
                }
            }

            Timer {
                id: settle

                interval: 220
                onTriggered: {
                    // save where each moved icon ended up after snapping
                    for (const id of Object.keys(root.local)) {
                        const p = win.places[id];
                        if (p)
                            Quickshell.execDetached(["python3", root.py, "save", id, String(Math.round(p[0])), String(Math.round(p[1]))]);
                    }
                    const s = Object.assign({}, root.saved);
                    for (const id of Object.keys(root.local))
                        s[id] = win.places[id];
                    root.saved = s;
                    root.local = ({});
                }
            }
        }
    }
}
