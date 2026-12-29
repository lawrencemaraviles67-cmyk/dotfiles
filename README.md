# dotfiles
Arch + Hyprland (Hyprland 0.57.2 built from branch v0.57.2 at commit 11cbc6c5) with the Caelestia shell (Quickshell).

- `home/` mirrors your home folder
- `pkglist.txt`: explicitly installed packages (`sudo pacman -S --needed - < pkglist.txt`)
- `restore.sh`: copies `home/` back, keeping a backup of what it replaces
- API keys are blanked: add them again in the shell settings
