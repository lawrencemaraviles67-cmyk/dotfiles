#!/bin/bash
src=$(cat ~/.local/state/caelestia/wallpaper/path.txt)
case "$src" in
  *.mp4|*.mkv|*.webm|*.mov|*.gif) src=~/.cache/wallpaper-frame.png ;;
esac
ffmpeg -loglevel error -y -i "$src" -frames:v 1 -q:v 2 /usr/share/sddm/themes/pixie/assets/background.jpg
