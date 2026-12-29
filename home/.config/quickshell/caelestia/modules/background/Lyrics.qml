// Lyrics.qml — Caelestia background module (backed by Caelestia.Services.Lyrics)
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Mpris
import Caelestia.Config
import Caelestia.Services
import qs.components
import qs.services

Item {
    id: root

    // ───────────── Config ─────────────
    property string fontFamily: ExtrasState.lyricsFont || "Rubik" // desktop-extras-was:    property string fontFamily: "Rubik"
    property real fontSize: ExtrasState.fontSize // desktop-extras-was:    property real fontSize: 26
    property color activeColour: Colours.palette.m3onPrimaryContainer
    property color inactiveColour: Colours.palette.m3onSurface
    property color subtleColour: Colours.palette.m3onSurfaceVariant
    property real lyricLead: 0.25               // seconds to show a line early
    property bool blurInactive: true
    property bool hideWhenPaused: false
    property real areaWidth: ExtrasState.areaWidth // desktop-extras-was:    property real areaWidth: 0.55               // fraction of screen width
    property real bottomMargin: 60              // gap between the widget and the bottom of the screen
    property real infoGap: 50                   // gap between lyrics and the song info

    // Where lyrics come from:
    //   "caelestia" = Caelestia's own lyrics service (lrclib + NetEase, same as the Media tab)
    //   "lrclib"    = query lrclib.net directly from this widget
    property string lyricsMethod: ExtrasState.lyricsBackend === "caelestia" ? "caelestia" : "lrclib" // desktop-extras-was:    property string lyricsMethod: "lrclib"

    // ───────────── State ─────────────
    readonly property MprisPlayer player: Players.active
    readonly property bool useLrclib: lyricsMethod === "lrclib"

    // lrclib backend state
    property var lrcLines: []                   // [{ time, text }]
    property bool lrcLoading: false
    property string lrcStatus: ""
    property int lrcReqId: 0
    property var lrcCache: ({})

    // Unified view of whichever backend is active
    readonly property var lines: useLrclib ? lrcLines.map(l => l.text) : Lyrics.lyrics
    readonly property bool loading: useLrclib ? lrcLoading : Lyrics.loading
    readonly property bool lyricsReady: useLrclib ? lrcLines.length > 0 : (Lyrics.hasLyrics || Lyrics.lyrics.length > 0)

    property int currentLine: -1
    property string lastTrackKey: ""
    property double lastLyricsRequestAt: 0
    property bool hasSyncedTrack: false

    readonly property string statusText: {
        if (!player || !player.trackTitle) return "";
        if (loading && !lyricsReady) return "Searching lyrics…";
        if (!loading && !lyricsReady) return (useLrclib && lrcStatus !== "") ? lrcStatus : "No lyrics found";
        return "";
    }

    // ───────────── Sync ─────────────
    onLyricsMethodChanged: {
        lrcReqId++;                              // drop any in-flight lrclib request
        lrcLines = [];
        lrcStatus = "";
        lrcLoading = false;
        currentLine = -1;
        lastTrackKey = "";
        hasSyncedTrack = false;
        syncLyrics();
    }

    function syncLyrics(): void {
        const p = Players.active;
        const key = p ? `${p.trackTitle ?? ""}|${p.trackArtist ?? ""}` : "";
        const trackChanged = !root.hasSyncedTrack || key !== root.lastTrackKey;

        if (trackChanged) {
            root.lastTrackKey = key;
            root.hasSyncedTrack = true;
            root.lastLyricsRequestAt = 0;
            root.currentLine = -1;
        }

        const retryDue = p && !root.lyricsReady && !root.loading
            && Date.now() - root.lastLyricsRequestAt >= 30000;

        if (!p) {
            if (trackChanged) {
                Lyrics.clearTrack();
                root.lrcReqId++;
                root.lrcLines = [];
                root.lrcStatus = "";
                root.lrcLoading = false;
            }
        } else if (trackChanged || retryDue) {
            root.lastLyricsRequestAt = Date.now();
            if (root.useLrclib)
                root.fetchLrclib();
            else
                Lyrics.setTrack(p.trackArtist, p.trackTitle, p.trackAlbum, p.length);
        }

        updateLine();
    }

    function updateLine(): void {
        if (!player || lines.length === 0) {
            currentLine = -1;
            return;
        }
        const t = (player.position ?? 0) + lyricLead;
        let idx = -1;
        if (useLrclib) {
            let lo = 0, hi = lrcLines.length - 1;
            while (lo <= hi) {
                const mid = (lo + hi) >> 1;
                if (lrcLines[mid].time <= t) { idx = mid; lo = mid + 1; }
                else hi = mid - 1;
            }
        } else {
            idx = Lyrics.indexForTime(t);
        }
        if (idx !== currentLine)
            currentLine = idx;
    }

    // ───────────── lrclib backend ─────────────
    function parseLrc(text: string): var {
        const out = [];
        const re = /\[(\d+):(\d+(?:[.:]\d+)?)\]/g;
        for (const raw of text.split("\n")) {
            re.lastIndex = 0;
            const times = [];
            let m, end = 0;
            while ((m = re.exec(raw)) !== null) {
                times.push(parseInt(m[1]) * 60 + parseFloat(m[2].replace(":", ".")));
                end = re.lastIndex;
            }
            if (times.length === 0) continue;
            const txt = raw.slice(end).trim();
            for (const t of times) out.push({ time: t, text: txt });
        }
        out.sort((a, b) => a.time - b.time);
        return out;
    }

    function cleanTitle(t: string): string {
        return t.replace(/\s*[\(\[][^\)\]]*(remaster|official|video|audio|lyric|live|version|mv)[^\)\]]*[\)\]]/gi, "")
                .replace(/\s+-\s+.*(remaster|version|edit).*$/i, "")
                .trim();
    }

    function request(url: string, cb: var): void {
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE) return;
            let data = null;
            if (xhr.status === 200) {
                try { data = JSON.parse(xhr.responseText); } catch (e) { data = null; }
            }
            cb(data !== null, data);
        };
        xhr.open("GET", url);
        xhr.setRequestHeader("Lrclib-Client", "caelestia-lyrics-widget");
        xhr.send();
    }

    function buildLrcResult(d: var, p: var): var {
        if (!d) return { lines: [], status: "No lyrics found" };
        if (d.instrumental) return { lines: [], status: "♪  Instrumental  ♪" };
        if (d.syncedLyrics) return { lines: parseLrc(d.syncedLyrics), status: "" };
        if (d.plainLyrics) {
            // Unsynced: spread lines evenly across the track so it still scrolls
            const plain = d.plainLyrics.split("\n").map(s => s.trim());
            const len = (p && p.length > 0) ? p.length : plain.length * 4;
            return {
                lines: plain.map((t, i) => ({ time: i / plain.length * len, text: t })),
                status: ""
            };
        }
        return { lines: [], status: "No lyrics found" };
    }

    function applyLrc(r: var): void {
        lrcLines = r.lines;
        lrcStatus = r.status;
        lrcLoading = false;
        currentLine = -1;
        updateLine();
    }

    function fetchLrclib(): void {
        const p = Players.active;
        const id = ++lrcReqId;

        if (!p || !p.trackTitle) {
            applyLrc({ lines: [], status: "" });
            return;
        }

        const key = `${p.trackTitle}|${p.trackArtist ?? ""}`;
        if (lrcCache[key]) {
            applyLrc(lrcCache[key]);
            return;
        }

        lrcLines = [];
        lrcStatus = "";
        lrcLoading = true;

        const enc = encodeURIComponent;

        const finish = d => {
            if (id !== lrcReqId) return;        // a newer track started; drop stale result
            const r = buildLrcResult(d, p);
            if (r.lines.length > 0 || r.status !== "No lyrics found")
                lrcCache[key] = r;              // never cache misses, so a retry can succeed
            applyLrc(r);
        };

        let url = "https://lrclib.net/api/get?track_name=" + enc(p.trackTitle)
                + "&artist_name=" + enc(p.trackArtist ?? "");
        if (p.trackAlbum) url += "&album_name=" + enc(p.trackAlbum);
        if (p.lengthSupported && p.length > 0) url += "&duration=" + Math.round(p.length);

        request(url, (ok, data) => {
            if (id !== lrcReqId) return;
            if (ok && data && (data.syncedLyrics || data.plainLyrics || data.instrumental)) {
                finish(data);
                return;
            }

            // Fallback: cleaned-up metadata, then looser searches
            const clean = s => s.replace(/\s*-\s*Topic$/i, "")
                                .replace(/\s*[\(\[]\s*(feat|ft|with)\.?[^\)\]]*[\)\]]/gi, "").trim();
            let title = cleanTitle(p.trackTitle);
            const artist = clean(p.trackArtist ?? "").split(/,|&| x /i)[0].trim();
            if (title.includes(" - ")) title = title.split(" - ").pop().trim();

            const tries = [
                "https://lrclib.net/api/search?track_name=" + enc(title) + "&artist_name=" + enc(artist),
                "https://lrclib.net/api/search?q=" + enc(artist + " " + title),
                "https://lrclib.net/api/search?q=" + enc(title)
            ];
            const next = i => {
                if (id !== lrcReqId) return;
                if (i >= tries.length) { finish(null); return; }
                request(tries[i], (ok2, arr) => {
                    const best = (ok2 && Array.isArray(arr))
                        ? (arr.find(r => r.syncedLyrics) || arr.find(r => r.plainLyrics)) : null;
                    if (best) finish(best); else next(i + 1);
                });
            };
            next(0);
        });
    }

// >>> desktop-extras
    // word-by-word reveal + line switch animations
    Binding {
        target: ExtrasState
        property: "lyricLine"
        value: root.currentLine >= 0 ? (root.lines[root.currentLine] ?? "") : ""
    }

    CurveFx {
        id: curve
    }

    readonly property bool animateLines: ExtrasState.lyricsAnim !== "none" && ExtrasState.lyricsAnim !== "fall" && ExtrasState.lyricsAnim !== "drop"
    property real lineT: 1
    property bool lineActive: false
    readonly property real lineE: curve.ease(ExtrasState.lyricsLineEase, ExtrasState.lyricsLineCurve, lineT)

    onLineEChanged: {
        if (!lineActive)
            return;
        if (ExtrasState.lyricsAnim === "fade") {
            switchFade = Math.max(0, Math.min(1, lineE));
        } else {
            switchFade = Math.max(0, Math.min(1, lineE * 1.3));
            switchScale = 1.5 - 0.5 * lineE;
        }
    }

    NumberAnimation {
        id: lineRun

        target: root
        property: "lineT"
        from: 0
        to: 1
        duration: ExtrasState.lyricsLineMs
        onFinished: {
            root.lineActive = false;
            root.switchFade = 1;
            root.switchScale = 1;
        }
    }
    property int fallHide: -1
    property real switchFade: 1
    property real glitch: 0
    property real glitchX: 0
    property real wordTime: 0
    property real wordSeenAt: 0

    onCurrentLineChanged: {
        wordSeenAt = (player?.position ?? 0) + lyricLead * 0.6;
        wordTime = wordSeenAt;
        lineRun.stop();
        lineActive = false;
        glitchRun.stop();
        switchScale = 1;
        switchFade = 1;
        glitch = 0;
        glitchX = 0;
        if (currentLine < 0)
            return;
        if (ExtrasState.lyricsAnim === "glitch") {
            glitchRun.start();
        } else if (ExtrasState.lyricsAnim === "fade" || ExtrasState.lyricsAnim === "collapse" || ExtrasState.lyricsAnim === "shapes") {
            lineActive = true;
            lineT = 0;
            switchFade = 0;
            lineRun.restart();
        }
    }

    readonly property bool wordsAnimated: ExtrasState.lyricsWords && (ExtrasState.lyricsWordAnim !== "fade" || ExtrasState.lyricsWordMag > 0)
    property real switchScale: 1
    property real tiltX: 0
    property real tiltY: 0

    function wordProg(ws: var, ramp: real, linear: bool): var {
        const i = currentLine;
        const timed = useLrclib ? lrcLines : null;
        let start = wordSeenAt, end = start + ws.length * 0.45 + 0.5;
        if (timed && timed[i]) {
            start = timed[i].time;
            end = i + 1 < timed.length ? timed[i + 1].time : start + 6;
        }
        const weights = ws.map(w => w.length + 2);
        const total = weights.reduce((a, b) => a + b, 0);
        const sing = Math.max(0.3, Math.min((end - start) * 0.92, total * 0.11 + 0.3));
        let acc = 0;
        return ws.map((w, n) => {
            const at = start + acc / total * sing;
            acc += weights[n];
            const k = Math.max(0, Math.min(1, (wordTime - at) / ramp));
            return linear ? k : curve.ease(ExtrasState.lyricsWordEase, ExtrasState.lyricsWordCurve, k);
        });
    }

    function karaoke(text: string): string {
        const ws = text.trim().split(/\s+/);
        const ks = wordProg(ws, animateLines ? Math.max(0.05, ExtrasState.lyricsWordMs / 1000) : 0.001, false);
        const on = activeColour, off = inactiveColour;
        const hide = ExtrasState.lyricsHide;
        const hex = v => ("0" + Math.round(v * 255).toString(16)).slice(-2);
        return ws.map((w, n) => {
            const k = Math.max(0, Math.min(1, ks[n]));
            const a = wordsAnimated ? 0 : (hide ? 0 : 0.32) * (1 - k) + k;
            const c = "#" + hex(a) + hex(off.r + (on.r - off.r) * k) + hex(off.g + (on.g - off.g) * k) + hex(off.b + (on.b - off.b) * k);
            const safe = w.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
            return '<font color="' + c + '">' + safe + '</font>';
        }).join(" ");
    }

    FrameAnimation {
        running: ExtrasState.lyrics && ExtrasState.lyricsWords && root.currentLine >= 0 && (root.player?.isPlaying ?? false)
        onTriggered: root.wordTime = (root.player?.position ?? 0) + root.lyricLead * 0.6
    }

    SequentialAnimation {
        id: glitchRun

        PropertyAction { target: root; property: "glitch"; value: 1 }
        PropertyAction { target: root; property: "glitchX"; value: -18 }
        PropertyAction { target: root; property: "switchFade"; value: 0.35 }
        PauseAnimation { duration: 70 }
        PropertyAction { target: root; property: "glitchX"; value: 14 }
        PropertyAction { target: root; property: "switchFade"; value: 1 }
        PropertyAction { target: root; property: "glitch"; value: 0.6 }
        PauseAnimation { duration: 70 }
        PropertyAction { target: root; property: "glitchX"; value: -7 }
        PropertyAction { target: root; property: "switchFade"; value: 0.6 }
        PropertyAction { target: root; property: "glitch"; value: 0.85 }
        PauseAnimation { duration: 60 }
        PropertyAction { target: root; property: "glitchX"; value: 3 }
        PropertyAction { target: root; property: "switchFade"; value: 1 }
        NumberAnimation { target: root; property: "glitch"; to: 0; duration: 180 }
        PropertyAction { target: root; property: "glitchX"; value: 0 }
    }
// <<< desktop-extras
// >>> desktop-extras
    ListenerCube {
        lyr: root
    }
// <<< desktop-extras
// >>> desktop-extras
    opacity: ExtrasState.lyricsOpacity
    property real glowLevel: 0
    property real glowHue: 0
    readonly property color glowColour: ExtrasState.glowColor === "rainbow" ? Qt.hsla(glowHue, 0.85, 0.66, 1) : ExtrasState.glowColor === "tertiary" ? Colours.palette.m3tertiary : ExtrasState.glowColor === "secondary" ? Colours.palette.m3secondary : Colours.palette.m3primary

    LyricsFx {
        lyr: root
        stage: stage
    }

    LyricsFall {
        lyr: root
        stage: stage
        list: list
    }

    LyricsShapes {
        lyr: root
        stage: stage
        list: list
    }
// <<< desktop-extras
    Component.onCompleted: root.syncLyrics()

    Connections {
        target: Lyrics
        function onHasLyricsChanged(): void { root.updateLine(); }
        function onLyricsChanged(): void { root.updateLine(); }
    }

    Connections {
        target: Players
        function onActiveChanged(): void { root.syncLyrics(); }
    }

    Connections {
        target: Players.active ?? null
        function onTrackTitleChanged(): void { root.syncLyrics(); }
        function onTrackArtistChanged(): void { root.syncLyrics(); }
        function onPositionChanged(): void { root.updateLine(); }
    }

    Timer {
        interval: 100
        repeat: true
        running: root.player !== null
        triggeredOnStart: true
        onTriggered: {
            const p = Players.active;
            const key = p ? `${p.trackTitle ?? ""}|${p.trackArtist ?? ""}` : "";
            const retryDue = p && !root.lyricsReady && !root.loading
                && Date.now() - root.lastLyricsRequestAt >= 30000;
            if (key !== root.lastTrackKey || retryDue)
                root.syncLyrics();
            root.updateLine();
        }
    }

    // ───────────── UI ─────────────
    Item {
        id: stage
// >>> desktop-extras
        visible: ExtrasState.lyrics

        Rectangle {
            z: -1
            anchors.fill: parent
            anchors.margins: -16
            visible: ExtrasState.lyricsBg
            radius: ExtrasState.lyricsBgRadius
            color: Qt.alpha(Colours.palette.m3surfaceContainer, ExtrasState.lyricsBgOpacity)
            border.width: 1
            border.color: Qt.alpha(Colours.palette.m3primary, 0.25)
            Image {
                id: bgImg
                anchors.fill: parent
                visible: false
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                source: {
                    const p = ExtrasState.lyricsBgImage === "wallpaper" ? Wallpapers.current : ExtrasState.lyricsBgImage === "custom" ? ExtrasState.lyricsBgPath : "";
                    return p.startsWith("/") ? "file://" + p.split("/").map(encodeURIComponent).join("/") : p;
                }
            }
            Rectangle {
                id: bgMask
                anchors.fill: parent
                radius: parent.radius
                visible: false
                layer.enabled: true
            }
            MultiEffect {
                anchors.fill: parent
                source: bgImg
                maskEnabled: true
                maskSource: bgMask
                visible: bgImg.status === Image.Ready
                brightness: -ExtrasState.lyricsBgDim
            }
        }
// <<< desktop-extras
        x: (root.width - width) * ExtrasState.posX // desktop-extras-was:        anchors.horizontalCenter: parent.horizontalCenter
        y: root.bottomMargin + (root.height - height - root.bottomMargin * 2) * ExtrasState.posY // desktop-extras-was:        anchors.bottom: parent.bottom
         // desktop-extras-was:        anchors.bottomMargin: root.bottomMargin
        width: root.width * root.areaWidth
        height: root.height * 0.3

        opacity: (root.player === null || (root.hideWhenPaused && !root.player.isPlaying)) ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 800; easing.type: Easing.InOutQuad } }

        // Gentle idle float
        transform: Translate { id: drift }
        SequentialAnimation {
            running: true
            loops: Animation.Infinite
            NumberAnimation { target: drift; property: "y"; from: -6; to: 6; duration: 4200; easing.type: Easing.InOutSine }
            NumberAnimation { target: drift; property: "y"; from: 6; to: -6; duration: 4200; easing.type: Easing.InOutSine }
        }

        // Now playing header
        Column {
            id: header
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 2
            opacity: root.loading && !root.lyricsReady ? 0 : 0.85
            Behavior on opacity { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.player ? root.player.trackTitle : ""
                color: root.activeColour
                font.family: root.fontFamily
                font.pointSize: root.fontSize * 0.55
                font.weight: Font.DemiBold
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.player ? (root.player.trackAlbum || root.player.trackArtist) : ""
                color: root.subtleColour
                font.family: root.fontFamily
                font.pointSize: root.fontSize * 0.45
            }
        }

        // Status (searching / not found)
        Text {
            anchors.centerIn: parent
            text: root.statusText
            color: root.subtleColour
            font.family: root.fontFamily
            font.pointSize: root.fontSize * 0.7
            font.italic: true
            opacity: root.statusText !== "" ? 0.8 : 0
            Behavior on opacity { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
        }

        // Lyrics list
        ListView {
            id: list
// >>> desktop-extras
            transform: Translate { x: root.glitchX }
            Binding {
                target: list.contentItem
                property: "opacity"
                value: root.switchFade
            }
            Binding {
                target: list
                property: "scale"
                value: root.switchScale
            }
// <<< desktop-extras
            anchors.top: parent.top
            anchors.bottom: header.top
            anchors.bottomMargin: root.infoGap
            anchors.left: parent.left
            anchors.right: parent.right
            clip: true
            interactive: false
            cacheBuffer: 4000

            model: root.lines
            currentIndex: root.currentLine

            highlight: Item {}
            highlightFollowsCurrentItem: true
            highlightRangeMode: ListView.ApplyRange
            preferredHighlightBegin: height / 2 - 30
            preferredHighlightEnd: height / 2 + 30
            highlightMoveDuration: ExtrasState.lyricsAnim === "slide" ? 750 : 0 // desktop-extras-was:            highlightMoveDuration: 750
            highlightMoveVelocity: -1

            opacity: root.lyricsReady ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 450; easing.type: Easing.InOutQuad } }

            delegate: Item {
                id: line
                required property int index
                required property string modelData

                readonly property bool active: index === list.currentIndex
                readonly property int dist: list.currentIndex < 0 ? index + 1 : Math.abs(index - list.currentIndex)
                readonly property bool empty: modelData.trim() === ""

                width: list.width
                height: label.implicitHeight * (empty ? 0.8 : 1) + 18

                property real blurAmount: (root.blurInactive && !active) ? Math.min(1, dist * 0.22) : 0
                Behavior on blurAmount { enabled: root.animateLines; NumberAnimation { duration: 600; easing.type: Easing.OutCubic } } // desktop-extras-was:                Behavior on blurAmount { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }

                property real glow: active ? (ExtrasState.lyricsGlow ? ExtrasState.glowStrength : 0.55) : (ExtrasState.lyricsGlow && ExtrasState.glowAll ? ExtrasState.glowStrength * 0.45 : 0) // desktop-extras-was:                property real glow: active ? 0.55 : 0
                Behavior on glow { enabled: root.animateLines; NumberAnimation { duration: 500; easing.type: Easing.OutCubic } } // desktop-extras-was:                Behavior on glow { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }

                layer.enabled: true
                layer.effect: MultiEffect {
                    blurEnabled: line.blurAmount > 0.01
                    blurMax: 24
                    blur: line.blurAmount
                    shadowEnabled: line.glow > 0.01
                    shadowColor: ExtrasState.lyricsGlow ? root.glowColour : root.activeColour // desktop-extras-was:                    shadowColor: root.activeColour
                    shadowBlur: 1.0; shadowScale: ExtrasState.lyricsGlow ? ExtrasState.glowSize : 1 // desktop-extras-was:                    shadowBlur: 1.0
                    shadowOpacity: Math.min(1, line.glow * (ExtrasState.lyricsGlow && line.active ? 1 + ExtrasState.glowReact * root.glowLevel * 1.5 : 1)) // desktop-extras-was:                    shadowOpacity: line.glow
                    shadowHorizontalOffset: 0
                    shadowVerticalOffset: 0
                }

// >>> desktop-extras
                WordFx {
                    anchors.fill: parent
                    lyr: root
                    text: line.modelData
                    active: line.active && !line.empty && root.wordsAnimated
                }

// <<< desktop-extras
                Text {
                    id: label
// >>> desktop-extras
                    Repeater {
                        model: line.active && root.glitch > 0 ? 2 : 0

                        Text {
                            required property int index

                            width: label.width
                            x: (index ? 1 : -1) * root.glitch * 14
                            y: (index ? -1 : 1) * root.glitch * 3
                            text: label.text.replace(/<[^>]*>/g, "")
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.WordWrap
                            font: label.font
                            color: index ? Colours.palette.m3tertiary : Colours.palette.m3error
                            opacity: root.glitch * 0.75
                        }
                    }

// <<< desktop-extras
                    anchors.centerIn: parent
                    width: parent.width - 60
                    textFormat: ExtrasState.lyricsWords && line.active && !line.empty ? Text.StyledText : Text.PlainText; text: line.empty ? "♪" : ExtrasState.lyricsWords && line.active ? root.karaoke(line.modelData) : line.modelData // desktop-extras-was:                    text: line.empty ? "♪" : line.modelData
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    font.family: root.fontFamily
                    font.pointSize: line.empty ? root.fontSize * 0.8 : root.fontSize
                    font.weight: line.active ? Font.Bold : Font.Medium
                    color: line.active ? root.activeColour : root.inactiveColour

                    opacity: root.fallHide === line.index || (ExtrasState.lyricsHideGray && !line.active) || (ExtrasState.lyricsHide && line.index > list.currentIndex) ? 0 : line.active ? 1 : Math.max(0.1, 0.6 - line.dist * 0.12) // desktop-extras-was:                    opacity: line.active ? 1 : Math.max(0.1, 0.6 - line.dist * 0.12)
                    scale: line.active ? 1.0 : 0.85
                    transformOrigin: Item.Center

                    Behavior on opacity { enabled: root.animateLines; NumberAnimation { duration: 550; easing.type: Easing.OutCubic } } // desktop-extras-was:                    Behavior on opacity { NumberAnimation { duration: 550; easing.type: Easing.OutCubic } }
                    Behavior on scale   { enabled: root.animateLines; NumberAnimation { duration: 650; easing.type: Easing.OutBack; easing.overshoot: 1.4 } } // desktop-extras-was:                    Behavior on scale   { NumberAnimation { duration: 650; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
                    Behavior on color   { enabled: root.animateLines; ColorAnimation  { duration: 450; easing.type: Easing.OutCubic } } // desktop-extras-was:                    Behavior on color   { ColorAnimation  { duration: 450; easing.type: Easing.OutCubic } }
                }
            }
        }
    }
}
