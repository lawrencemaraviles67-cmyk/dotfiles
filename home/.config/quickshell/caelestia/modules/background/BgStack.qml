import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Caelestia.Config
import qs.components
import qs.services
import qs.modules.launcher

// Everything drawn on the desktop background by the extras: up to five visualiser layers and the desktop widgets.
// Each one has a layer from 1 (lowest) to 5 (highest) and they are stacked by it.
Item {
    id: root

    property Item backdrop: root

    readonly property bool vizOn: ExtrasState.vz && !ExtrasState.ultraPerf && !(ExtrasState.vizAutoHide && ExtrasState.windowsOpen)
    property real cpu: 0
    property real mem: 0
    property real disk: 0
    property var lastCpu: null
    readonly property var player: Players.active
    property date now: new Date()

    property string gfPath: ""
    readonly property string choice: ExtrasState.wgFont
    readonly property string fam: {
        if (choice === "google" || presetFonts[choice])
            return gfl.status === FontLoader.Ready ? gfl.name : Qt.application.font.family;
        if (choice === "custom")
            return ExtrasState.wgFontFile ? (cfl.status === FontLoader.Ready ? cfl.name : Qt.application.font.family) : (ExtrasState.wgFontName || Qt.application.font.family);
        return Qt.application.font.family;
    }

    function pick(mode: string, hex: string, fallback: color): color {
        const p = Colours.palette;
        switch (mode) {
        case "primary":
            return p.m3primary;
        case "secondary":
            return p.m3secondary;
        case "tertiary":
            return p.m3tertiary;
        case "white":
            return "#ffffff";
        case "black":
            return "#000000";
        case "custom":
            return /^#?[0-9a-fA-F]{6,8}$/.test(hex) ? (hex.startsWith("#") ? hex : "#" + hex) : fallback;
        }
        return fallback;
    }

    readonly property color txtC: pick(ExtrasState.wgText, ExtrasState.wgTextHex, Colours.palette.m3onSurface)
    readonly property color subC: ExtrasState.wgText === "theme" ? Colours.palette.m3onSurfaceVariant : Qt.alpha(txtC, 0.72)
    readonly property color accC: pick(ExtrasState.wgAccent, ExtrasState.wgAccentHex, Colours.palette.m3primary)
    readonly property color onAcc: ExtrasState.wgAccent === "primary" ? Colours.palette.m3onPrimary : (accC.hslLightness > 0.55 ? "#000000" : "#ffffff")

    FontLoader {
        id: gfl

        source: root.gfPath ? "file://" + root.gfPath : ""
    }

    FontLoader {
        id: cfl

        source: ExtrasState.wgFontFile ? "file://" + ExtrasState.wgFontFile.replace(/^file:\/\//, "") : ""
    }

    // Rubik and any Google font are downloaded once and then loaded from the file
    readonly property var presetFonts: ({"rubik": "Rubik", "orbitron": "Orbitron", "pacifico": "Pacifico", "bebas": "Bebas Neue", "space": "Space Grotesk", "caveat": "Caveat", "mono": "JetBrains Mono"})
    readonly property string gName: choice === "google" ? ExtrasState.wgGoogle : (presetFonts[choice] ?? "")

    // One download at a time. If you click another font while one is downloading, the answer of the old one
    // is thrown away and the newest choice is fetched, so a late reply can never put the wrong font on.
    property string gReq: ""

    function fetchFont(): void {
        if (!gName) {
            gfPath = "";
            return;
        }
        if (gdl.running)
            return;
        gReq = gName;
        gdl.command = ["bash", Quickshell.shellPath("modules/gfont.sh"), gReq];
        gdl.running = true;
    }

    onGNameChanged: {
        gfPath = "";
        fetchFont();
    }
    Component.onCompleted: fetchFont()

    Process {
        id: gdl

        stdout: StdioCollector {
            onStreamFinished: {
                if (root.gReq === root.gName)
                    root.gfPath = text.trim();
            }
        }
        onRunningChanged: {
            if (!running && root.gReq !== root.gName)
                root.fetchFont();
        }
    }

    // ----- where each widget goes: free, tiled (never overlapping) or on a grid
    readonly property var wnames: ["clock", "cal", "gif", "sys", "vol", "media", "viz"]
    readonly property real barW: Tokens.sizes.bar.innerWidth + Math.max(Tokens.padding.small, Config.border.thickness)
    readonly property bool caps: ExtrasState.wgCaps

    // the space the bar and the screen border take, so widgets never sit under them
    function ins(side: string): real {
        if (ExtrasState.wg_edge)
            return 0;
        return 24 + (ExtrasState.barSide === side ? barW : Config.border.thickness);
    }

    function cellW(W: real): real {
        return Math.max(40, (W - ins("left") - ins("right")) / Math.max(1, Math.round(ExtrasState.wg_gridCols)) - ExtrasState.wg_gap);
    }

    function cellH(H: real): real {
        return Math.max(40, (H - ins("top") - ins("bottom")) / Math.max(1, Math.round(ExtrasState.wg_gridRows)) - ExtrasState.wg_gap);
    }

    // widgets in the order they should be tiled: smaller "tiling order" first, ties keep the usual order
    function tileOrder(): var {
        return wnames.filter(k => ExtrasState["wg_" + k + "_on"]).map((k, i) => ({
                    "k": k,
                    "o": Number(ExtrasState["wg_" + k + "_order"]),
                    "i": i
                })).sort((a, b) => a.o - b.o || a.i - b.i).map(e => e.k);
    }

    // grid cell for every widget. Two widgets that want the same place, or that would overlap, never share it:
    // the later one moves to the nearest free cell
    function gridAssign(W: real, H: real): var {
        const cols = Math.max(1, Math.round(ExtrasState.wg_gridCols)), rows = Math.max(1, Math.round(ExtrasState.wg_gridRows));
        const gap = Number(ExtrasState.wg_gap), cw = cellW(W) + gap, ch = cellH(H) + gap;
        const taken = {};
        const out = {};
        for (const k of wnames) {
            if (!ExtrasState["wg_" + k + "_on"])
                continue;
            const sc = Number(ExtrasState["wg_" + k + "_scale"]);
            const spanX = ExtrasState.wg_gridFill ? 1 : Math.min(cols, Math.max(1, Math.ceil(Number(ExtrasState["wg_" + k + "_w"]) * sc / cw)));
            const spanY = ExtrasState.wg_gridFill ? 1 : Math.min(rows, Math.max(1, Math.ceil(Number(ExtrasState["wg_" + k + "_h"]) * sc / ch)));
            const wantX = Math.max(1, Math.min(cols, Math.round(Number(ExtrasState["wg_" + k + "_gx"])))), wantY = Math.max(1, Math.min(rows, Math.round(Number(ExtrasState["wg_" + k + "_gy"]))));
            const fits = (x, y) => {
                if (x + spanX - 1 > cols || y + spanY - 1 > rows)
                    return false;
                for (let i = 0; i < spanX; i++)
                    for (let j = 0; j < spanY; j++)
                        if (taken[(x + i) + "," + (y + j)])
                            return false;
                return true;
            };
            let best = null, bestD = 1e9;
            for (let y = 1; y <= rows; y++)
                for (let x = 1; x <= cols; x++) {
                    if (!fits(x, y))
                        continue;
                    const d = Math.abs(x - wantX) + Math.abs(y - wantY);
                    if (d < bestD) {
                        bestD = d;
                        best = [x, y];
                    }
                }
            if (!best)
                best = [wantX, wantY];
            for (let i = 0; i < spanX; i++)
                for (let j = 0; j < spanY; j++)
                    taken[(best[0] + i) + "," + (best[1] + j)] = true;
            out[k] = best;
        }
        return out;
    }

    function place(name: string, W: real, H: real, w: real, h: real): var {
        const L = ins("left"), T = ins("top"), R = ins("right"), B = ins("bottom"), gap = Number(ExtrasState.wg_gap);
        const mode = ExtrasState.wg_mode;
        if (mode === "grid") {
            const g = gridAssign(W, H)[name] ?? [1, 1];
            return [L + (g[0] - 1) * (cellW(W) + gap) + gap / 2, T + (g[1] - 1) * (cellH(H) + gap) + gap / 2];
        }
        if (mode === "tile") {
            let x = L, y = T, rowH = 0;
            for (const k of tileOrder()) {
                const sc = Number(ExtrasState["wg_" + k + "_scale"]);
                const kw = Math.ceil(Number(ExtrasState["wg_" + k + "_w"]) * sc), kh = Math.ceil(Number(ExtrasState["wg_" + k + "_h"]) * sc);
                if (x > L && x + kw > W - R) {
                    x = L;
                    y += rowH + gap;
                    rowH = 0;
                }
                if (k === name)
                    return [x, y];
                x += kw + gap;
                rowH = Math.max(rowH, kh);
            }
            return [L, T];
        }
        return [L + Number(ExtrasState["wg_" + name + "_x"]) * Math.max(0, W - L - R - w), T + Number(ExtrasState["wg_" + name + "_y"]) * Math.max(0, H - T - B - h)];
    }

    LauncherAudio {
        id: audioSrc

        active: root.vizOn || ((ExtrasState.wg_media_on && ExtrasState.wg_media_bars || ExtrasState.wg_viz_on) && !ExtrasState.ultraPerf)
    }

    // layers 4 and 5 are drawn by FrontViz in windows above your windows; 1 to 3 are drawn here
    Item {
        id: vzBox

        anchors.fill: parent

        Repeater {
            model: 5

            Item {
                required property int index

                anchors.fill: parent
                visible: Math.round(Number(ExtrasState["vzZ_" + (index + 1)])) <= 3
                z: Math.round(Number(ExtrasState["vzZ_" + (index + 1)]))

                VizLayers {
                    idx: parent.index + 1
                    audio: audioSrc
                    anchors.fill: parent
                }
            }
        }
    }

    BlendFx {
        source: vzBox
        backdrop: root.backdrop
        mode: ExtrasState.vzBlend
        amount: ExtrasState.vzBlendAmt
    }

    Timer {
        interval: 1000
        repeat: true
        running: ExtrasState.wg_clock_on || ExtrasState.wg_cal_on
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    // ----- clock
    WCard {
        tiler: root
        name: "clock"
        cw: Number(ExtrasState.wg_clock_w)
        ch: Number(ExtrasState.wg_clock_h)

        content: Component {
            Item {
                id: ck

                readonly property string mode: ExtrasState.wg_clock_mode

                anchors.fill: parent

                Column {
                    id: dig

                    anchors.centerIn: parent
                    visible: ck.mode !== "analog"
                    spacing: 4
                    scale: Math.min(ck.width / 340, ck.height / (ck.mode === "both" ? 150 : 100), ck.width / Math.max(1, dig.implicitWidth + 12), ck.height / Math.max(1, dig.implicitHeight + 8))
                    layer.enabled: ExtrasState.wg_clock_glow
                    layer.effect: MultiEffect {
                        shadowEnabled: true
                        shadowColor: root.accC
                        shadowBlur: 1
                        shadowOpacity: 0.85
                    }

                    Text {
                        id: tmText

                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: ck.mode !== "date"
                        text: Qt.formatTime(root.now, (ExtrasState.wg_clock_24h ? "HH:mm" : "h:mm") + (ExtrasState.wg_clock_secs ? ":ss" : "") + (ExtrasState.wg_clock_24h ? "" : " AP"))
                        color: root.txtC
                        font.pixelSize: 64
                        font.family: root.fam
                        font.capitalization: root.caps ? Font.AllUppercase : Font.MixedCase
                        font.weight: Font.DemiBold
                    }

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: ExtrasState.wg_clock_line && ck.mode === "both"
                        width: Math.max(40, tmText.width * Number(ExtrasState.wg_clock_lineLen))
                        height: Math.max(1, Number(ExtrasState.wg_clock_lineThick))
                        radius: height / 2
                        color: ExtrasState.wg_clock_lineAcc ? root.accC : root.txtC
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: ck.mode !== "time"
                        text: Qt.formatDate(root.now, ck.mode === "date" ? "dddd\nd MMMM yyyy" : "dddd, d MMMM")
                        horizontalAlignment: Text.AlignHCenter
                        color: ck.mode === "date" ? root.txtC : root.accC
                        font.pixelSize: ck.mode === "date" ? 46 : 20
                        font.family: root.fam
                        font.capitalization: root.caps ? Font.AllUppercase : Font.MixedCase
                        font.weight: ck.mode === "date" ? Font.DemiBold : Font.Normal
                    }
                }

                Canvas {
                    id: face

                    readonly property real d: Math.min(ck.width, ck.height) - 8

                    anchors.centerIn: parent
                    visible: ck.mode === "analog"
                    width: d
                    height: d
                    onPaint: {
                        const c = getContext("2d"), r = d / 2;
                        c.reset();
                        c.translate(r, r);
                        c.strokeStyle = Qt.alpha(root.txtC, 0.3);
                        c.lineWidth = 2;
                        c.beginPath();
                        c.arc(0, 0, r - 2, 0, 6.2832);
                        c.stroke();
                        for (let k = 0; k < 12; k++) {
                            const a = k * Math.PI / 6;
                            c.strokeStyle = root.txtC;
                            c.lineWidth = k % 3 === 0 ? 4 : 2;
                            c.beginPath();
                            c.moveTo(Math.sin(a) * (r - 8), -Math.cos(a) * (r - 8));
                            c.lineTo(Math.sin(a) * (r - (k % 3 === 0 ? 20 : 15)), -Math.cos(a) * (r - (k % 3 === 0 ? 20 : 15)));
                            c.stroke();
                        }
                        const t = root.now, h = (t.getHours() % 12 + t.getMinutes() / 60) * Math.PI / 6, m = (t.getMinutes() + t.getSeconds() / 60) * Math.PI / 30, s = t.getSeconds() * Math.PI / 30;
                        const hand = (a, len, w, col) => {
                            c.strokeStyle = col;
                            c.lineWidth = w;
                            c.lineCap = "round";
                            c.beginPath();
                            c.moveTo(0, 0);
                            c.lineTo(Math.sin(a) * len, -Math.cos(a) * len);
                            c.stroke();
                        };
                        hand(h, r * 0.5, 6, root.txtC);
                        hand(m, r * 0.75, 4, root.txtC);
                        if (ExtrasState.wg_clock_secs)
                            hand(s, r * 0.82, 2, root.accC);
                        c.fillStyle = root.accC;
                        c.beginPath();
                        c.arc(0, 0, 6, 0, 6.2832);
                        c.fill();
                    }

                    Connections {
                        function onNowChanged(): void {
                            face.requestPaint();
                        }

                        target: root
                    }

                    onVisibleChanged: if (visible)
                        requestPaint()
                }
            }
        }
    }

    // ----- calendar
    WCard {
        tiler: root
        name: "cal"
        cw: Number(ExtrasState.wg_cal_w)
        ch: Number(ExtrasState.wg_cal_h)

        content: Component {
            Item {
                id: calBox

                property int off: 0
                readonly property date base: new Date(root.now.getFullYear(), root.now.getMonth() + off, 1)
                readonly property bool wk: ExtrasState.wg_cal_weeks
                readonly property int cols: wk ? 8 : 7
                readonly property int first: ExtrasState.wg_cal_monday ? (base.getDay() + 6) % 7 : base.getDay()
                readonly property int days: new Date(base.getFullYear(), base.getMonth() + 1, 0).getDate()
                readonly property real cellH: Math.max(18, (height - 32 - 40 - 26) / 6)

                function isoWeek(y: int, m: int, d: int): int {
                    const t = new Date(Date.UTC(y, m, d));
                    const n = (t.getUTCDay() + 6) % 7;
                    t.setUTCDate(t.getUTCDate() - n + 3);
                    const f = new Date(Date.UTC(t.getUTCFullYear(), 0, 4));
                    return 1 + Math.round(((t - f) / 86400000 - 3 + (f.getUTCDay() + 6) % 7) / 7);
                }

                anchors.fill: parent
                anchors.margins: 16

                Row {
                    id: calHead

                    width: parent.width
                    height: 36

                    MaterialIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "chevron_left"
                        color: root.accC
                        fontStyle: Tokens.font.icon.size(24).build()

                        MouseArea {
                            anchors.fill: parent
                            onClicked: calBox.off--
                        }
                    }

                    Text {
                        width: parent.width - 60
                        anchors.verticalCenter: parent.verticalCenter
                        horizontalAlignment: Text.AlignHCenter
                        text: Qt.formatDate(calBox.base, "MMMM yyyy")
                        color: root.txtC
                        font.pixelSize: 20
                        font.family: root.fam
                        font.capitalization: root.caps ? Font.AllUppercase : Font.MixedCase
                        font.weight: Font.DemiBold

                        MouseArea {
                            anchors.fill: parent
                            onClicked: calBox.off = 0
                        }
                    }

                    MaterialIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "chevron_right"
                        color: root.accC
                        fontStyle: Tokens.font.icon.size(24).build()

                        MouseArea {
                            anchors.fill: parent
                            onClicked: calBox.off++
                        }
                    }
                }

                Grid {
                    anchors.top: calHead.bottom
                    anchors.topMargin: 6
                    columns: calBox.cols

                    Text {
                        visible: calBox.wk
                        width: calBox.width / calBox.cols
                        height: 26
                        horizontalAlignment: Text.AlignHCenter
                        text: "#"
                        color: root.subC
                        font.pixelSize: 12
                        font.family: root.fam
                        font.capitalization: root.caps ? Font.AllUppercase : Font.MixedCase
                    }

                    Repeater {
                        model: 7

                        Text {
                            required property int index
                            readonly property int dow: (index + (ExtrasState.wg_cal_monday ? 1 : 0)) % 7

                            width: calBox.width / calBox.cols
                            horizontalAlignment: Text.AlignHCenter
                            text: ["S", "M", "T", "W", "T", "F", "S"][dow]
                            color: ExtrasState.wg_cal_weekend && (dow === 0 || dow === 6) ? root.accC : root.subC
                            font.pixelSize: 13
                            font.family: root.fam
                            font.capitalization: root.caps ? Font.AllUppercase : Font.MixedCase
                            height: 26
                        }
                    }

                    Repeater {
                        model: 42 + (calBox.wk ? 6 : 0)

                        Item {
                            id: dayCell

                            required property int index
                            readonly property int idx: calBox.wk ? index - Math.floor(index / 8) - 1 : index
                            readonly property bool isWk: calBox.wk && index % 8 === 0
                            readonly property int row: calBox.wk ? Math.floor(index / 8) : Math.floor(index / 7)
                            readonly property int cellIdx: calBox.wk ? row * 7 + (index % 8) - 1 : index
                            readonly property int day: cellIdx - calBox.first + 1
                            readonly property bool real: !isWk && day >= 1 && day <= calBox.days
                            readonly property bool today: real && calBox.off === 0 && day === root.now.getDate()
                            readonly property int dow: (cellIdx % 7 + (ExtrasState.wg_cal_monday ? 1 : 0)) % 7

                            width: calBox.width / calBox.cols
                            height: calBox.cellH

                            Text {
                                anchors.centerIn: parent
                                visible: dayCell.isWk
                                text: calBox.isoWeek(calBox.base.getFullYear(), calBox.base.getMonth(), 1 + dayCell.row * 7 - calBox.first)
                                color: root.subC
                                font.pixelSize: 11
                                font.family: root.fam
                                font.capitalization: root.caps ? Font.AllUppercase : Font.MixedCase
                            }

                            Rectangle {
                                anchors.centerIn: parent
                                width: Math.min(32, dayCell.height - 2)
                                height: width
                                radius: width / 2
                                visible: dayCell.today
                                color: root.accC
                            }

                            Text {
                                anchors.centerIn: parent
                                visible: dayCell.real
                                text: dayCell.day
                                color: dayCell.today ? root.onAcc : (ExtrasState.wg_cal_weekend && (dayCell.dow === 0 || dayCell.dow === 6) ? root.accC : root.txtC)
                                font.pixelSize: 15
                                font.family: root.fam
                                font.capitalization: root.caps ? Font.AllUppercase : Font.MixedCase
                            }
                        }
                    }
                }
            }
        }
    }

    // ----- gif
    WCard {
        tiler: root
        name: "gif"
        cw: Number(ExtrasState.wg_gif_w)
        ch: Number(ExtrasState.wg_gif_h)

        content: Component {
            Item {
                anchors.fill: parent

                Rectangle {
                    anchors.fill: parent
                    radius: Number(ExtrasState.wg_gif_radius)
                    visible: ExtrasState.wg_gif_glow
                    color: "transparent"
                    border.width: 3
                    border.color: root.accC
                    layer.enabled: visible
                    layer.effect: MultiEffect {
                        shadowEnabled: true
                        shadowColor: root.accC
                        shadowBlur: 1
                        shadowOpacity: 0.9
                    }
                }

                AnimatedImage {
                    id: gif

                    anchors.fill: parent
                    anchors.margins: Number(ExtrasState.wg_gif_border)
                    visible: false
                    fillMode: ExtrasState.wg_gif_fit === "fit" ? Image.PreserveAspectFit : ExtrasState.wg_gif_fit === "stretch" ? Image.Stretch : Image.PreserveAspectCrop
                    asynchronous: true
                    playing: ExtrasState.wg_gif_on
                    source: ExtrasState.wg_gif_path ? "file://" + ExtrasState.wg_gif_path.replace(/^file:\/\//, "") : ""
                }

                Rectangle {
                    anchors.fill: parent
                    radius: Number(ExtrasState.wg_gif_radius)
                    visible: Number(ExtrasState.wg_gif_border) > 0
                    color: root.accC
                }

                ShaderEffect {
                    property variant src: gif
                    property real radius: Math.max(0, Number(ExtrasState.wg_gif_radius) - Number(ExtrasState.wg_gif_border))
                    property real dim: 1
                    property real sat: 1
                    property vector2d size: Qt.vector2d(width, height)

                    anchors.fill: gif
                    fragmentShader: Qt.resolvedUrl("rounded.frag.qsb")
                }

                Text {
                    anchors.centerIn: parent
                    visible: gif.status !== Image.Ready
                    text: ExtrasState.wg_gif_path ? "Cannot load the picture" : "Pick a GIF in Settings > Background > Widgets"
                    color: root.subC
                    font.pixelSize: 14
                    font.family: root.fam
                    font.capitalization: root.caps ? Font.AllUppercase : Font.MixedCase
                    width: parent.width - 30
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }
    }

    // ----- system monitor
    property real tempC: 0
    property real netDown: 0
    property real netUp: 0
    property var lastNet: null
    property var hist: []

    Process {
        id: poll

        command: ["sh", "-c", 'head -1 /proc/stat; grep -E "^(MemTotal|MemAvailable):" /proc/meminfo; echo "DISK $(df --output=pcent / | tail -1)"; echo "TEMP $(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null || echo 0)"; echo "NET $(awk \'NR>2 && $1!="lo:" {r+=$2; t+=$10} END {print r+0, t+0}\' /proc/net/dev)"']
        stdout: StdioCollector {
            onStreamFinished: {
                const L = text.split("\n");
                const c = (L[0] ?? "").trim().split(/\s+/).slice(1).map(Number);
                if (c.length >= 5) {
                    const total = c.reduce((a, b) => a + b, 0), idle = c[3] + (c[4] || 0);
                    if (root.lastCpu) {
                        const dt = total - root.lastCpu[0], di = idle - root.lastCpu[1];
                        if (dt > 0)
                            root.cpu = Math.max(0, Math.min(1, 1 - di / dt));
                    }
                    root.lastCpu = [total, idle];
                }
                let mt = 0, ma = 0;
                for (const l of L) {
                    if (l.startsWith("MemTotal"))
                        mt = parseInt(l.split(/\s+/)[1]);
                    else if (l.startsWith("MemAvailable"))
                        ma = parseInt(l.split(/\s+/)[1]);
                    else if (l.startsWith("DISK")) {
                        const d = parseInt(l.slice(4).replace("%", "").trim());
                        if (!isNaN(d))
                            root.disk = d / 100;
                    } else if (l.startsWith("TEMP"))
                        root.tempC = (parseInt(l.slice(4)) || 0) / 1000;
                    else if (l.startsWith("NET")) {
                        const n = l.slice(3).trim().split(" ").map(Number);
                        if (root.lastNet) {
                            root.netDown = Math.max(0, (n[0] - root.lastNet[0]) / 2);
                            root.netUp = Math.max(0, (n[1] - root.lastNet[1]) / 2);
                        }
                        root.lastNet = n;
                    }
                }
                if (mt > 0)
                    root.mem = 1 - ma / mt;
                const h = root.hist.slice(-39);
                h.push(root.cpu);
                root.hist = h;
            }
        }
    }

    Timer {
        interval: 2000
        repeat: true
        running: ExtrasState.wg_sys_on
        triggeredOnStart: true
        onTriggered: poll.running = true
    }

    function rate(b: real): string {
        if (b > 1048576)
            return (b / 1048576).toFixed(1) + " MB/s";
        return Math.round(b / 1024) + " KB/s";
    }

    WCard {
        tiler: root
        name: "sys"
        cw: Number(ExtrasState.wg_sys_w)
        ch: Number(ExtrasState.wg_sys_h)

        content: Component {
            Item {
                id: sysBox

                anchors.fill: parent

                Column {
                    anchors.centerIn: parent
                    spacing: 8
                    scale: Math.min(sysBox.width / 360, sysBox.height / (170 + (ExtrasState.wg_sys_graph ? 52 : 0) + ((ExtrasState.wg_sys_temp || ExtrasState.wg_sys_net) ? 28 : 0)))

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 18

                        Repeater {
                            model: [["CPU", "cpu"], ["RAM", "mem"], ["Disk", "disk"]]

                            Item {
                                id: gauge

                                required property var modelData
                                readonly property real v: root[modelData[1]]

                                width: 88
                                height: 110

                                Canvas {
                                    id: ring

                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: 88
                                    height: 88
                                    onPaint: {
                                        const c = getContext("2d");
                                        c.reset();
                                        c.lineWidth = 9;
                                        c.lineCap = "round";
                                        c.strokeStyle = Qt.alpha(root.txtC, 0.14);
                                        c.beginPath();
                                        c.arc(44, 44, 35, 0, Math.PI * 2);
                                        c.stroke();
                                        c.strokeStyle = gauge.v > 0.85 ? Colours.palette.m3error : root.accC;
                                        c.beginPath();
                                        c.arc(44, 44, 35, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * Math.max(0.01, gauge.v));
                                        c.stroke();
                                    }

                                    Connections {
                                        function onVChanged(): void {
                                            ring.requestPaint();
                                        }

                                        target: gauge
                                    }

                                    Text {
                                        anchors.centerIn: parent
                                        text: Math.round(gauge.v * 100) + "%"
                                        color: root.txtC
                                        font.pixelSize: 18
                                        font.family: root.fam
                                        font.capitalization: root.caps ? Font.AllUppercase : Font.MixedCase
                                        font.weight: Font.DemiBold
                                    }
                                }

                                Text {
                                    anchors.bottom: parent.bottom
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: gauge.modelData[0]
                                    color: root.subC
                                    font.pixelSize: 14
                                    font.family: root.fam
                                    font.capitalization: root.caps ? Font.AllUppercase : Font.MixedCase
                                }
                            }
                        }
                    }

                    Canvas {
                        id: spark

                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: ExtrasState.wg_sys_graph
                        width: 300
                        height: 44
                        onPaint: {
                            const c = getContext("2d"), h = root.hist;
                            c.reset();
                            if (h.length < 2)
                                return;
                            c.beginPath();
                            c.moveTo(0, height);
                            for (let i = 0; i < h.length; i++)
                                c.lineTo(i / 39 * width, height - 3 - h[i] * (height - 6));
                            c.lineTo((h.length - 1) / 39 * width, height);
                            c.closePath();
                            c.fillStyle = Qt.alpha(root.accC, 0.25);
                            c.fill();
                            c.beginPath();
                            for (let i = 0; i < h.length; i++)
                                c[i ? "lineTo" : "moveTo"](i / 39 * width, height - 3 - h[i] * (height - 6));
                            c.strokeStyle = root.accC;
                            c.lineWidth = 2;
                            c.lineJoin = "round";
                            c.stroke();
                        }

                        Connections {
                            function onHistChanged(): void {
                                spark.requestPaint();
                            }

                            target: root
                        }
                    }

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 22
                        visible: ExtrasState.wg_sys_temp || ExtrasState.wg_sys_net

                        Text {
                            visible: ExtrasState.wg_sys_temp && root.tempC > 0
                            text: "🌡 " + Math.round(root.tempC) + "°C"
                            color: root.tempC > 80 ? Colours.palette.m3error : root.txtC
                            font.pixelSize: 15
                            font.family: root.fam
                            font.capitalization: root.caps ? Font.AllUppercase : Font.MixedCase
                        }

                        Text {
                            visible: ExtrasState.wg_sys_net
                            text: "↓ " + root.rate(root.netDown)
                            color: root.txtC
                            font.pixelSize: 15
                            font.family: root.fam
                            font.capitalization: root.caps ? Font.AllUppercase : Font.MixedCase
                        }

                        Text {
                            visible: ExtrasState.wg_sys_net
                            text: "↑ " + root.rate(root.netUp)
                            color: root.txtC
                            font.pixelSize: 15
                            font.family: root.fam
                            font.capitalization: root.caps ? Font.AllUppercase : Font.MixedCase
                        }
                    }
                }
            }
        }
    }

    // ----- volume
    WCard {
        tiler: root
        name: "vol"
        cw: Number(ExtrasState.wg_vol_w)
        ch: Number(ExtrasState.wg_vol_h)

        content: Component {
            Item {
                anchors.fill: parent
                anchors.margins: 18

                Text {
                    id: devName

                    visible: ExtrasState.wg_vol_device
                    width: parent.width
                    elide: Text.ElideRight
                    text: Audio.sink?.description || Audio.sink?.name || "Output"
                    color: root.subC
                    font.pixelSize: 13
                    font.family: root.fam
                    font.capitalization: root.caps ? Font.AllUppercase : Font.MixedCase
                }

                Item {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: ExtrasState.wg_vol_device ? devName.bottom : parent.top
                    anchors.bottom: parent.bottom

                    MaterialIcon {
                        id: volIcon

                        anchors.verticalCenter: parent.verticalCenter
                        text: Audio.muted || Audio.volume < 0.01 ? "volume_off" : Audio.volume < 0.34 ? "volume_mute" : Audio.volume < 0.67 ? "volume_down" : "volume_up"
                        color: Audio.muted ? root.subC : root.accC
                        fontStyle: Tokens.font.icon.size(30).build()

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -8
                            onClicked: {
                                if (Audio.sink?.audio)
                                    Audio.sink.audio.muted = !Audio.muted;
                            }
                        }
                    }

                    Rectangle {
                        id: track

                        anchors.left: volIcon.right
                        anchors.leftMargin: 14
                        anchors.right: volPct.left
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        height: 14
                        radius: 7
                        color: Qt.alpha(root.txtC, 0.14)

                        Rectangle {
                            width: Math.max(14, parent.width * (Audio.muted ? 0 : Audio.volume))
                            height: parent.height
                            radius: 7
                            color: root.accC
                        }

                        Rectangle {
                            x: Math.max(0, parent.width * (Audio.muted ? 0 : Audio.volume) - 11)
                            anchors.verticalCenter: parent.verticalCenter
                            width: 22
                            height: 22
                            radius: 11
                            color: root.txtC
                            border.width: 3
                            border.color: root.accC
                        }

                        MouseArea {
                            function pick(mx: real): void {
                                const v = Math.max(0, Math.min(1, mx / width));
                                if (Audio.muted && Audio.sink?.audio && v > 0)
                                    Audio.sink.audio.muted = false;
                                Audio.setVolume(v);
                            }

                            anchors.fill: parent
                            anchors.topMargin: -10
                            anchors.bottomMargin: -10
                            onPressed: m => pick(m.x)
                            onPositionChanged: m => {
                                if (pressed)
                                    pick(m.x);
                            }
                            onWheel: w => Audio.setVolume(Math.max(0, Math.min(1, Audio.volume + (w.angleDelta.y > 0 ? 0.03 : -0.03))))
                        }
                    }

                    Text {
                        id: volPct

                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: 52
                        horizontalAlignment: Text.AlignRight
                        text: Math.round((Audio.muted ? 0 : Audio.volume) * 100) + "%"
                        color: root.txtC
                        font.pixelSize: 20
                        font.family: root.fam
                        font.capitalization: root.caps ? Font.AllUppercase : Font.MixedCase
                        font.weight: Font.DemiBold
                    }
                }
            }
        }
    }


    // ----- visualiser widget
    WCard {
        tiler: root
        name: "viz"
        cw: Number(ExtrasState.wg_viz_w)
        ch: Number(ExtrasState.wg_viz_h)

        content: Component {
            Item {
                anchors.fill: parent

                Canvas {
                    id: vc

                    anchors.fill: parent
                    anchors.margins: 14

                    Timer {
                        interval: 40
                        repeat: true
                        running: ExtrasState.wg_viz_on && !ExtrasState.ultraPerf
                        onTriggered: vc.requestPaint()
                    }

                    onPaint: {
                        const c = getContext("2d"), W = width, H = height;
                        c.reset();
                        const L = audioSrc.levels ?? [];
                        const n = Math.round(ExtrasState.wg_viz_bars), sens = ExtrasState.wg_viz_sens, type = ExtrasState.wg_viz_type, mir = ExtrasState.wg_viz_mirror;
                        const lv = k => Math.min(1, (L[Math.floor(k / n * 64)] ?? 0) * sens);
                        c.fillStyle = root.accC;
                        c.strokeStyle = root.accC;
                        if (type === "circle") {
                            const cx = W / 2, cy = H / 2, r0 = Math.min(W, H) * 0.28, r1 = Math.min(W, H) * 0.48;
                            c.lineWidth = Math.max(2, Math.min(8, Math.PI * 2 * r0 / n * 0.6));
                            c.lineCap = "round";
                            for (let k = 0; k < n; k++) {
                                const a = k / n * Math.PI * 2 - Math.PI / 2, len = 3 + lv(mir ? Math.abs(k - n / 2) * 2 : k) * (r1 - r0);
                                c.beginPath();
                                c.moveTo(cx + Math.cos(a) * r0, cy + Math.sin(a) * r0);
                                c.lineTo(cx + Math.cos(a) * (r0 + len), cy + Math.sin(a) * (r0 + len));
                                c.stroke();
                            }
                        } else if (type === "wave") {
                            c.lineWidth = 3;
                            c.lineJoin = "round";
                            c.beginPath();
                            for (let k = 0; k < n; k++) {
                                const x = k / (n - 1) * W, a = lv(mir ? Math.abs(k - n / 2) * 2 : k) * H * (mir ? 0.5 : 0.9);
                                const y = mir ? H / 2 - a : H - 3 - a;
                                c[k ? "lineTo" : "moveTo"](x, y);
                            }
                            if (mir)
                                for (let k = n - 1; k >= 0; k--)
                                    c.lineTo(k / (n - 1) * W, H / 2 + lv(mir ? Math.abs(k - n / 2) * 2 : k) * H * 0.5);
                            c.globalAlpha = 0.3;
                            c.fill();
                            c.globalAlpha = 1;
                            c.stroke();
                        } else {
                            const bw = W / n, g = Math.min(4, bw * 0.3);
                            for (let k = 0; k < n; k++) {
                                const v = lv(mir ? Math.abs(k - n / 2) * 2 : k), h = Math.max(3, v * H * (mir ? 0.5 : 1));
                                c.beginPath();
                                c.roundedRect(k * bw + g / 2, mir ? H / 2 - h : H - h, Math.max(1, bw - g), mir ? h * 2 : h, 3, 3);
                                c.fill();
                            }
                        }
                    }
                }
            }
        }
    }

    // ----- media player
    function clk(sec: real): string {
        if (!(sec >= 0) || sec > 86400)
            return "--:--";
        return Math.floor(sec / 60) + ":" + String(Math.floor(sec % 60)).padStart(2, "0");
    }

    WCard {
        tiler: root
        name: "media"
        cw: Number(ExtrasState.wg_media_w)
        ch: Number(ExtrasState.wg_media_h)

        content: Component {
            Item {
                id: mp

                readonly property var pl: root.player
                readonly property real colW: mp.width - mp.height * 0.0 - 22 - 20 - 20 - Math.max(60, Math.min(mp.height - 44, mp.width * 0.36))
                readonly property string art: pl?.trackArtUrl ?? ""
                readonly property bool playing: pl?.isPlaying ?? false
                readonly property real prog: pl && pl.length > 0 && pl.length < 86400 ? Math.max(0, Math.min(1, pl.position / pl.length)) : 0

                anchors.fill: parent

                Timer {
                    interval: 1000
                    repeat: true
                    running: mp.playing
                    onTriggered: mp.pl?.positionChanged()
                }

                // the blurred cover as a backdrop
                Image {
                    id: bgArt

                    anchors.fill: parent
                    visible: false
                    asynchronous: true
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(28, 28)
                    smooth: true
                    source: mp.art
                }

                ShaderEffect {
                    property variant src: bgArt
                    property real radius: Number(ExtrasState.wg_media_radius)
                    property real dim: 0.62
                    property real sat: 0.7
                    property vector2d size: Qt.vector2d(width, height)

                    anchors.fill: parent
                    visible: ExtrasState.wg_media_blur && mp.art !== ""
                    fragmentShader: Qt.resolvedUrl("rounded.frag.qsb")
                }

                Rectangle {
                    anchors.fill: parent
                    radius: Number(ExtrasState.wg_media_radius)
                    visible: ExtrasState.wg_media_blur
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop {
                            position: 0
                            color: Qt.alpha(root.accC, 0.18)
                        }
                        GradientStop {
                            position: 1
                            color: "#55000000"
                        }
                    }
                }

                // live bars along the bottom
                Row {
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 6
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: ExtrasState.wg_media_bars
                    spacing: 3

                    Repeater {
                        model: Math.max(8, Math.floor((mp.width - 40) / 9))

                        Rectangle {
                            required property int index

                            width: 6
                            height: 3 + Math.min(1, (audioSrc.levels?.[Math.floor(index * 64 / Math.max(8, Math.floor((mp.width - 40) / 9)))] ?? 0) * 1.6) * (mp.height * 0.18)
                            radius: 3
                            color: root.accC
                            opacity: 0.55
                        }
                    }
                }

                // spinning cover with a pulsing ring
                Item {
                    id: disc

                    readonly property real d: Math.max(60, Math.min(mp.height - 44, mp.width * 0.36))

                    x: 22
                    anchors.verticalCenter: parent.verticalCenter
                    width: d
                    height: d

                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.width + 10
                        height: width
                        radius: width / 2
                        visible: ExtrasState.wg_media_glow
                        color: "transparent"
                        border.width: 3
                        border.color: root.accC
                        scale: 1 + Math.min(1, audioSrc.bass * 1.2) * 0.07
                        opacity: 0.5 + Math.min(1, audioSrc.bass) * 0.5
                        layer.enabled: visible
                        layer.effect: MultiEffect {
                            shadowEnabled: true
                            shadowColor: root.accC
                            shadowBlur: 1
                            shadowOpacity: 0.9
                        }
                    }

                    Item {
                        id: spinner

                        anchors.fill: parent

                        NumberAnimation on rotation {
                            from: 0
                            to: 360
                            duration: 16000
                            loops: Animation.Infinite
                            running: ExtrasState.wg_media_spin
                            paused: !mp.playing
                        }

                        Image {
                            id: cover

                            anchors.fill: parent
                            visible: false
                            asynchronous: true
                            fillMode: Image.PreserveAspectCrop
                            sourceSize: Qt.size(320, 320)
                            source: mp.art
                        }

                        ShaderEffect {
                            property variant src: cover
                            property real radius: width / 2
                            property real dim: 1
                            property real sat: 1
                            property vector2d size: Qt.vector2d(width, height)

                            anchors.fill: parent
                            visible: mp.art !== ""
                            fragmentShader: Qt.resolvedUrl("rounded.frag.qsb")
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: width / 2
                            visible: mp.art === ""
                            color: Colours.palette.m3secondaryContainer
                        }

                        MaterialIcon {
                            anchors.centerIn: parent
                            visible: mp.art === ""
                            text: "music_note"
                            color: Colours.palette.m3onSecondaryContainer
                            fontStyle: Tokens.font.icon.size(48).build()
                        }

                        // the vinyl spindle
                        Rectangle {
                            anchors.centerIn: parent
                            width: parent.width * 0.16
                            height: width
                            radius: width / 2
                            visible: ExtrasState.wg_media_spin
                            color: Qt.alpha("#101010", 0.85)
                            border.width: 2
                            border.color: Qt.alpha(root.accC, 0.8)
                        }
                    }
                }

                Column {
                    anchors.left: disc.right
                    anchors.leftMargin: 20
                    anchors.right: parent.right
                    anchors.rightMargin: 20
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: -10
                    spacing: 3

                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: mp.pl?.trackTitle || "Nothing playing"
                        color: root.txtC
                        font.pixelSize: Math.max(18, Math.min(30, mp.height * 0.13))
                        font.family: root.fam
                        font.capitalization: root.caps ? Font.AllUppercase : Font.MixedCase
                        font.weight: Font.Bold
                    }

                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: mp.pl?.trackArtist ?? ""
                        color: root.accC
                        font.pixelSize: Math.max(13, Math.min(20, mp.height * 0.08))
                        font.family: root.fam
                        font.capitalization: root.caps ? Font.AllUppercase : Font.MixedCase
                    }

                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        visible: mp.height > 170
                        text: mp.pl?.trackAlbum ?? ""
                        color: root.subC
                        font.pixelSize: 13
                        font.family: root.fam
                        font.capitalization: root.caps ? Font.AllUppercase : Font.MixedCase
                    }

                    Item {
                        width: parent.width
                        height: 30

                        Text {
                            id: tPos

                            anchors.verticalCenter: parent.verticalCenter
                            text: root.clk(mp.pl?.position ?? -1)
                            color: root.subC
                            font.pixelSize: 12
                            font.family: root.fam
                            font.capitalization: root.caps ? Font.AllUppercase : Font.MixedCase
                        }

                        Text {
                            id: tLen

                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.clk(mp.pl?.length ?? -1)
                            color: root.subC
                            font.pixelSize: 12
                            font.family: root.fam
                            font.capitalization: root.caps ? Font.AllUppercase : Font.MixedCase
                        }

                        Rectangle {
                            anchors.left: tPos.right
                            anchors.leftMargin: 8
                            anchors.right: tLen.left
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            height: 6
                            radius: 3
                            color: Qt.alpha(root.txtC, 0.2)

                            Rectangle {
                                width: parent.width * mp.prog
                                height: parent.height
                                radius: 3
                                color: root.accC
                            }

                            Rectangle {
                                x: parent.width * mp.prog - 7
                                anchors.verticalCenter: parent.verticalCenter
                                width: 14
                                height: 14
                                radius: 7
                                color: root.txtC
                            }

                            MouseArea {
                                anchors.fill: parent
                                anchors.topMargin: -10
                                anchors.bottomMargin: -10
                                onClicked: m => {
                                    if (mp.pl?.canSeek && mp.pl?.positionSupported && mp.pl.length > 0)
                                        mp.pl.position = m.x / width * mp.pl.length;
                                }
                            }
                        }
                    }

                    Row {
                        spacing: 8

                        Repeater {
                            model: mp.colW >= 270 ? ["shuffle", "skip_previous", "play", "skip_next", "repeat"] : ["skip_previous", "play", "skip_next"]

                            Rectangle {
                                id: mbtn

                                required property string modelData
                                readonly property bool main: modelData === "play"
                                readonly property bool on: modelData === "shuffle" ? (mp.pl?.shuffle ?? false) : modelData === "repeat" ? (mp.pl?.loopState ?? 0) !== MprisLoopState.None : false

                                width: mp.colW < 200 ? (main ? 42 : 32) : (main ? 54 : 40)
                                height: width
                                radius: main ? width / 2 : 14
                                color: main ? root.accC : on ? Qt.alpha(root.accC, 0.35) : Qt.alpha(root.txtC, 0.12)

                                MaterialIcon {
                                    anchors.centerIn: parent
                                    text: mbtn.main ? (mp.playing ? "pause" : "play_arrow") : mbtn.modelData === "repeat" && mp.pl?.loopState === MprisLoopState.Track ? "repeat_one" : mbtn.modelData
                                    color: mbtn.main ? root.onAcc : root.txtC
                                    fontStyle: Tokens.font.icon.size(mp.colW < 200 ? (mbtn.main ? 22 : 17) : (mbtn.main ? 28 : 21)).build()
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        const p = mp.pl;
                                        if (!p)
                                            return;
                                        if (mbtn.modelData === "skip_previous")
                                            p.previous();
                                        else if (mbtn.main)
                                            p.togglePlaying();
                                        else if (mbtn.modelData === "skip_next")
                                            p.next();
                                        else if (mbtn.modelData === "shuffle" && p.shuffleSupported)
                                            p.shuffle = !p.shuffle;
                                        else if (mbtn.modelData === "repeat" && p.loopSupported)
                                            p.loopState = p.loopState === MprisLoopState.None ? MprisLoopState.Playlist : p.loopState === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None;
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
