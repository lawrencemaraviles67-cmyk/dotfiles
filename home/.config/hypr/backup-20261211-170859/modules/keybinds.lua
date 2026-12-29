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

-- Workspaces
for i = 1, 9 do
    hl.bind(mod .. " + " .. i,         hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end
hl.bind(mod .. " + 0", hl.dsp.focus({ workspace = 10 }))
for i = 1, 8 do
    hl.bind(mod .. " + ALT + " .. i, hl.dsp.focus({ workspace = 10 + i }))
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
