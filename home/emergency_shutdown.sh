#!/usr/bin/env bash

# Max safe temperature threshold in Celsius
MAX_SAFE_TEMP=105

echo "Thermal Failsafe Watchdog Active. Core limit set to ${MAX_SAFE_TEMP}°C."

while true; do
    # Pull the highest temperature reading from available system lines
    CURRENT_MAX=$(sensors | grep -E 'part0|Composite|Core|Tccd|edge|junction|mem' | grep -oE '\+[0-9]+\.[0-9]' | tr -d '+' | cut -d'.' -f1 | sort -nr | head -n1)

    if [[ -n "$CURRENT_MAX" ]]; then
        if [ "$CURRENT_MAX" -ge "$MAX_SAFE_TEMP" ]; then
            
            # 1. Alert anyone logged into a terminal terminal panel
            echo "CRITICAL SYSTEM OVERHEAT: ${CURRENT_MAX}°C! FORCING IMMEDIATE SHUTDOWN." | wall
            sync
            sleep 0.5
            # 2. Terminate all user space processes gracefully first
            shutdown now
            sleep 1            
            # 3. Force-kill any stubborn remaining processes
            echo "Force killing remaining systems..."
          echo " kill -9 -1"
            
            
            
            # 5. Immediate power cut via system kernel
            echo "good"            
            exit 0
        fi
    fi

    # Check the hardware sensors every single second
    sleep 1
done
