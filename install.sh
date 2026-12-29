#!/usr/bin/env bash
# Dotfiles installer with a small menu (whiptail or dialog when installed, plain text otherwise).
# Run it from the repo:  bash install.sh        Options: --all (install everything, no menu)   --dry-run (only show what would change)
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
SRC="$HERE/home"
DRY=0; ALL=0
for a in "$@"; do case "$a" in --dry-run) DRY=1;; --all) ALL=1;; esac; done
[ -d "$SRC" ] || { echo "No home/ folder next to install.sh"; exit 1; }
BK="$HOME/dotfiles-backup-$(date +%Y%m%d_%H%M%S)"
UI=plain
command -v whiptail >/dev/null && UI=whiptail
[ "$UI" = plain ] && command -v dialog >/dev/null && UI=dialog
[ -t 0 ] || UI=plain

say() { if [ "$UI" = plain ]; then echo "$*"; else $UI --title "Dotfiles" --msgbox "$*" 18 72; fi; }
ask() { if [ "$UI" = plain ]; then read -r -p "$1 [y/N] " r; [[ "$r" =~ ^[Yy] ]]; else $UI --title "Dotfiles" --yesno "$1" 12 72; fi; }

# one entry per top-level thing: .config/<name>, .local/<kind>/<name>, or a file in ~
list_items() {
  (cd "$SRC" && { for d in .config/*; do [ -e "$d" ] && echo "$d"; done
                  for d in .local/share/* .local/state/* .local/bin; do [ -e "$d" ] && echo "$d"; done
                  for f in .[!.]* *; do [ -f "$f" ] && echo "$f"; done; } | sort -u)
}

pick_items() { # prints the chosen items, one per line
  mapfile -t ALLI < <(list_items)
  [ "${#ALLI[@]}" -gt 0 ] || { say "Nothing to install."; return 1; }
  if [ "$ALL" = 1 ]; then printf '%s\n' "${ALLI[@]}"; return 0; fi
  if [ "$UI" = plain ]; then
    i=1; for it in "${ALLI[@]}"; do printf '%3d) %s\n' "$i" "$it" >&2; i=$((i+1)); done
    read -r -p "Numbers to install (e.g. 1 3 5-8), or 'all': " sel </dev/tty
    if [ "$sel" = all ]; then printf '%s\n' "${ALLI[@]}"; return 0; fi
    for tok in $sel; do
      if [[ "$tok" =~ ^([0-9]+)-([0-9]+)$ ]]; then for ((k=${BASH_REMATCH[1]};k<=${BASH_REMATCH[2]};k++)); do echo "${ALLI[$((k-1))]:-}"; done
      elif [[ "$tok" =~ ^[0-9]+$ ]]; then echo "${ALLI[$((tok-1))]:-}"; fi
    done | grep -v '^$'
  else
    args=(); for it in "${ALLI[@]}"; do args+=("$it" "" ON); done
    $UI --title "Dotfiles" --checklist "Space selects, Enter installs. Whatever is replaced is backed up first." 24 72 15 "${args[@]}" 3>&1 1>&2 2>&3 | tr -d '"' | tr ' ' '\n' | grep -v '^$'
  fi
}

install_items() {
  local n=0
  while read -r it; do
    [ -n "$it" ] || continue
    if [ "$DRY" = 1 ]; then echo "would install ~/$it"; n=$((n+1)); continue; fi
    find "$SRC/$it" -type f 2>/dev/null | while read -r f; do
      rel="${f#"$SRC"/}"
      if [ -e "$HOME/$rel" ]; then mkdir -p "$BK/$(dirname "$rel")"; cp -a "$HOME/$rel" "$BK/$rel"; fi
      mkdir -p "$HOME/$(dirname "$rel")"; cp -a "$f" "$HOME/$rel"
    done
    echo "installed ~/$it"; n=$((n+1))
  done
  echo "$n item(s) $([ "$DRY" = 1 ] && echo 'checked (dry run, nothing changed)' || echo 'installed')."
  [ "$DRY" = 1 ] || [ ! -d "$BK" ] || echo "Replaced files were saved in $BK"
}

install_packages() {
  [ -f "$HERE/pkglist.txt" ] || { say "No pkglist.txt in this repo."; return; }
  command -v pacman >/dev/null || { say "This is not an Arch system (no pacman)."; return; }
  repo=(); aur=()
  while read -r p; do [ -n "$p" ] || continue; if pacman -Si "$p" >/dev/null 2>&1; then repo+=("$p"); else aur+=("$p"); fi; done < "$HERE/pkglist.txt"
  ask "Install ${#repo[@]} packages from the repositories and ${#aur[@]} from the AUR? (already installed ones are skipped, you will be asked for your password)" || return
  if [ "$DRY" = 1 ]; then echo "would run: sudo pacman -S --needed ${repo[*]}"; echo "would run: yay -S --needed ${aur[*]}"; return; fi
  [ "${#repo[@]}" -gt 0 ] && sudo pacman -S --needed "${repo[@]}"
  if [ "${#aur[@]}" -gt 0 ]; then
    h=""; command -v yay >/dev/null && h=yay; [ -z "$h" ] && command -v paru >/dev/null && h=paru
    if [ -n "$h" ]; then $h -S --needed "${aur[@]}"; else echo "No AUR helper (yay or paru). AUR packages to install by hand: ${aur[*]}"; fi
  fi
}

after() {
  echo
  echo "API keys were left out of the repo: add them again in the shell settings (AI chat, Fish Audio...)."
  echo "Then restart Quickshell (caelestia shell -d) and run: hyprctl reload"
}

if [ "$ALL" = 1 ]; then pick_items | install_items; after; exit 0; fi

while true; do
  if [ "$UI" = plain ]; then
    echo; echo "== Dotfiles =="; echo " 1) Install configs (choose which)"; echo " 2) Install packages (pkglist.txt)"; echo " 3) Dry run: show what would be installed"; echo " 4) Quit"
    read -r -p "> " c </dev/tty || exit 0
  else
    c=$($UI --title "Dotfiles" --menu "What do you want to do?" 16 70 4 1 "Install configs (choose which)" 2 "Install packages (pkglist.txt)" 3 "Dry run: show what would change" 4 "Quit" 3>&1 1>&2 2>&3) || exit 0
  fi
  case "$c" in
    1) DRY=0; out=$(pick_items | install_items); if [ "$UI" = plain ]; then echo "$out"; else say "$out"; fi; after;;
    2) install_packages;;
    3) DRY=1; out=$(pick_items | install_items); if [ "$UI" = plain ]; then echo "$out"; else say "$(echo "$out" | tail -25)"; fi; DRY=0;;
    4|"") exit 0;;
  esac
done
