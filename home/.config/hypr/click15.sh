#!/bin/bash
while true; do
    # 0xC0 is the raw mouse code for a left click in ydotool
    ydotool click 0xC0  

    # Wait for 15 minutes (15 * 60 = 900 seconds)
    sleep 900           
done
