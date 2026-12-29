import QtQuick
import Quickshell
import qs.services

// The wallpaper follows what is playing: the thumbnail of the playing video (or the cover), or the video
// file itself as a live wallpaper. When playback stops the wallpaper you had comes back.
Scope {
    id: root

    readonly property var pl: Players.active
    readonly property bool playing: pl?.isPlaying ?? false
    readonly property string art: pl?.trackArtUrl ?? ""
    readonly property string who: ((pl?.identity ?? "") + " " + (pl?.desktopEntry ?? "")).toLowerCase()
    readonly property string src: String((pl?.metadata ?? {})["xesam:url"] ?? "")
    readonly property bool videoPlayer: /firefox|chrom|brave|vivaldi|zen|librewolf|edge|opera|mpv|vlc|celluloid|haruna|totem|smplayer|youtube|plex|jellyfin/.test(who)
    readonly property bool localVideo: src.startsWith("file://") && /\.(mp4|mkv|webm|mov|avi|m4v)$/i.test(src)
    readonly property string sh: decodeURIComponent(Qt.resolvedUrl("mediawall.sh").toString().replace("file://", ""))
    readonly property string setter: decodeURIComponent(Qt.resolvedUrl("launcher/wallpaper-set.sh").toString().replace("file://", ""))
    readonly property bool eligible: ExtrasState.mwOn && !ExtrasState.ultraPerf && playing && (!ExtrasState.mwVideoOnly || videoPlayer)
    property bool applied: false
    property string last: ""

    function run(args: var): void {
        Quickshell.execDetached(["bash", root.sh].concat(args));
    }

    function apply(): void {
        const wantVideo = ExtrasState.mwVideoMode && localVideo;
        const key = (wantVideo ? "v:" + src : "t:" + art);
        if (!wantVideo && !art)
            return;
        if (key === last)
            return;
        last = key;
        run(["save"]);
        applied = true;
        if (wantVideo)
            run(["video", src]);
        else
            run(["thumb", art, setter, String(ExtrasState.wtMs), "0"]);
    }

    Timer {
        id: settle

        interval: root.eligible ? 1500 : 6000
        onTriggered: {
            if (root.eligible)
                root.apply();
            else if (root.applied) {
                root.applied = false;
                root.last = "";
                root.run(["restore", root.setter, String(ExtrasState.wtMs)]);
            }
        }
    }

    // a short wait so a track that is only loading, or a quick pause, does not swap the wallpaper
    onEligibleChanged: settle.restart()
    onArtChanged: if (eligible)
        settle.restart()
    onSrcChanged: if (eligible)
        settle.restart()
}
