#!/usr/bin/env bash

MONITOR="eDP-1"
SETTINGS="preferred,auto,1"

OPTIONS="Normal\n90\n180\n270\360"

CHOICE=$(printf "%b" "$OPTIONS" | wofi --dmenu --prompt "Screen Rotation:" --width 300 --height 250 --cache-file /dev/null)

# Map choices, including '4' and '360 Degrees' to 0
case "$CHOICE" in
    "Normal"|"0"|"360 Degrees"|"4") ROTATION=0 ;;
    "90 Degrees"|"1")               ROTATION=1 ;;
    "180 Degrees"|"2")              ROTATION=2 ;;
    "270 Degrees"|"3")              ROTATION=3 ;;
    *)                              exit 0 ;; 
esac

# Execute the rotation
hyprctl keyword monitor "$MONITOR,$SETTINGS,transform,$ROTATION"
