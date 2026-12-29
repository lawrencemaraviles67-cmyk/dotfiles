#!/usr/bin/env bash
# screenshot.sh <square|full|window|done> <grim|hyprshot> <folder> <1|0 copy> <1|0 notify> [file]
# square, full, window: takes the picture. done: copies and announces a file the lasso made.
# ocr, ocrfull: reads the text in a region or on the whole screen and copies it (needs grim, tesseract, wl-copy; arg 7 is the language, like eng+jpn)
mode=$1 method=${2:-grim} dir=${3:-$HOME/Pictures/Screenshots} copy=${4:-1} notify=${5:-1} file=$6 lang=${7:-eng}
dir=${dir/#\~/$HOME}
mkdir -p "$dir"
f=${file:-"$dir/Screenshot_$(date +%Y-%m-%d_%H-%M-%S).png"}
say() { [ "$notify" = 1 ] && command -v notify-send >/dev/null 2>&1 && notify-send -a Screenshot ${3:+-i "$3"} "$1" "$2"; }
need() { command -v "$1" >/dev/null 2>&1 || { say "Screenshot" "Install $1 first (sudo pacman -S $1)"; exit 1; }; }
onhypr() { [ -n "$HYPRLAND_INSTANCE_SIGNATURE" ]; }
finish() {
    [ -s "$f" ] || exit 0
    [ "$copy" = 1 ] && command -v wl-copy >/dev/null 2>&1 && wl-copy --type image/png < "$f"
    say "Screenshot saved" "$f" "$f"
    exit 0
}
[ "$mode" = done ] && { rm -f "${XDG_RUNTIME_DIR:-/tmp}"/caelestia-lasso-*.png; [ -s "$f" ] || say "Lasso screenshot failed" "The shape could not be saved. Run caelestia shell -l and look for Lasso"; finish; }
sleep 0.45   # lets the utilities panel slide away first
case $mode in ocr|ocrfull)
    need grim; need tesseract
    for l in ${lang//+/ }; do
        tesseract --list-langs 2>/dev/null | grep -qx "$l" || { say "Text recognition" "Language data for $l is missing. Install it: sudo pacman -S tesseract-data-$l  (or the AUR package for it)"; exit 1; }
    done
    img="${XDG_RUNTIME_DIR:-/tmp}/caelestia-ocr.png"
    if [ "$mode" = ocr ]; then
        need slurp
        g=$(slurp -d) || exit 0
        [ -n "$g" ] || exit 0
        grim -g "$g" "$img"
    else
        grim "$img"
    fi
    [ -s "$img" ] || exit 1
    # a bigger picture reads better
    command -v magick >/dev/null 2>&1 && magick "$img" -resize 200% "$img" 2>/dev/null
    txt=$(tesseract "$img" - -l "$lang" --psm 6 2>/dev/null | tr -d '\f' | sed -e 's/[[:space:]]*$//')
    rm -f "$img"
    if [ -z "$(printf '%s' "$txt" | tr -d '[:space:]')" ]; then say "Text recognition" "No text found"; exit 0; fi
    command -v wl-copy >/dev/null 2>&1 && printf '%s' "$txt" | wl-copy
    say "Text copied" "$(printf '%s' "$txt" | head -c 240)"
    exit 0 ;;
esac
if [ "$method" = hyprshot ] && onhypr; then
    need hyprshot
    case $mode in
        square) hyprshot -m region -o "$dir" -f "$(basename "$f")" -s ;;
        full) hyprshot -m output -m active -o "$dir" -f "$(basename "$f")" -s ;;
        window) hyprshot -m window -m active -o "$dir" -f "$(basename "$f")" -s ;;
    esac
    finish
fi
need grim
case $mode in
    full) grim "$f" ;;
    square)
        need slurp
        g=$(slurp -d) || exit 0
        [ -n "$g" ] && grim -g "$g" "$f"
        ;;
    window)
        if onhypr && command -v hyprctl >/dev/null 2>&1; then
            g=$(hyprctl -j activewindow 2>/dev/null | python3 -c 'import json,sys
try:
    d=json.load(sys.stdin); print("%d,%d %dx%d"%(d["at"][0],d["at"][1],d["size"][0],d["size"][1]))
except Exception:
    pass')
        fi
        if [ -n "$g" ]; then grim -g "$g" "$f"; else say "Screenshot" "No focused window found, took the whole screen"; grim "$f"; fi
        ;;
esac
finish
