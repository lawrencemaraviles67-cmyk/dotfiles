#!/bin/sh

# Set the base directory to your main Pictures folder
BASE_DIR="$HOME/Pictures"

# 1. Define theme names for the Wofi menu interface
THEMES="1. Space Theme\n2. Help Me Theme\n3. Cyberpunk Theme"

# 2. Launch the visual menu selection grid using Wofi
CHOICE=$(printf "%b" "$THEMES" | wofi --dmenu \
    --width=35% \
    --height=25% \
    --location=center \
    --prompt="Load Desktop Environment..." \
    --layer=overlay \
    --insensitive)

# Exit instantly if the user closes or escapes the menu
[ -z "$CHOICE" ] && exit 0

# 3. Process the selections and link the exact assets
case "$CHOICE" in
    *"Space Theme"*)
        echo "Launching Space Environment..."
        # Set static color palette wallpaper via Caelestia
        caelestia shell wallpaper set "$BASE_DIR/Wallpapers/wallpaper.png" 2>/dev/null
        
        # Reset current video background backend engines
        qs -c caelestia ipc call parallax stop; killall mpvpaper 2>/dev/null
        sleep 0.2
        
        # Load matching live space background loop
        qs -c caelestia ipc call parallax set "$BASE_DIR/travel_space.mp4" 2> /dev/null &
        cat << 'EOF' > ~/startup.sh
#!/bin/sh
qs -c caelestia ipc call parallax set ~/Pictures/travel_space.mp4 2>/dev/null && qs -c caelestia ipc call parallax set ~/Pictures/travel_space.mp4 2>/dev/null
sleep 0.4
 matugen image --source-color-index 0 $BASE_DIR/Wallpapers/wallpaper.png
sleep 0.01
$HOME/.config/hypr/scripts/refresh_kitty_colors.sh
pkill -USR2 cava
sleep 0.01
cat ~/.local/state/caelestia/sequences.txt 2>/dev/null
EOF
killall glava
sleep 0.4
 matugen image --source-color-index 0 $BASE_DIR/Wallpapers/wallpaper.png
sleep 0.01
$HOME/.config/hypr/scripts/refresh_kitty_colors.sh
pkill -USR2 cava
sleep 0.01
cat ~/.local/state/caelestia/sequences.txt 2> /dev/null
        ;;        
    *"Help Me Theme"*)
        echo "Launching Cozy Lofi Environment..."
        # Set static color palette wallpaper via Caelestia
        caelestia shell wallpaper set "$BASE_DIR/Wallpapers/output.png" 2>/dev/null
        
        qs -c caelestia ipc call parallax stop; killall mpvpaper 2>/dev/null
        sleep 0.2
        
        # Load matching live cozy lofi sleep cycle background loop
        qs -c caelestia ipc call parallax set "$BASE_DIR/sleep.mp4" 2>/dev/null && qs -c caelestia ipc call parallax set "$BASE_DIR/sleep.mp4" 2>/dev/null &
cat << 'EOF' > ~/startup.sh
#!/bin/sh
 glava & disown
 qs -c caelestia ipc call parallax set ~/Pictures/sleep.mp4 && qs -c caelestia ipc call parallax set ~/Pictures/sleep.mp4
sleep 0.6
matugen image --source-color-index 0 $BASE_DIR/Wallpapers/output.png
sleep 0.6
$HOME/.config/hypr/scripts/refresh_kitty_colors.sh
pkill -USR2 cava
sleep 0.6
cat ~/.local/state/caelestia/sequences.txt 2> /dev/null
cava-bg
EOF
glava &
sleep 0.4
matugen image --source-color-index 0 $BASE_DIR/Wallpapers/output.png
sleep 0.01
$HOME/.config/hypr/scripts/refresh_kitty_colors.sh
pkill -USR2 cava
sleep 0.01
cat ~/.local/state/caelestia/sequences.txt 2> /dev/null
       ;;
    *"Cyberpunk Theme"*)
        echo "Launching Futuristic Cyberpunk Environment..."
        # Set static color palette wallpaper via Caelestia
        caelestia shell wallpaper set "$BASE_DIR/Wallpapers/cybercity.png" 2>/dev/null
        
        qs -c caelestia ipc call parallax stop; killall mpvpaper 2>/dev/null
        sleep 0.2
        
        # Load matching live neon cyberpunk cockpit background loop
        qs -c caelestia ipc call parallax set "$BASE_DIR/cyber.mp4" 2> /dev/null &
        cat << 'EOF' > ~/startup.sh
#!/bin/sh
qs -c caelestia ipc call parallax set ~/Pictures/cyber.mp4 2>/dev/null
qs -c caelestia ipc call parallax set ~/Pictures/cyber.mp4 2>/dev/null
sleep 0.6
 matugen image --source-color-index 0 $BASE_DIR/Wallpapers/cybercity.png
sleep 0.6
$HOME/.config/hypr/scripts/refresh_kitty_colors.sh
pkill -USR2 cava
sleep 0.6
cat ~/.local/state/caelestia/sequences.txt 2> /dev/null
EOF
killall glava
sleep 0.4
 matugen image --source-color-index 0 $BASE_DIR/Wallpapers/cybercity.png
sleep 0.01
$HOME/.config/hypr/scripts/refresh_kitty_colors.sh
pkill -USR2 cava
sleep 0.01
cat ~/.local/state/caelestia/sequences.txt 2> /dev/null
        ;;
esac

echo "Theme suite loaded successfully!"

