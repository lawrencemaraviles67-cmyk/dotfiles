#!/usr/bin/env bash
# Prints "section<TAB>label<TAB>value" lines for the About laptop page.
p() { local v; v=$(printf '%s' "$3" | sed -E 's/^[[:space:]]+//; s/[[:space:]]+$//; s/[[:space:]]+/ /g'); [ -n "$v" ] && printf '%s\t%s\t%s\n' "$1" "$2" "$v"; return 0; }
d=/sys/class/dmi/id
rd() { [ -r "$d/$1" ] && tr -d '\n' < "$d/$1"; }
clean() { sed -E 's/^(To Be Filled By O\.E\.M\.|Default string|System Product Name|Not Specified|None|N\/A)$//I'; }

# ---- install date: works on any distro, tries the most exact source first
. /etc/os-release 2>/dev/null
distro=${NAME:-Linux}
inst=""
if [ -r /var/log/pacman.log ]; then                       # Arch and friends
    t=$(head -1 /var/log/pacman.log | sed -n 's/^\[\([^]]*\)\].*/\1/p')
    [ -n "$t" ] && inst=$(date -d "$t" +%s 2>/dev/null)
fi
if [ -z "$inst" ] && command -v rpm >/dev/null 2>&1; then   # Fedora, openSUSE, RHEL
    inst=$(rpm -q filesystem --qf '%{INSTALLTIME}\n' 2>/dev/null | grep -E '^[0-9]+$' | sort -n | head -1)
fi
if [ -z "$inst" ] && [ -d /var/log/installer ]; then        # Debian, Ubuntu, Mint
    inst=$(stat -c %W /var/log/installer 2>/dev/null); [ "${inst:-0}" -gt 0 ] || inst=$(stat -c %Y /var/log/installer 2>/dev/null)
fi
if [ -z "$inst" ]; then                                    # anything else: when the filesystem was made
    for f in / /etc/machine-id /etc/hostname; do
        b=$(stat -c %W "$f" 2>/dev/null)
        [ "${b:-0}" -gt 0 ] && { inst=$b; break; }
    done
fi
if [ -n "$inst" ]; then
    now=$(date +%s); days=$(( (now - inst) / 86400 ))
    p Installation "$distro installed on" "$(date -d "@$inst" "+%A, %-d %B %Y")"
    p Installation "Time with this install" "$days days"
    p _hero sub "$distro installed on $(date -d "@$inst" '+%-d %B %Y') ($days days ago)"
fi
p Installation "Operating system" "${PRETTY_NAME:-$NAME}"
p Installation "Based on" "${ID_LIKE}"
p Installation "Kernel" "$(uname -r)"
p Installation "Architecture" "$(uname -m)"
p Installation "Hostname" "$(hostname 2>/dev/null || cat /etc/hostname)"
p Installation "Uptime" "$(uptime -p 2>/dev/null | sed 's/^up //')"
if command -v pacman >/dev/null; then pk="$(pacman -Q 2>/dev/null | wc -l) installed, $(pacman -Qe 2>/dev/null | wc -l) chosen by you"
elif command -v dpkg-query >/dev/null; then pk="$(dpkg-query -f '.\n' -W 2>/dev/null | wc -l) installed (apt)"
elif command -v rpm >/dev/null; then pk="$(rpm -qa 2>/dev/null | wc -l) installed (rpm)"
elif command -v xbps-query >/dev/null; then pk="$(xbps-query -l 2>/dev/null | wc -l) installed (xbps)"
elif command -v apk >/dev/null; then pk="$(apk info 2>/dev/null | wc -l) installed (apk)"
elif command -v nix-store >/dev/null; then pk="$(nix-store -q --requisites /run/current-system 2>/dev/null | wc -l) store paths (nix)"
fi
p Installation "Packages" "$pk"
command -v flatpak >/dev/null && p Installation "Flatpak apps" "$(flatpak list --app 2>/dev/null | wc -l)"
command -v hyprctl >/dev/null && p Installation "Compositor" "Hyprland $(hyprctl version 2>/dev/null | head -1 | sed -E 's/ built from.*//; s/^Hyprland //')"
p Installation "Boot mode" "$([ -d /sys/firmware/efi ] && echo UEFI || echo BIOS)"

# ---- the machine
vendor=$(rd sys_vendor | clean); model=$(rd product_name | clean); ver=$(rd product_version | clean)
fam=$(rd product_family | clean)
ct=$(rd chassis_type); case "$ct" in 3|4|5|6|7|13|15|16|17|23|24|35) ct=Desktop ;; 8|9|10|14) ct=Laptop ;; 11) ct=Handheld ;; 30) ct=Tablet ;; 31) ct=Convertible ;; 32) ct=Detachable ;; 1|2) ct=Other ;; esac
p Device "Manufacturer" "$vendor"
p Device "Model" "$model"
p Device "Version" "$ver"
p Device "Family" "$fam"
p Device "Type" "$ct"
p Device "Motherboard" "$(rd board_vendor | clean) $(rd board_name | clean)"
p Device "BIOS" "$(rd bios_vendor | clean) $(rd bios_version | clean)"
p Device "BIOS date" "$(rd bios_date)"
# no battery at all means it can only be a desktop PC
if ls /sys/class/power_supply/BAT* >/dev/null 2>&1; then p _hero kind laptop; else p _hero kind pc; fi
p _hero title "$(echo "$vendor $model" | sed 's/  */ /g; s/^ //; s/ $//')"

# ---- processor
if command -v lscpu >/dev/null; then
    l=$(LC_ALL=C lscpu)
    g() { echo "$l" | sed -n "s/^$1:[[:space:]]*//p" | head -1; }
    p Processor "Model" "$(g 'Model name' | sed 's/  */ /g')"
    case "$(g 'Vendor ID')" in AuthenticAMD) v=AMD ;; GenuineIntel) v=Intel ;; *) v=$(g 'Vendor ID') ;; esac
    p Processor "Maker" "$v"
    sock=$(g 'Socket(s)'); cps=$(g 'Core(s) per socket'); tpc=$(g 'Thread(s) per core')
    [ -n "$cps" ] && p Processor "Cores" "$(( ${cps:-1} * ${sock:-1} ))"
    p Processor "Threads" "$(nproc)"
    mx=$(g 'CPU max MHz' | cut -d. -f1); [ -n "$mx" ] && p Processor "Max speed" "$(awk -v m="$mx" 'BEGIN{printf "%.2f GHz", m/1000}')"
    p Processor "L2 cache" "$(g 'L2 cache')"
    p Processor "L3 cache" "$(g 'L3 cache')"
else
    p Processor "Model" "$(sed -n 's/^model name[[:space:]]*: //p' /proc/cpuinfo | head -1)"
    p Processor "Threads" "$(nproc)"
fi

# ---- graphics, network, sound
if command -v lspci >/dev/null; then
    lspci -mm 2>/dev/null | awk -F'"' '{print $2 "\t" $4 "\t" $6}' | while IFS=$'\t' read -r cls ven dev; do
        ven=$(echo "$ven" | sed -E 's/ Corporation| Inc\.|,//g; s/\[AMD\/ATI\]//; s/Advanced Micro Devices/AMD/')
        case "$cls" in
            *VGA*|*3D*|*Display*) p Graphics "Graphics card" "$ven $dev" ;;
            *Network*|*Ethernet*) p "Network and sound" "Network adapter" "$ven $dev" ;;
            *Audio*|*Multimedia*) p "Network and sound" "Sound" "$ven $dev" ;;
        esac
    done
else
    for c in /sys/class/drm/card[0-9]; do
        [ -r "$c/device/vendor" ] && p Graphics "Graphics card" "PCI $(cat $c/device/vendor) $(cat $c/device/device) (install pciutils for the name)"
    done
fi

# ---- memory
mt=$(awk '/MemTotal/{printf "%.1f GiB", $2/1048576}' /proc/meminfo)
st=$(awk '/SwapTotal/{ if ($2>0) printf "%.1f GiB", $2/1048576 }' /proc/meminfo)
p Memory "Installed memory" "$mt"
p Memory "Swap" "$st"
p Memory "In use now" "$(awk '/MemTotal/{t=$2} /MemAvailable/{a=$2} END{printf "%.1f GiB (%d%%)", (t-a)/1048576, (t-a)*100/t}' /proc/meminfo)"

# ---- storage
lsblk -dnP -o NAME,MODEL,SIZE,TYPE,ROTA 2>/dev/null | while read -r line; do
    NAME= MODEL= SIZE= TYPE= ROTA=
    eval "$line"
    [ "$TYPE" = disk ] || continue
    case "$NAME" in zram*|loop*|ram*) continue ;; esac
    kind=SSD; [ "$ROTA" = 1 ] && kind=HDD; case "$NAME" in nvme*) kind=NVMe ;; esac
    p Storage "$NAME" "${MODEL:+$MODEL, }$SIZE ($kind)"
done
p Storage "System drive" "$(df -h / | awk 'NR==2{print $3 " used of " $2 " (" $5 ")"}'), $(findmnt -no FSTYPE / 2>/dev/null)"

# ---- display
command -v hyprctl >/dev/null && hyprctl monitors 2>/dev/null | awk '
function out() { split(res, a, "@"); hz = sprintf("%.0f", a[2] + 0); printf "Display\t%s\t%s @ %s Hz, scale %s  %s\n", n, a[1], hz, sc, desc }
/^Monitor /{ if (n) out(); n = $2; res = ""; desc = ""; sc = ""; next }
/^[ \t]+[0-9]+x[0-9]+@/{ res = $1; next }
/^[ \t]+description:/{ sub(/^[ \t]+description: /, ""); desc = $0; next }
/^[ \t]+scale:/{ sc = $2; next }
END { if (n) out() }'

# ---- battery
for b in /sys/class/power_supply/BAT*; do
    [ -d "$b" ] || continue
    r() { [ -r "$b/$1" ] && tr -d '\n' < "$b/$1"; }
    n=$(basename "$b")
    p Battery "$n maker" "$(r manufacturer)"
    p Battery "$n model" "$(r model_name)"
    p Battery "$n type" "$(r technology)"
    p Battery "Charge" "$(r capacity)% ($(r status))"
    full=$(r energy_full); des=$(r energy_full_design)
    [ -z "$full" ] && { full=$(r charge_full); des=$(r charge_full_design); }
    [ -n "$des" ] && [ "$des" -gt 0 ] && p Battery "Health" "$(( full * 100 / des ))% of its original capacity"
    [ -n "$des" ] && [ -r "$b/energy_full_design" ] && p Battery "Designed capacity" "$(awk -v e="$des" 'BEGIN{printf "%.1f Wh", e/1000000}')"
    p Battery "Charge cycles" "$(r cycle_count)"
done
exit 0
