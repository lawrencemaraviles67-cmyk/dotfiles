-- Every plugin is guarded, so a missing one does not break the config

-- hyprwinwrap -------------------------------------------------------------
if hl.plugin.hyprwinwrap then
    for _, class in ipairs({ "GLava", "no" }) do
        hl.plugin.hyprwinwrap.window({
            class = class, pos_x = 0, pos_y = 0, size_x = 100, size_y = 100,
        })
    end
end

-- hyprglass ---------------------------------------------------------------
if hl.plugin.hyprglass then
    local hg = hl.plugin.hyprglass

    hg.config({
        default_preset = "glass",
        default_theme  = "dark",
        layers         = { enabled = true },
    })

    -- Presets
    hg.preset("glass", {
        glass_opacity = 1,
        blur_strength = 0.2,
        fresnel_strength = 0,
        blur_iterations = 0,
        refraction_strength = 3,
        edge_thickness = 0.02,
        chromatic_aberration = 0.08,
        refraction_flow = 1,
        specular_strength = 0.2,
        specular_angle = 0,
       -- bevel_strength = 0.3,
       -- bevel_size = 0.2
      -- frost_blur = 99,
     --  frost = 9
        
      
       
    })

    hg.preset("zero_opacity", {
        glass_opacity = 1,
        blur_strength = 0.5,
        fresnel_strength = 0,
        blur_iterations = 5,
        refraction_strength = 7,
        edge_thickness = 0.023,
        chromatic_aberration = 0.03,
    })

    hg.preset("dark_drawer", {
        glass_opacity = 0.95,
        blur_strength = 0.5,
        blur_iterations = 5,
        refraction_strength = 7,
        edge_thickness = 0.023,
        chromatic_aberration = 0.03,
        lens_distortion = 1,
        fresnel_strength = 0,
        brightness = 0.45,
        adaptive_dim = 1.4,
       -- tint_color = 0x05080ab8,
        dark = {
            brightness = 0.45,
            adaptive_dim = 1.4,
            tint_color = 0x05080ab8,
        },
    })

    local kitty = {
        brightness = 0.85,
        glass_opacity = 1,
        blur_strength = 0.5,
        fresnel_strength = 0.15,
        blur_iterations = 5,
        refraction_strength = 7,
        edge_thickness = 0.005,
        chromatic_aberration = 0.03,
        lens_distortion = 1,
        tint_color = 0x12161455,
      --  tint_color = 0x02142aa9
    }
    hg.preset("match_kitty", kitty)

    local okitty = {}
    for k, v in pairs(kitty) do okitty[k] = v end
    okitty.edge_thickness = 0.090
    hg.preset("omatch_kitty", okitty)

    -- Layers
    hg.layer("nwg-dock-hyprland", { preset = "glass" })
    hg.layer("wofi",     { preset = "glass", mask_threshold = 0.05, live_resample = false })
    hg.layer("nwg-dock", { preset = "glass", mask_threshold = 0.05, live_resample = false })

    for _, ns in ipairs({
        "quickshell",
        "noctalia-bar-default",
        "noctalia-dock",
        "noctalia-desktop-widget-sysmon-0000000000000008",
        "noctalia-desktop-widget-volume-0000000000000007",
        "noctalia-desktop-widget-sticker-0000000000000005",
        "noctalia-desktop-widget-media_player-0000000000000006",
        "noctalia-desktop-widget-calendar-000000000000000a",
        "noctalia-desktop-widget-tranzem/media-lyrics:desktop-0000000000000015",
        "noctalia-attached-panel",
--        "caelestia-launcher2",
        "caelestia-widget-cal",
     --   "caelestia-widget-clock",
        "caelestia-widget-sys",
        "caelestia-widget-media",
        "caelestia-widget-vol",
        
    }) do
        hg.layer(ns, {})
    end

    hg.layer("caelestia-drawers",        {
    preset = "match_kitty"
    })
    hg.layer("quickshell:overview-blur", { preset = "omatch_kitty" })

    for _, ns in ipairs({ "cava-visualizer", "caelestia-background", "mpvpaper" }) do
        hg.layer(ns, { exclude = true })
    end
end

-- hyprliquid --------------------------------------------------------------
if hl.plugin.hyprliquid then
    hl.config({
        plugin = {
            hyprliquid = { glass_thickness = 500.0, glass_ior = 1.035, z_radius = -1 },
        },
    })

    hl.window_rule({
        name = "aero-windows",
        match = { class = ".*" },
        ["hyprliquid:effect"] = "liquid_glass",
    })

    hl.window_rule({
        name = "visualizer-none",
        match = { class = "^(GLava|glava|cava-bg)$" },
        ["hyprliquid:effect"] = "none",
    })
end

-- hypr3d (its binds live here because they need the plugin) ---------------
if hl.plugin.hypr3d then
    local hypr3d = hl.plugin.hypr3d

    hl.bind("SUPER + K", hl.dsp.window.close())
    hl.bind("SUPER + F12", hypr3d.toggle)
    hl.bind("SUPER + F8", function()
        if hypr3d.active() then
            -- only while the 3D view is open
        end
    end)

    hypr3d.on_state(function(open)
        -- open = true when 3D mode is enabled
    end)

    hypr3d.config({
        world   = { panorama = "~/blisso.jpg", grid = false },
        windows = { window_scale = 0.25, spawn_distance = 2 },
        input   = { typing_cursor = true, typing_button = "side" },
        player  = {
            mesh = {
                path = "~/",
                transform = { rotation = {0, 90, 0}, scale = {1.5, 1.5, 1.5} },
                emissive_scale = 1.0,
                flat = true,
                center = "origin",
            },
            animations = {
                idle = { source = "Idle" },
                walk = { source = "Walking" },
                run  = { source = 2 },
                jump = { source = 3, duration_scale = 2.4 },
            },
            collision = true,
            move_speed = 1.5,
            spawn = {0, 67, 0},
            flying = false,
            walk_bob = true,
        },
        scene = {
            mymap = {
                mesh = {
                    path = "~/aeromos.glb",
                    transform = { position = {1, 0, 0} },
                    flat = true,
                    emissive_scale = 15.0,
                    center_offset = {0, 34, 0},
                },
                collision = true,
                static = true,
            },
            anyname = {
                mesh = {
                    path = "~/bro.glba",
                    transform = { position = { y = 3 }, scale = {2, 2, 2} },
                    emissive_scale = 1.0,
                    flat = true,
                    center = "origin",
                    center_offset = {0, 20, 0},
                },
                collision = true,
                static = false,
                physics = false,
            },
        },
    })
end


--hl.plugin.load("/usr/lib/libhyprliquid.so")
