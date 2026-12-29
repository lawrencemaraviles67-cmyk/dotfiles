#!/usr/bin/env bash
# Wallpaper from what is playing.
#   mediawall.sh save
#   mediawall.sh thumb <art url> <wallpaper-set.sh> <transition ms> <startup 0|1>
#   mediawall.sh video <file or file:// url>
#   mediawall.sh restore <wallpaper-set.sh> <transition ms>
cache="${XDG_CACHE_HOME:-$HOME/.cache}/caelestia/media-wall"
state="${XDG_STATE_HOME:-$HOME/.local/state}"
mkdir -p "$cache"
cmd=$1; shift
case "$cmd" in
save)
    # only the first time, so a track change does not overwrite the real wallpaper
    [ -f "$cache/saved" ] && exit 0
    cur="$state/caelestia/wallpaper/current"
    p=$(readlink -f "$cur" 2>/dev/null)
    [ -f "$p" ] || p=$(cat "$cur" 2>/dev/null)
    : > "$cache/saved"
    printf '%s\n' "$p" > "$cache/saved.wall"
    cat "$state/caelestia-mpv-parallax" 2>/dev/null > "$cache/saved.live"
    ;;
thumb)
    url=$1 setter=$2 ms=${3:-1200} startup=${4:-0}
    out="$cache/thumb-$(printf '%s' "$url" | md5sum | cut -c1-12).jpg"
    if [ ! -s "$out" ]; then
        case "$url" in
            file://*) cp "$(python3 -c 'import sys,urllib.parse as u;print(u.unquote(u.urlparse(sys.argv[1]).path))' "$url")" "$out" ;;
            http*) curl -fsSL --max-time 15 -o "$out" "$url" ;;
        esac
    fi
    [ -s "$out" ] || exit 1
    # keep the cache small
    ls -1t "$cache"/thumb-*.jpg 2>/dev/null | tail -n +25 | xargs -r rm -f
    bash "$setter" static "$out" "$ms" "$startup"
    ;;
video)
    f=$1
    case "$f" in file://*) f=$(python3 -c 'import sys,urllib.parse as u;print(u.unquote(u.urlparse(sys.argv[1]).path))' "$f") ;; esac
    [ -f "$f" ] || exit 1
    qs -c caelestia ipc call parallax set "$f"
    ;;
restore)
    setter=$1 ms=${2:-1200}
    [ -f "$cache/saved" ] || exit 0
    p=$(cat "$cache/saved.wall" 2>/dev/null)
    live=$(cat "$cache/saved.live" 2>/dev/null)
    rm -f "$cache/saved" "$cache/saved.wall" "$cache/saved.live"
    if [ -n "$live" ] && [ -f "$live" ]; then
        bash "$setter" live "$live" "$ms" 0
    elif [ -f "$p" ]; then
        bash "$setter" static "$p" "$ms" 0
    fi
    ;;
esac
