#!/bin/bash

MONITOR="eDP-1"

# Get current transform value
CURRENT_TRANSFORM=$(hyprctl monitors -j | jq -r ".[] | select(.name == \"$MONITOR\") | .transform")

# Cycle to the next state (0 -> 1 -> 2 -> 3 -> 0)
NEXT_TRANSFORM=$(( (CURRENT_TRANSFORM + 1) % 4 ))

# Use valid Lua syntax via hl.monitor()
hyprctl eval "hl.monitor({ output = \"$MONITOR\", mode = \"preferred\", position = \"auto\", scale = 1, transform = $NEXT_TRANSFORM })"
