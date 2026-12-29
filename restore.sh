#!/usr/bin/env bash
# Puts the dotfiles back into your home folder. Whatever it would replace is first copied to ~/dotfiles-backup-<date>.
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
BK="$HOME/dotfiles-backup-$(date +%Y%m%d_%H%M%S)"
cd "$HERE/home" || exit 1
find . -type f | while read -r f; do
  f="${f#./}"
  if [ -e "$HOME/$f" ]; then mkdir -p "$BK/$(dirname "$f")"; cp -a "$HOME/$f" "$BK/$f"; fi
  mkdir -p "$HOME/$(dirname "$f")"; cp -a "$HERE/home/$f" "$HOME/$f"
done
echo "Done. Replaced files were saved in $BK"
echo "API keys were blanked in the repo: add them again in the settings (AI chat, Fish Audio...)."
echo "Then restart Quickshell and run: hyprctl reload"
