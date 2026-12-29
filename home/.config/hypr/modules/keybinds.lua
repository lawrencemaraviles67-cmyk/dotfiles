local vars = require("modules.variables")
local mod  = vars.mainMod
local function wsgo(n) return hl.dsp.exec_cmd("python3 $HOME/.config/quickshell/caelestia/modules/wsstep.py " .. n) end  -- desktop-extras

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
    hl.bind(mod .. " + " .. i,         wsgo(i))  -- desktop-extras-was:hl.dsp.focus({ workspace = i })
    hl.bind(mod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end
hl.bind(mod .. " + 0", wsgo(10))  -- desktop-extras-was:hl.dsp.focus({ workspace = 10 })
for i = 1, 8 do
    hl.bind(mod .. " + ALT + " .. i, wsgo(10 + i))  -- desktop-extras-was:hl.dsp.focus({ workspace = 10 + i })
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
run("SUPER + SHIFT + CONTROL + SPACE", "caelestia shell launcher2 wallpaper")
run(mod .. " + SHIFT + B", "~/.config/wofi/theme-picker.sh")
run("ALT + Z", "caelestia shell shadowplay toggle")
-- Scripts
run(mod .. " + CTRL + T", "~/.config/hypr/rotate.sh")
run(mod .. " + ALT + C", "pkill -f click15.sh || ~/.config/hypr/click15.sh")
--run("ALT + F", vars.home .. "/macro.sh")
--run("SHIFT + F", vars.home .. "/bombmacro.sh")
run("CTRL + N", "~/key.sh")

-- Recalibrate Caelestia audio visualizer (unsticks frozen PipeWire sink)
hl.bind("SUPER + SHIFT + A", hl.dsp.exec_cmd("sh -c 'pactl suspend-sink @DEFAULT_SINK@ 1 && sleep 0.1 && pactl suspend-sink @DEFAULT_SINK@ 0'"), {
    description = "Recalibrate audio visualizer",
})

-- Noctalia v5+
run("SUPER + ALT + SHIFT + L", "noctalia msg session lock")

-- Infinite Desktop v2 (conflict-free with Caelestia)
-- Infinite Desktop v2 (conflict-free with Caelestia)
run("SUPER + ALT + D", "python3 ~/scripts/floating_tile_toggle.py")

for _, dir in ipairs({ "left", "right", "up", "down" }) do
    run("SUPER + ALT + " .. dir, "python3 ~/scripts/navigate_windows.py " .. dir)
    run("CTRL + SUPER + ALT + " .. dir, "python3 ~/scripts/resize_window.py " .. dir)
    run("SUPER + SHIFT + ALT + " .. dir, "python3 ~/scripts/move_window_tiled.py " .. dir)
end

-- Keyboard mouse movement (10px tap, accelerates when held)
run("SUPER + CTRL + UP", "~/.config/hypr/scripts/cursor_move.sh up", { repeating = true })
run("SUPER + CTRL + DOWN", "~/.config/hypr/scripts/cursor_move.sh down", { repeating = true })
run("SUPER + CTRL + LEFT", "~/.config/hypr/scripts/cursor_move.sh left", { repeating = true })
run("SUPER + CTRL + RIGHT", "~/.config/hypr/scripts/cursor_move.sh right", { repeating = true })

-- Keyboard mouse clicks
run("SUPER + CTRL + RETURN", "ydotool click 0xC0")         -- Left click
run("SUPER + CTRL + SHIFT + RETURN", "ydotool click 0xC1") -- Right click

-- Keyboard scroll wheel (smooth repeat when held)
run("SUPER + CTRL + Page_Up", "ydotool mousemove -w -- 0 3", { repeating = true })
run("SUPER + CTRL + Page_Down", "ydotool mousemove -w -- 0 -3", { repeating = true })

-- Hold-to-drag (press down on key press, release when let go)
run("SUPER + CTRL + SPACE", "ydotool click 0x40")
run("SUPER + CTRL + SPACE", "ydotool click 0x80", { release = true })

-- Infinite Desktop window-only zoom via scroll wheel
-- Infinite Desktop dead-center group zoom via scroll wheel
hl.bind("SUPER + ALT + mouse_up", hl.dsp.exec_cmd("python3 $HOME/scripts/canvas_zoom.py out"))
hl.bind("SUPER + ALT + mouse_down", hl.dsp.exec_cmd("python3 $HOME/scripts/canvas_zoom.py in"))
