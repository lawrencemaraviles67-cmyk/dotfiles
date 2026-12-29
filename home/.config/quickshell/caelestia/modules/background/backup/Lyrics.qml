// Lyrics.qml — Caelestia background module
// Synced lyrics (fetched live from lrclib.net) for the active player,
// drawn on the desktop between the wallpaper and the desktop clock.
//
// Put this file in: ~/.config/quickshell/caelestia/modules/background/Lyrics.qml
// Then add `Lyrics { anchors.fill: parent }` to Background.qml (see notes).

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Mpris
import qs.services

Item {
    id: root

    // ───────────── Config ─────────────
    property string fontFamily: "Rubik"
    property real fontSize: 26
    property color activeColour: Colours.palette.m3onPrimaryContainer          // follows your wallpaper scheme
    property color inactiveColour: Colours.palette.m3onSurface
    property color subtleColour: Colours.palette.m3onSurfaceVariant
    property real lyricLead: 0.25               // seconds to show a line early
    property bool blurInactive: true
    property bool hideWhenPaused: false
    property real areaWidth: 0.55               // fraction of screen width
    property real areaHeight: 0.4               // fraction of screen height
    property real bottomMargin: 60              // gap between the widget and the bottom of the screen
    property real infoGap: 50                   // gap between lyrics and the song info

    // ───────────── State ─────────────
    readonly property MprisPlayer player: Players.active   // same player as Caelestia's media widgets
    readonly property string trackKey: player ? (player.trackArtist + " — " + player.trackTitle) : ""

    property var lines: []
    property bool synced: false
    property int currentLine: -1
    property string status: ""
    property bool fading: false
    property int reqId: 0
    property var cache: ({})

    onTrackKeyChanged: {
        fading = true;
        fetchDelay.restart();
    }

    Component.onCompleted: fetchDelay.restart()

    Timer {
        id: fetchDelay
        interval: 450
        onTriggered: root.fetchLyrics()
    }

    Timer {
        interval: 50
        repeat: true
        running: root.player !== null && root.player.isPlaying && root.lines.length > 0
        onTriggered: root.player.positionChanged()
    }

    Connections {
        target: root.player
        function onPositionChanged() { root.updateLine(); }
    }

    // ───────────── Logic ─────────────
    function updateLine() {
        if (!player || lines.length === 0) { currentLine = -1; return; }
        const t = player.position + lyricLead;
        let lo = 0, hi = lines.length - 1, ans = -1;
        while (lo <= hi) {
            const mid = (lo + hi) >> 1;
            if (lines[mid].time <= t) { ans = mid; lo = mid + 1; }
            else hi = mid - 1;
        }
        if (ans !== currentLine) currentLine = ans;
    }

    function parseLrc(text) {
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

    function cleanTitle(t) {
        return t.replace(/\s*[\(\[][^\)\]]*(remaster|official|video|audio|lyric|live|version|mv)[^\)\]]*[\)\]]/gi, "")
                .replace(/\s+-\s+.*(remaster|version|edit).*$/i, "")
                .trim();
    }

    function request(url, cb) {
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

    function buildResult(d) {
        if (!d) return { lines: [], synced: false, status: "No lyrics found" };
        if (d.instrumental) return { lines: [], synced: false, status: "♪  Instrumental  ♪" };
        if (d.syncedLyrics) return { lines: parseLrc(d.syncedLyrics), synced: true, status: "" };
        if (d.plainLyrics) {
            // Unsynced: spread lines evenly across the track so it still scrolls
            const plain = d.plainLyrics.split("\n").map(s => s.trim());
            const len = (player && player.length > 0) ? player.length : plain.length * 4;
            return {
                lines: plain.map((t, i) => ({ time: i / plain.length * len, text: t })),
                synced: false, status: ""
            };
        }
        return { lines: [], synced: false, status: "No lyrics found" };
    }

    function apply(r) {
        lines = r.lines;
        synced = r.synced;
        status = r.status;
        currentLine = -1;
        updateLine();
        fading = false;
    }

    function fetchLyrics() {
        const p = player;
        const id = ++reqId;
        const key = trackKey;

        if (!p || !p.trackTitle) { apply({ lines: [], synced: false, status: "" }); return; }
        if (cache[key]) { apply(cache[key]); return; }

        lines = [];
        status = "Searching lyrics…";
        fading = false;

        const enc = encodeURIComponent;
        let url = "https://lrclib.net/api/get?track_name=" + enc(p.trackTitle)
                + "&artist_name=" + enc(p.trackArtist);
        if (p.trackAlbum) url += "&album_name=" + enc(p.trackAlbum);
        if (p.lengthSupported && p.length > 0) url += "&duration=" + Math.round(p.length);

        const finish = d => {
            if (id !== reqId) return;           // a newer track started; drop stale result
            const r = buildResult(d);
            cache[key] = r;
            apply(r);
        };

        request(url, (ok, data) => {
            if (id !== reqId) return;
            if (ok && data && (data.syncedLyrics || data.plainLyrics || data.instrumental)) { finish(data); return; }

            const q = "https://lrclib.net/api/search?track_name=" + enc(cleanTitle(p.trackTitle))
                    + "&artist_name=" + enc(p.trackArtist);
            request(q, (ok2, arr) => {
                let best = null;
                if (ok2 && Array.isArray(arr))
                    best = arr.find(r => r.syncedLyrics) || arr.find(r => r.plainLyrics) || null;
                finish(best);
            });
        });
    }

    // ───────────── UI ─────────────
    Item {
        id: stage
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.bottomMargin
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
            opacity: root.fading ? 0 : 0.85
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

        // Status (searching / not found / instrumental)
        Text {
            anchors.centerIn: parent
            text: root.status
            color: root.subtleColour
            font.family: root.fontFamily
            font.pointSize: root.fontSize * 0.7
            font.italic: true
            opacity: root.status !== "" && !root.fading ? 0.8 : 0
            Behavior on opacity { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
        }

        // Lyrics list
        ListView {
            id: list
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
            highlightMoveDuration: 750
            highlightMoveVelocity: -1

            opacity: root.fading ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 450; easing.type: Easing.InOutQuad } }

            delegate: Item {
                id: line
                required property int index
                required property var modelData

                readonly property bool active: index === list.currentIndex
                readonly property int dist: list.currentIndex < 0 ? index + 1 : Math.abs(index - list.currentIndex)
                readonly property bool empty: modelData.text === ""

                width: list.width
                height: label.implicitHeight * (empty ? 0.8 : 1) + 18

                property real blurAmount: (root.blurInactive && !active) ? Math.min(1, dist * 0.22) : 0
                Behavior on blurAmount { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }

                property real glow: active ? 0.55 : 0
                Behavior on glow { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }

                layer.enabled: true
                layer.effect: MultiEffect {
                    blurEnabled: line.blurAmount > 0.01
                    blurMax: 24
                    blur: line.blurAmount
                    shadowEnabled: line.glow > 0.01
                    shadowColor: root.activeColour
                    shadowBlur: 1.0
                    shadowOpacity: line.glow
                    shadowHorizontalOffset: 0
                    shadowVerticalOffset: 0
                }

                Text {
                    id: label
                    anchors.centerIn: parent
                    width: parent.width - 60
                    text: line.empty ? "♪" : line.modelData.text
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    font.family: root.fontFamily
                    font.pointSize: line.empty ? root.fontSize * 0.8 : root.fontSize
                    font.weight: line.active ? Font.Bold : Font.Medium
                    color: line.active ? root.activeColour : root.inactiveColour

                    opacity: line.active ? 1 : Math.max(0.1, 0.6 - line.dist * 0.12)
                    scale: line.active ? 1.0 : 0.85
                    transformOrigin: Item.Center

                    Behavior on opacity { NumberAnimation { duration: 550; easing.type: Easing.OutCubic } }
                    Behavior on scale   { NumberAnimation { duration: 650; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
                    Behavior on color   { ColorAnimation  { duration: 450; easing.type: Easing.OutCubic } }
                }
            }
        }
    }
}
