#!/usr/bin/env bash
# ROFI_RETV is 0 when Rofi first initializes the mode, and 1/2 when clicked/selected
if [ "$ROFI_RETV" -ne 0 ]; then
    nohup orbit >/dev/null 2>&1 &
    exit 0
fi
echo "Launch Orbit"
