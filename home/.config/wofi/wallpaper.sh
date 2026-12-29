#!/usr/bin/env bash

# 1. Define your Caelestia wallpaper directory path
WALLPAPER_DIR="$HOME/Pictures/Wallpapers"

# 2. Check if the directory exists
if [ ! -d "$WALLPAPER_DIR" ]; then
    notify-send "Wallpaper Error" "Directory $WALLPAPER_DIR not found."
    exit 1
fi

# 3. Use find and wofi to list files and prompt selection
# Treats space-separated arguments or single-line targets neatly
SELECTED_WALLPAPER=$(find "$WALLPAPER_DIR" -type f \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \) -printf "%f\n" | sort | wofi --dmenu --prompt "Choose Wallpaper:")

# 4. If a selection was made, apply it using Caelestia's native CLI handler
if [ -n "$SELECTED_WALLPAPER" ]; then
    # Triggers backend switch and material UI theme regeneration
    caelestia shell wallpaper set "$WALLPAPER_DIR/$SELECTED_WALLPAPER"
         
    # Optional: System confirmation pop-up
    notify-send "Theme Updated" "Applied wallpaper: $SELECTED_WALLPAPER"
   sleep 0.4
 matugen image --source-color-index 0 "$WALLPAPER_DIR/$SELECTED_WALLPAPER"
sleep 0.01
$HOME/.config/hypr/scripts/refresh_kitty_colors.sh
pkill -USR2 cava
sleep 0.01
cat ~/.local/state/caelestia/sequences.txt 2> /dev/null
awww-daemon
pkill glava
awww img "$WALLPAPER_DIR/$SELECTED_WALLPAPER" --transition-type center --transition-duration 2
pkill mpvpaper
sleep 2.1
 ~/startup.sh
# cava-bg
# sleep 0.2
# cava-bg
# sleep 0.1
# cava-bg
fi
