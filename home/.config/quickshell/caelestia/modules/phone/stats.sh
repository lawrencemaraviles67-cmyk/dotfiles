#!/bin/sh
# One snapshot of system stats for the phone, as "key value..." lines
read up _ < /proc/uptime; echo "uptime $up"
head -n1 /proc/stat
awk '/^MemTotal:/{t=$2} /^MemAvailable:/{a=$2} END{print "mem", t-a, t}' /proc/meminfo
df -kP / | awk 'NR==2{print "disk", $3, $3+$4}'

# Real network cards only, so VPNs and containers aren't counted twice
rx=0; tx=0
for i in /sys/class/net/*; do
    [ -e "$i/device" ] || continue
    rx=$((rx + $(cat "$i/statistics/rx_bytes" 2>/dev/null || echo 0)))
    tx=$((tx + $(cat "$i/statistics/tx_bytes" 2>/dev/null || echo 0)))
done
echo "net $rx $tx"

for h in /sys/class/hwmon/hwmon*; do
    case "$(cat "$h/name" 2>/dev/null)" in
        k10temp|coretemp|zenpower|cpu_thermal) echo "cputemp $(cat "$h/temp1_input" 2>/dev/null)"; break ;;
    esac
done

sed -n 's/^model name[[:space:]]*: //p' /proc/cpuinfo | head -n1 |
    sed 's/([RTM]*)//g; s/\( CPU\)* @.*//; s/ with Radeon.*//; s/ [0-9]*-Core Processor//; s/  */ /g; s/^/cpuname /'

# Name the card the usage comes from (looked up by id, so a sleeping card stays asleep)
card=
for d in /sys/class/drm/card*/device; do
    [ -r "$d/vendor" ] || continue
    if [ "$(cat "$d/vendor")" = 0x10de ]; then card=$d; break; fi
    if [ -z "$card" ] || [ -r "$d/gpu_busy_percent" ]; then card=$d; fi
done
if [ -n "$card" ]; then
    vendor=$(cat "$card/vendor"); model=$(cat "$card/device")
    case "$vendor" in 0x10de) brand=NVIDIA ;; 0x1002) brand=AMD ;; 0x8086) brand=Intel ;; *) brand= ;; esac
    name=$(awk -v v="${vendor#0x}" -v d="${model#0x}" '
        /^[0-9a-f]/ { hit = ($1 == v); next }
        hit && /^\t[0-9a-f]/ && $1 == d {
            sub(/^\t[0-9a-f]+[ \t]+/, "")
            if (match($0, /\[.*\]/)) $0 = substr($0, RSTART + 1, RLENGTH - 2)
            print; exit
        }' "${PCI_IDS:-/usr/share/hwdata/pci.ids}" 2>/dev/null)
    echo "gpuname $brand ${name:-graphics}"
fi

# Don't wake a sleeping NVIDIA card just to read it
asleep=
for d in /sys/class/drm/card*/device; do
    [ "$(cat "$d/vendor" 2>/dev/null)" = 0x10de ] && [ "$(cat "$d/power/runtime_status" 2>/dev/null)" = suspended ] && asleep=1
done
if [ -z "$asleep" ] && command -v nvidia-smi >/dev/null 2>&1; then
    out=$(nvidia-smi --query-gpu=utilization.gpu,temperature.gpu --format=csv,noheader,nounits 2>/dev/null | head -n1 | tr -d ',')
    case "$out" in [0-9]*) echo "gpu $out"; exit 0 ;; esac
fi
for d in /sys/class/drm/card*/device; do
    [ -r "$d/gpu_busy_percent" ] || continue
    t=$(cat "$d"/hwmon/hwmon*/temp1_input 2>/dev/null | head -n1)
    echo "gpu $(cat "$d/gpu_busy_percent") $(( ${t:-0} / 1000 ))"
    exit 0
done
[ -n "$asleep" ] && echo "gpusleep"
exit 0
