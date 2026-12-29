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
    property string fontFamily: "Rubik"
    property real fontSize: 26
    property color activeColour: Colours.palette.m3onPrimaryContainer
    property color inactiveColour: Colours.palette.m3onSurface
    property color subtleColour: Colours.palette.m3onSurfaceVariant
    property real lyricLead: 0.25               // seconds to show a line early
    property bool blurInactive: true
    property bool hideWhenPaused: false
    property real areaWidth: 0.55               // fraction of screen width
    property real bottomMargin: 60              // gap between the widget and the bottom of the screen
    property real infoGap: 50                   // gap between lyrics and the song info

    // ───────────── State ─────────────
    readonly property MprisPlayer player: Players.active
    readonly property var lines: Lyrics.lyrics
    readonly property bool lyricsReady: Lyrics.hasLyrics || Lyrics.lyrics.length > 0

    property int currentLine: -1
    property string lastTrackKey: ""
    property double lastLyricsRequestAt: 0
    property bool hasSyncedTrack: false

    readonly property string statusText: {
        if (!player || !player.trackTitle) return "";
        if (Lyrics.loading && !lyricsReady) return "Searching lyrics…";
        if (!Lyrics.loading && !lyricsReady) return "No lyrics found";
        return "";
    }

    // ───────────── Service Sync ─────────────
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

        if (!p) {
            if (trackChanged)
                Lyrics.clearTrack();
        } else if (trackChanged || (
            !Lyrics.hasLyrics
            && !Lyrics.loading
            && Date.now() - root.lastLyricsRequestAt >= 30000
        )) {
            root.lastLyricsRequestAt = Date.now();
            Lyrics.setTrack(p.trackArtist, p.trackTitle, p.trackAlbum, p.length);
        }

        updateLine();
    }

    function updateLine(): void {
        if (!player || lines.length === 0) {
            currentLine = -1;
            return;
        }
        const idx = Lyrics.indexForTime((player.position ?? 0) + lyricLead);
        if (idx !== currentLine)
            currentLine = idx;
    }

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
            const retryDue = p && !Lyrics.hasLyrics && !Lyrics.loading
                && Date.now() - root.lastLyricsRequestAt >= 30000;
            if (key !== root.lastTrackKey || retryDue)
                root.syncLyrics();
            root.updateLine();
        }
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
            opacity: Lyrics.loading && !root.lyricsReady ? 0 : 0.85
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
                    text: line.empty ? "♪" : line.modelData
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
