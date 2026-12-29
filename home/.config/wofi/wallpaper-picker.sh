#!/usr/bin/env bash

# Directory for user 'kin'
WALLPAPER_DIR="/home/kin/Pictures"

# Check and start the awww-daemon
if ! pgrep -x "awww-daemon" > /dev/null; then
    awww-daemon &
    sleep 0.5
fi

# Filter your three specific files via Wofi
SelectedWallpaper=$(printf "11.gif\nblack.gif\nYO.png\nminimalist-purple.jpg\nviolet.jpg\n4k-space.jpg\ntung.jpg\nNikola.png\nlam.jpg\nwin.png\ngifas.gif\nSpace_station.png\nRoblox.png\nGung.jpg\nNeonDistrict.png" | wofi --show dmenu --conf "$HOME/.config/wofi/wallpaper_config")

# Send the image path to the awww binary
if [ -n "$SelectedWallpaper" ]; then
    awww img "$WALLPAPER_DIR/$SelectedWallpaper" \
        --transition-type "center" \
        --transition-duration 2

     # ---> ADD THESE TWO LINES HERE <---
    wal -i "$WALLPAPER_DIR/$SelectedWallpaper" -q
    kitty @ set-colors -a "~/.cache/wal/colors-kitty.conf"

    # Copy the template straight into CAVA's config folder (No quotes around $HOME)
    cp $HOME/.cache/wal/cava-config $HOME/.config/cava/config

    # Set kitty terminal colors (Quotes only around the actual path)
    kitty @ set-colors -a $HOME/.cache/wal/colors-kitty.conf

    # Reload Waybar to apply the new imported CSS colors
    pkill waybar
    waybar &

    # Generate Matugen colors safely using the internal config mapping
    matugen image "$WALLPAPER_DIR/$SelectedWallpaper"
fi
