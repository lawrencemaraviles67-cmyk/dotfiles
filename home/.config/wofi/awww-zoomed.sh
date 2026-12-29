#!/usr/bin/env bash
img="$1"; shift
out="/tmp/current_wallpaper_zoomed.png"
read -r z x y < <(qs -c caelestia ipc call parallax pos 2>/dev/null) || true
num='^-?[0-9]+(\.[0-9]+)?$'
[[ $z =~ $num && $x =~ $num && $y =~ $num ]] || { z=1.15; x=0.0424; y=0; }
ffmpeg -y -loglevel error -i "$img" -vf "crop=iw/$z:ih/$z:(iw-ow)/2-($x)*iw:(ih-oh)/2-($y)*ih" -frames:v 1 "$out" || out="$img"
exec awww img "$out" "$@"
