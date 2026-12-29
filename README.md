# dotfiles
Arch + Hyprland (Hyprland 0.57.2 built from branch v0.57.2 at commit 11cbc6c5) with the Caelestia shell (Quickshell).

- `home/` mirrors your home folder
- `pkglist.txt`: explicitly installed packages (`sudo pacman -S --needed - < pkglist.txt`)
- `install.sh`: menu to pick which configs to install and to install the packages (`bash install.sh`; `--all` for everything, `--dry-run` to only look). Replaced files are backed up first
- API keys are blanked: add them again in the shell settings
