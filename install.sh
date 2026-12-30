#!/usr/bin/env bash
# Dotfiles installer with a small menu (whiptail or dialog when installed, plain text otherwise).
# Run it from the repo:  bash install.sh
# Options: --all (install everything, no menu)  --dry-run (only show what would change)  --ask (ask before steps)  --stop (stop on errors)  --no-backup
# By default it says yes to every question, carries on after any error (and lists them at the end) and backs up whatever it replaces.
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
SRC="$HERE/home"
DRY=0; ALL=0; YES=1; IGN=1; BKON=1; FAILS=()
for a in "$@"; do case "$a" in --dry-run) DRY=1;; --all) ALL=1;; --ask) YES=0;; --stop) IGN=0;; --no-backup) BKON=0;; esac; done
[ -d "$SRC" ] || { echo "No home/ folder next to install.sh"; exit 1; }
BK="$HOME/dotfiles-backup-$(date +%Y%m%d_%H%M%S)"
UI=plain
command -v whiptail >/dev/null && UI=whiptail
[ "$UI" = plain ] && command -v dialog >/dev/null && UI=dialog
[ -t 0 ] || UI=plain

say() { if [ "$UI" = plain ]; then echo "$*"; else $UI --title "Dotfiles" --msgbox "$*" 18 72; fi; }
ask() { [ "$YES" = 1 ] && return 0; if [ "$UI" = plain ]; then read -r -p "$1 [y/N] " r; [[ "$r" =~ ^[Yy] ]]; else $UI --title "Dotfiles" --yesno "$1" 12 72; fi; }

fail() { FAILS+=("$*"); [ "$IGN" = 1 ] || { echo "Stopped: $*"; exit 1; }; }
report_fails() { [ "${#FAILS[@]}" -eq 0 ] && return; echo; echo "${#FAILS[@]} step(s) failed and were skipped:"; printf '  - %s\n' "${FAILS[@]}"; FAILS=(); }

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
    while read -r f; do
      rel="${f#"$SRC"/}"
      if [ "$BKON" = 1 ] && [ -e "$HOME/$rel" ]; then mkdir -p "$BK/$(dirname "$rel")" 2>/dev/null && cp -a "$HOME/$rel" "$BK/$rel" 2>/dev/null || fail "backup of ~/$rel"; fi
      mkdir -p "$HOME/$(dirname "$rel")" 2>/dev/null && cp -a "$f" "$HOME/$rel" 2>/dev/null || fail "~/$rel"
    done < <(find "$SRC/$it" -type f 2>/dev/null)
    echo "installed ~/$it"; n=$((n+1))
  done
  echo "$n item(s) $([ "$DRY" = 1 ] && echo 'checked (dry run, nothing changed)' || echo 'installed')."
  [ "$DRY" = 1 ] || [ ! -d "$BK" ] || echo "Replaced files were saved in $BK"
  report_fails
}

backup_now() { # copy the current version of every file in the repo to a backup folder, changing nothing else
  local n=0 B="$HOME/dotfiles-backup-$(date +%Y%m%d_%H%M%S)-manual"
  while read -r f; do
    rel="${f#"$SRC"/}"
    [ -e "$HOME/$rel" ] || continue
    if [ "$DRY" = 1 ]; then n=$((n+1)); continue; fi
    mkdir -p "$B/$(dirname "$rel")" 2>/dev/null && cp -a "$HOME/$rel" "$B/$rel" 2>/dev/null && n=$((n+1)) || fail "backup of ~/$rel"
  done < <(find "$SRC" -type f)
  echo "$n file(s) $([ "$DRY" = 1 ] && echo 'would be backed up' || echo "backed up to $B")."
  report_fails
}

install_packages() {
  [ -f "$HERE/pkglist.txt" ] || { say "No pkglist.txt in this repo."; return; }
  command -v pacman >/dev/null || { say "This is not an Arch system (no pacman)."; return; }
  repo=(); aur=()
  while read -r p; do [ -n "$p" ] || continue; if pacman -Si "$p" >/dev/null 2>&1; then repo+=("$p"); else aur+=("$p"); fi; done < "$HERE/pkglist.txt"
  ask "Install ${#repo[@]} packages from the repositories and ${#aur[@]} from the AUR? (already installed ones are skipped, you will be asked for your password)" || return
  if [ "$DRY" = 1 ]; then echo "would run: sudo pacman -S --needed ${repo[*]}"; echo "would run: yay -S --needed ${aur[*]}"; return; fi
  local nc=""; [ "$YES" = 1 ] && nc="--noconfirm"
  if [ "${#repo[@]}" -gt 0 ]; then
    sudo pacman -S --needed $nc "${repo[@]}" || { fail "pacman (retrying one by one)"; for p in "${repo[@]}"; do sudo pacman -S --needed $nc "$p" >/dev/null 2>&1 || fail "package $p"; done; }
  fi
  if [ "${#aur[@]}" -gt 0 ]; then
    h=""; command -v yay >/dev/null && h=yay; [ -z "$h" ] && command -v paru >/dev/null && h=paru
    if [ -n "$h" ]; then
      $h -S --needed $nc "${aur[@]}" || { fail "AUR (retrying one by one)"; for p in "${aur[@]}"; do $h -S --needed $nc "$p" >/dev/null 2>&1 || fail "AUR package $p"; done; }
    else echo "No AUR helper (yay or paru). AUR packages to install by hand: ${aur[*]}"; fi
  fi
  report_fails
}

after() {
  echo
  echo "Then restart Quickshell (caelestia shell -d) and run: hyprctl reload"
}

if [ "$ALL" = 1 ]; then pick_items | install_items; after; exit 0; fi

settings() {
  if [ "$UI" = plain ]; then
    read -r -p "Yes to every question? (1 = yes, 0 = ask) [$YES]: " v </dev/tty; [ -n "$v" ] && YES=$v
    read -r -p "Carry on after errors? (1 = yes, 0 = stop) [$IGN]: " v </dev/tty; [ -n "$v" ] && IGN=$v
    read -r -p "Back up files that get replaced? (1 = yes, 0 = no) [$BKON]: " v </dev/tty; [ -n "$v" ] && BKON=$v
  else
    sel=$($UI --title "Settings" --checklist "Space toggles" 14 72 3 yes "Say yes to every question" $([ "$YES" = 1 ] && echo ON || echo OFF) ign "Ignore every error and carry on" $([ "$IGN" = 1 ] && echo ON || echo OFF) bk "Back up files that get replaced" $([ "$BKON" = 1 ] && echo ON || echo OFF) 3>&1 1>&2 2>&3) || return
    YES=0; IGN=0; BKON=0
    case "$sel" in *yes*) YES=1;; esac; case "$sel" in *ign*) IGN=1;; esac; case "$sel" in *bk*) BKON=1;; esac
  fi
}

while true; do
  if [ "$UI" = plain ]; then
    echo; echo "== Dotfiles =="; echo " 1) Install configs (choose which)"; echo " 2) Install packages (pkglist.txt)"; echo " 3) Dry run: show what would be installed"; echo " 4) Back up my current files now"; echo " 5) Settings (yes to all: $YES, ignore errors: $IGN, back up replaced files: $BKON)"; echo " 6) Quit"
    read -r -p "> " c </dev/tty || exit 0
  else
    c=$($UI --title "Dotfiles" --menu "What do you want to do?" 18 70 6 1 "Install configs (choose which)" 2 "Install packages (pkglist.txt)" 3 "Dry run: show what would change" 4 "Back up my current files now" 5 "Settings (yes to all, ignore errors, backups)" 6 "Quit" 3>&1 1>&2 2>&3) || exit 0
  fi
  case "$c" in
    1) DRY=0; out=$(pick_items | install_items); if [ "$UI" = plain ]; then echo "$out"; else say "$out"; fi; after;;
    2) install_packages;;
    3) DRY=1; out=$(pick_items | install_items); if [ "$UI" = plain ]; then echo "$out"; else say "$(echo "$out" | tail -25)"; fi; DRY=0;;
    4) out=$(backup_now); if [ "$UI" = plain ]; then echo "$out"; else say "$out"; fi;;
    5) settings;;
    6|"") exit 0;;
  esac
done
