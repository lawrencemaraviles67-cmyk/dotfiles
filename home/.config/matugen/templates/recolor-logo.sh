#!/usr/bin/env bash

INPUT="$HOME/Pictures/harddemon.png"
OUTPUT="$HOME/.config/fastfetch/logo-recolored.png"
COLOR="{{colors.primary.default.hex}}"

# Check if the file in /tmp exists before running ImageMagick
if [ -f "$INPUT" ]; then

magick "$INPUT" -alpha set -channel RGB -colorspace Gray +level-colors black,"$COLOR" +channel "$OUTPUT"

fi
