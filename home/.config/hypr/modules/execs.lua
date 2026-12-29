hl.on("hyprland.start", function()
    local cmds = {
        "dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP",
        "hyprpm reload -n",
        "caelestia shell -d",
        "~/startup.sh",
        "~/emergency_shutdown.sh",
--        "kitty  ~/welcome.sh",
        "~/.config/hypr/scripts/wp-load.sh",
--        "~/.config/hypr/scripts/notify.sh",
        "qs -c overview",
        "cava-bg",
        "ydotoold",
        -- "awww-daemon", -- desktop-extras
      --  "noctalia",
--        "gsr-ui"
    }
    for _, cmd in ipairs(cmds) do
        hl.exec_cmd(cmd)
    end

    -- Force Papirus-Dark icons
    for _, v in ipairs({ "3.0", "4.0" }) do
        local dir  = "~/.config/gtk-" .. v
        local file = dir .. "/settings.ini"
        hl.exec_cmd("mkdir -p " .. dir ..
            " && sed -i 's/^gtk-icon-theme-name=.*/gtk-icon-theme-name=Papirus-Dark/g' " .. file ..
            " || echo 'gtk-icon-theme-name=Papirus-Dark' >> " .. file)
    end
    hl.exec_cmd("gsettings set org.gnome.desktop.interface icon-theme 'Papirus-Dark'")
end)
