#
# ~/.bashrc
#

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

alias ls='ls --color=auto'
alias grep='grep --color=auto'
PS1='[\u@\h \W]\$ '
fastfetch
fastfetch -l small
alias amongus="bash /home/kin/geometrydash.sh"
alias glass_cava="bash /home/kin/glasscava.sh"
alias ttyglass="kitty -o background_opacity=0 tty-clock -c"

sudo() {
    # 1. Block dangerous root deletion
    if [[ "$*" == *"rm "* && "$*" == *"/*"* ]]; then
        echo "❌ DANGEROUS LOL: Operation blocked for system safety!" && speak nice_try_harder_to_destroy
        return 1
    fi

    # 2. Block 'sudo su', 'sudo su -', 'sudo -i', or 'sudo -s'
   if [[ "$1" == "su" || "$*" == *"-i"* || "$*" == *"-s"* ]]; then
        echo "gng nice try how desperate are u lol"
        return 1
    fi
    
    # If it passes the checks, run the REAL sudo
    command sudo "$@"
}

export PATH="$HOME/.local/bin:$PATH"
cat ~/.local/state/caelestia/sequences.txt 2> /dev/null
alias spacetheme='caelestia shell wallpaper set ~/Pictures/Wallpapers/extracted_space.png && mpvpaper -o "--hwdec=auto-safe --vo=gpu --loop --no-audio" eDP-1 ~/Pictures/travel_space.mp4 && cd ~'
alias matrix="unimatrix -s 100"
alias matrixo="echo tangina" 
alias ricehelp="cat .config/help.txt"
alias sl='ls --color=auto'
alias rm='safe-rm'
alias whatisthedate='echo The date is $(date)'
alias install='yay -S'
alias installroblox='flatpak install org.vinegarhq.Sober'
