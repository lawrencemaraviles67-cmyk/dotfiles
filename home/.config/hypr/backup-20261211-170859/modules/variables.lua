-- Shared values: local vars = require("modules.variables")
return {
    mainMod     = "SUPER",
    terminal    = "kitty",
    fileManager = "thunar || dolphin || nautilus",
    launcher    = "rofi -show drun",
    home        = os.getenv("HOME"),
}
