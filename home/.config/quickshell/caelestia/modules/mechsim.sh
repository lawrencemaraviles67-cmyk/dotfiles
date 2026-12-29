#!/usr/bin/env bash
# Drives MechSim (https://github.com/cjlangan/mechsim, AUR: mechsim) from the shell settings.
#   mechsim.sh apply <pack> <volume 0-100>   write its config and (re)start it
#   mechsim.sh off                           stop it
cfg="${XDG_CONFIG_HOME:-$HOME/.config}/mechsim/config"
say() { command -v notify-send >/dev/null 2>&1 && notify-send -a Caelestia "$1" "$2"; }
command -v mechsim >/dev/null 2>&1 || { [ "$1" = apply ] && say "MechSim is not installed" "Install it with: yay -S mechsim  (and: sudo usermod -aG input \$USER, then log out and in)"; exit 0; }
case "$1" in
apply)
    mkdir -p "$(dirname "$cfg")"
    touch "$cfg"
    setkv() { if grep -q "^$1=" "$cfg"; then sed -i "s|^$1=.*|$1=$2|" "$cfg"; else printf '%s=%s\n' "$1" "$2" >> "$cfg"; fi; }
    setkv PACK "$2"
    setkv VOLUME "$3"
    setkv NOTIFY 0
    mechsim rest >/dev/null 2>&1 || mechsim on >/dev/null 2>&1
    ;;
off)
    mechsim off >/dev/null 2>&1
    ;;
esac
