-- written by the Keybinds tab (Nexus > Keybinds). Edit them there, this file is rewritten on every save.
local function bind(keys, make, opts)
    local ok, err = pcall(function() hl.bind(keys, make(), opts) end)
    if not ok then print('caelestia-keybinds: ' .. keys .. ': ' .. tostring(err)) end
end

-- Voice typing on/off
bind("SUPER + SHIFT + V", function() return hl.dsp.exec_cmd("qs -c caelestia ipc call voicetype toggle") end, { description = "Voice typing on/off" })
