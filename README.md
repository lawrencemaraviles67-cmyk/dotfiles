# dotfiles
Arch + Hyprland (Hyprland 0.57.2 built from branch v0.57.2 at commit 11cbc6c5) with the Caelestia shell (Quickshell).

- `home/` mirrors your home folder
- `pkglist.txt`: explicitly installed packages (`sudo pacman -S --needed - < pkglist.txt`)
- `install.sh`: menu to pick which configs to install and to install the packages (`bash install.sh`; `--all` for everything, `--dry-run` to only look). It says yes to everything, carries on after errors and backs up replaced files by default (see Settings in the menu)
