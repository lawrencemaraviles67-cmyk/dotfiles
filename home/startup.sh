#!/usr/bin/env bash
sleep 2
for _ in {1..30}; do qs -c caelestia ipc call parallax stop 2>/dev/null && break; sleep 1; done
killall mpvpaper 2>/dev/null
caelestia shell wallpaper set /home/kin/Pictures/117497448_p0.jpg &
/home/kin/.config/hypr/scripts/refresh_kitty_colors.sh
pkill -USR2 -x cava
cava-bg
