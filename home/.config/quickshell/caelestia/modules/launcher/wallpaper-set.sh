#!/usr/bin/env bash
# Set a wallpaper from the launcher.
#   wallpaper-set.sh <static|live> <file> [transition ms] [1 = also write ~/startup.sh]
# static: a still picture (a video becomes its frame at 6 seconds). live: a video keeps playing.
# The new picture goes in first, so the shell's own wallpaper transition plays over what is on screen. A video wallpaper is
# started after it, and the old one (mpvpaper) is stopped once the transition is over.
mode=${1:-live} file=$2 ms=${3:-1200} startup=${4:-0}
[ -f "$file" ] || exit 1
tmp="${XDG_CACHE_HOME:-$HOME/.cache}/caelestia/wallpaper-frame.png"
mkdir -p "$(dirname "$tmp")"

case "${file,,}" in
    *.mp4|*.webm|*.mkv|*.mov) video=1 ;;
    *) video=0 ;;
esac

if [ "$video" = 1 ]; then
    rm -f "$tmp"
    ffmpeg -y -loglevel error -ss 00:00:06 -i "$file" -frames:v 1 "$tmp" </dev/null >/dev/null 2>&1
    [ -s "$tmp" ] || ffmpeg -y -loglevel error -i "$file" -frames:v 1 "$tmp" </dev/null >/dev/null 2>&1
    [ -s "$tmp" ] || exit 1
    img=$tmp
else
    img=$file
fi

hook="$HOME/.config/hypr/scripts/refresh_kitty_colors.sh"
have() { command -v "$1" >/dev/null 2>&1; }

# ~/startup.sh brings the same wallpaper back on login
write_startup() {
    local s="$HOME/startup.sh"
    {
        echo '#!/usr/bin/env bash'
        [ "$video" = 1 ] && printf 'ffmpeg -y -loglevel error -ss 00:00:06 -i %q -frames:v 1 %q >/dev/null 2>&1 </dev/null\n' "$file" "$tmp"
        echo 'sleep 2'
        echo 'for _ in {1..30}; do qs -c caelestia ipc call parallax stop 2>/dev/null && break; sleep 1; done'
        echo 'killall mpvpaper 2>/dev/null'
        [ "$mode" = live ] && [ "$video" = 1 ] && printf 'qs -c caelestia ipc call parallax set %q\n' "$file"
        printf 'caelestia shell wallpaper set %q &\n' "$img"
        [ -x "$hook" ] && printf '%q\n' "$hook"
        echo 'pkill -USR2 -x cava'
        have cava-bg && echo 'cava-bg'
    } > "$s"
    chmod +x "$s"
}

# 1. the new picture goes in as the shell's wallpaper (the shell draws its transition)
caelestia shell wallpaper set "$img"
sleep 0.35
# 2. a video wallpaper is swapped by the shell too: the new picture is revealed over the old video first (the same transition),
#    then the new video starts. If the shell cannot be reached the old way is used.
if [ "$mode" = live ] && [ "$video" = 1 ]; then
    qs -c caelestia ipc call parallax change "$file" >/dev/null 2>&1 || { killall mpvpaper >/dev/null 2>&1; qs -c caelestia ipc call parallax set "$file" >/dev/null 2>&1; }
else
    qs -c caelestia ipc call parallax unset >/dev/null 2>&1 || { qs -c caelestia ipc call parallax stop >/dev/null 2>&1; killall mpvpaper >/dev/null 2>&1; }
fi
killall glava >/dev/null 2>&1
[ -x "$hook" ] && "$hook"
pkill -USR2 -x cava >/dev/null 2>&1

have cava-bg && { cava-bg >/dev/null 2>&1 & }
[ "$startup" = 1 ] && write_startup
exit 0
