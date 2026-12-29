#!/usr/bin/env bash

state=""

update_widgets() {
    ws=$(hyprctl activeworkspace -j | jq -r '.id')
    tiled=$(hyprctl clients -j | jq "[.[] | select(.workspace.id == $ws and .mapped == true and .floating == false)] | length")

    if [ "$tiled" -eq 0 ]; then
        if [ "$state" != "shown" ]; then
            noctalia msg desktop-widgets-show
            state="shown"
        fi
    else
        if [ "$state" != "hidden" ]; then
            noctalia msg desktop-widgets-hide
            state="hidden"
        fi
    fi
}

update_widgets

socat -U - UNIX-CONNECT:"$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket2.sock" | while read -r line; do
    case "$line" in
        openwindow*|closewindow*|movewindow*|workspace*|focusedmon*|changefloatingmode*)
            update_widgets
            ;;
    esac
done
