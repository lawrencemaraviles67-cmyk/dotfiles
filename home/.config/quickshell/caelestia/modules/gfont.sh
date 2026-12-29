#!/usr/bin/env bash
# gfont.sh "Font Name": downloads a Google font once and prints the path of the file.
name="$1"
[ -n "$name" ] || exit 1
dir="$HOME/.local/share/fonts/caelestia"
mkdir -p "$dir"
safe=$(printf '%s' "$name" | tr -c 'A-Za-z0-9' '_')
file="$dir/$safe.ttf"
if [ ! -s "$file" ]; then
    q=$(printf '%s' "$name" | sed 's/ /+/g')
    # an old browser name makes Google answer with a plain .ttf link
    css=$(curl -fsSL -A "Mozilla/4.0" "https://fonts.googleapis.com/css2?family=$q" 2>/dev/null) || exit 2
    url=$(printf '%s' "$css" | grep -o 'https://[^)]*\.ttf' | head -1)
    [ -n "$url" ] || exit 3
    curl -fsSL "$url" -o "$file" || exit 4
    fc-cache -f "$dir" >/dev/null 2>&1
fi
echo "$file"
