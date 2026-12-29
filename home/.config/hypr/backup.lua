
-- Load the plugin at startup
hl.plugin.load("/usr/lib/libhyprliquid.so")

if hl.plugin.hyprliquid then
    -- Global refraction and glass depth tuning
    hl.config({
        plugin = {
            hyprliquid = {
                glass_thickness = 500.0,
                glass_ior = 1.035,
                z_radius = -1,
            }
        }
    })

    -- Apply Aero glass material to all windows
    hl.window_rule({
       name = "aero-windows",
        match = { class = ".*" },
        ["hyprliquid:effect"] = "aero",
    })
