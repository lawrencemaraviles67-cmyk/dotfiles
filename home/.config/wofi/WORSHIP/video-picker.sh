#!/usr/bin/env bash

WALLPAPER_DIR="/home/kin/Pictures"
THUMB_DIR="/tmp/wallpaper_thumbs"
TEMP_STATIC_IMG="/tmp/current_wallpaper.png"

mkdir -p "$THUMB_DIR"

# Generate thumbnails if they don't exist and format input for Rofi
generate_list() {
    find "$WALLPAPER_DIR" -maxdepth 1 -type f \( -iname "*.mp4" -o -iname "*.webm" -o -iname "*.mkv" \) -printf "%f\n" | sort | while read -r file; do
        thumb="$THUMB_DIR/${file}.png"
        if [ ! -f "$thumb" ]; then
            ffmpeg -y -ss 00:00:06 -i "$WALLPAPER_DIR/$file" -vframes 1 -vf "scale=320:-1" "$thumb" >/dev/null 2>&1
        fi
        # Pass the filename and its icon path to Rofi using null-byte separators
        printf "%s\0icon\x1f%s\n" "$file" "$thumb"
    done
}

# Launch Rofi in dmenu mode with icons enabled and an inline grid theme
SelectedWallpaper=$(generate_list | rofi -dmenu -i -show-icons -p "Wallpaper" \
    -theme-str 'window { width: 65%; } listview { columns: 3; lines: 3; } element { orientation: vertical; padding: 10px; } element-icon { size: 160px; } element-text { horizontal-align: 0.5; }')

if [ -n "$SelectedWallpaper" ]; then
    # 1. Kill old backends completely to clear the canvas
    qs -c caelestia ipc call parallax stop 2>/dev/null
    killall mpvpaper 2>/dev/null
    ffmpeg -y -ss 00:00:06 -i "$WALLPAPER_DIR/$SelectedWallpaper" -frames:v 1 "$TEMP_STATIC_IMG" >/dev/null 2>&1
    sleep 0.2
    caelestia shell wallpaper set "/tmp/current_wallpaper.png"
    sleep 0.4
    matugen image --source-color-index 0 "/tmp/current_wallpaper.png"
    sleep 0.01
    $HOME/.config/hypr/scripts/refresh_kitty_colors.sh
    pkill -USR2 -x cava
    sleep 0.01
    cat ~/.local/state/caelestia/sequences.txt 2> /dev/null
    /home/kin/.config/wofi/awww-zoomed.sh "/tmp/current_wallpaper.png" --transition-type any --transition-duration 2 --transition-fps 60  --transition-step 255 >/dev/null 2>&1
    sleep 2.001
    cava-bg
    qs -c caelestia ipc call parallax set "$WALLPAPER_DIR/$SelectedWallpaper"

cat << EOF > "$HOME/startup.sh"
#!/usr/bin/env bash
WALLPAPER_DIR="/home/kin/Pictures"
ffmpeg -y -ss 00:00:06 -i "\$WALLPAPER_DIR/$SelectedWallpaper" -frames:v 1 "/tmp/current_wallpaper.png" > /dev/null 2>&1 && /home/kin/.config/wofi/awww-zoomed.sh "/tmp/current_wallpaper.png" --transition-type any --transition-duration 2 --transition-step 255 >/dev/null 2>&1
sleep 2
# wait for caelestia to be up (max 30s), then hand the video to the parallax
for _ in {1..30}; do
    qs -c caelestia ipc call parallax stop 2>/dev/null && break
    sleep 1
done
killall mpvpaper 2>/dev/null
qs -c caelestia ipc call parallax set "\$WALLPAPER_DIR/$SelectedWallpaper"
glava &
caelestia shell wallpaper set "/tmp/current_wallpaper.png" & noctalia msg config-reload
sleep 0.4
matugen image --source-color-index 0 "/tmp/current_wallpaper.png"
sleep 0.01
\$HOME/.config/hypr/scripts/refresh_kitty_colors.sh
 pkill -USR2 -x cava
sleep 0.01
cat ~/.local/state/caelestia/sequences.txt 2> /dev/null
noctalia msg config-reload
 cava-bg
EOF
fi
