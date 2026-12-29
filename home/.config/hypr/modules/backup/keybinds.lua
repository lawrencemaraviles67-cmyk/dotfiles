local vars = require("modules.variables")
local mod  = vars.mainMod

local function run(keys, cmd, opts)
    hl.bind(keys, hl.dsp.exec_cmd(cmd), opts)
end

-- Apps
run(mod .. " + Q", vars.terminal)
run(mod .. " + E", vars.fileManager)
run(mod .. " + space", vars.launcher)
run(mod .. " + Y", "alacritty")
run(mod .. " + R", "foot")
run(mod .. " + O", "gnome-calculator")
run(mod .. " + SHIFT + Q", "kitty fish")
run(mod .. " + ALT + Q", "kitty -o background_opacity=0")
run(mod .. " + SHIFT + w", "VBoxManage startvm \"windows 10\"")

-- Windows and session
hl.bind(mod .. " + C", hl.dsp.window.close())
hl.bind(mod .. " + SHIFT + K", hl.dsp.window.close(), { description = "Close active window" })
hl.bind(mod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind("F11", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))
hl.bind(mod .. " + M", hl.dsp.exit())

for key, dir in pairs({ left = "l", right = "r", up = "u", down = "d" }) do
    hl.bind(mod .. " + " .. key, hl.dsp.window.move({ direction = dir }))
end

-- Workspaces (1-10 on eDP-1 laptop, 11-20 on HDMI-A-1 ViewPlus)
for ws = 1, 10 do
    hl.workspace_rule({ workspace = tostring(ws),      monitor = "eDP-1",    default = (ws == 1) })
    hl.workspace_rule({ workspace = tostring(ws + 10), monitor = "HDMI-A-1", default = (ws == 1) })
end

for i = 1, 10 do
    local key = (i == 10) and "0" or tostring(i)

    -- Super + 1-0 switches 1-10 on whichever monitor is currently active
    hl.bind(mod .. " + " .. key, function()
        local active_mon = hl.get_active_monitor().name
        local offset = (active_mon == "HDMI-A-1") and 10 or 0
        hl.dispatch(hl.dsp.focus({ workspace = i + offset }))
    end)

    -- Super + Shift + 1-0 moves window to 1-10 on the currently active monitor
    hl.bind(mod .. " + SHIFT + " .. key, function()
        local active_mon = hl.get_active_monitor().name
        local offset = (active_mon == "HDMI-A-1") and 10 or 0
        hl.dispatch(hl.dsp.window.move({ workspace = i + offset }))
    end)
end

hl.bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mod .. " + mouse:272",  hl.dsp.window.drag())
hl.bind(mod .. " + mouse:273",  hl.dsp.window.resize())

-- Screenshots and recording
run("Print", "hyprshot -m output")
run(mod .. " + F11", "hyprshot -m output")
run(mod .. " + SHIFT + F11", "hyprshot -m region")
run(mod .. " + S", "hyprshot -m region")
run(mod .. " + SHIFT + S", "hyprshot -z -m region")
run(mod .. " + CTRL + F12", "hyprshot -z -m output")
run(mod .. " + T", "hyprshot -m output -m active")
run(mod .. " + print", "caelestia record")

-- Shell, panels, pickers
run("SUPER + SUPER_L", "caelestia shell drawers toggle launcher", { release = true })
run(mod .. " + L", "caelestia shell lock lock")
run("ALT + SUPER + L", "hyprlock")
run("SUPER + TAB", "qs ipc -c overview call overview toggle")
run("SUPER + PERIOD", "noctalia msg panel-toggle liamwh/emoji-picker:compact")
run("CTRL + U", "noctalia msg dock-toggle")
run("SUPER + SHIFT + SPACE", "~/.config/wofi/wallpaper.sh")
run("SUPER + SHIFT + CONTROL + SPACE", "~/.config/wofi/video-picker.sh")
run(mod .. " + SHIFT + B", "~/.config/wofi/theme-picker.sh")

-- Scripts
run(mod .. " + CTRL + T", "~/.config/hypr/rotate.sh")
run(mod .. " + ALT + C", "pkill -f click15.sh || ~/.config/hypr/click15.sh")
run("ALT + F", vars.home .. "/macro.sh")
run("SHIFT + F", vars.home .. "/bombmacro.sh")
run("CTRL + N", "~/key.sh")

-- Recalibrate Caelestia audio visualizer (unsticks frozen PipeWire sink)
hl.bind("SUPER + SHIFT + A", hl.dsp.exec_cmd("sh -c 'pactl suspend-sink @DEFAULT_SINK@ 1 && sleep 0.1 && pactl suspend-sink @DEFAULT_SINK@ 0'"), {
    description = "Recalibrate audio visualizer",
})
