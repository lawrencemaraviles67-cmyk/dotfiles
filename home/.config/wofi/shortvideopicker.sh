#!/usr/bin/env bash

WALLPAPER_DIR="/home/kin/Pictures"
TEMP_STATIC_IMG="/tmp/current_wallpaper.png"

# Dynamically lists all actual mp4 and webm files in Downloads
SelectedWallpaper=$(find "$WALLPAPER_DIR" -maxdepth 1 -type f \( -iname "*.mp4" -o -iname "*.webm" \) -printf "%f\n" | wofi --show dmenu --conf "$HOME/.config/wofi/wallpaper_config")

if [ -n "$SelectedWallpaper" ]; then
    # 1. Kill old backends completely to clear the canvas
    killall mpvpaper 2>/dev/null
    sleep 0.2

    # 2. Extract a single frame at exactly 10 seconds into a temporary PNG (overwrites older one)
    ffmpeg -y -ss 00:00:06 -i "$WALLPAPER_DIR/$SelectedWallpaper" -frames:v 1 "$TEMP_STATIC_IMG" >/dev/null 2>&1

    # 3. Run the video wallpaper cleanly using native mpv window properties
    mpvpaper -o "--hwdec=auto-safe --vo-gpu --loop --no-audio" eDP-1 "$WALLPAPER_DIR/$SelectedWallpaper" &
    sleep 1.2
    caelestia shell wallpaper set "/tmp/current_wallpaper.png"
    sleep 1.5
 matugen image --source-color-index 0 "/tmp/current_wallpaper.png"
sleep 0.01
$HOME/.config/hypr/scripts/refresh_kitty_colors.sh
pkill -USR2 cava
sleep 0.01
cat ~/.local/state/caelestia/sequences.txt 2> /dev/null
fi
