#!/bin/sh
# toggle | open | close the second launcher, starting its own quickshell process if needed
act="${1:-toggle}"
if qs -c launcher2 ipc call launcher2 "$act" >/dev/null 2>&1; then exit 0; fi
qs -c launcher2 -d >/dev/null 2>&1
for _ in $(seq 40); do
    if qs -c launcher2 ipc call launcher2 "$act" >/dev/null 2>&1; then exit 0; fi
    sleep 0.15
done
exit 1
