#!/usr/bin/env bash

DIR="$1"
STATE_FILE="/tmp/hypr_cursor_accel"
NOW=$(date +%s%3N)

# Read last press timestamp and current step size
if [[ -f "$STATE_FILE" ]]; then
    read -r LAST_TIME LAST_DIR STEP < "$STATE_FILE"
else
    LAST_TIME=0
    LAST_DIR=""
    STEP=10
fi

# If held (repeated within 150ms in the same direction), ramp up speed up to 80px
if [[ "$DIR" == "$LAST_DIR" && $((NOW - LAST_TIME)) -lt 150 ]]; then
    STEP=$((STEP + 5))
    (( STEP > 80 )) && STEP=80
else
    STEP=10
fi

echo "$NOW $DIR $STEP" > "$STATE_FILE"

case "$DIR" in
    up)    ydotool mousemove -- 0 -$STEP ;;
    down)  ydotool mousemove -- 0 $STEP ;;
    left)  ydotool mousemove -- -$STEP 0 ;;
    right) ydotool mousemove -- $STEP 0 ;;
esac
