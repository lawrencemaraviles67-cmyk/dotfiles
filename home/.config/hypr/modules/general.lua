hl.config({
    general = {
        layout = "dwindle",
        gaps_in = 6,
        gaps_out = 15,
        border_size = 0,
    },
    decoration = {
        rounding = 30,
        active_opacity = 0.85,
        inactive_opacity = 0.75,
        blur = {
            enabled = true,
            size = 1,
            passes = 3,
            new_optimizations = true,
            xray = false,
        },
        shadow = {
            enabled = true,
            range = 20,
            render_power = 4,
            color = "rgba(000000aa)",
            color_inactive = "rgba(00000066)",
        },
        motion_blur = {
            enabled = true,
            samples = 64,
        },
    },
    dwindle = {
        preserve_split = false,
    },
    xwayland = {
        enabled = true,
    },
})

hl.config({
    decoration = {
        wobble = {
            enabled = true,
            stiffness = 270,
            damping = 6,
            mesh = 32,
        },
    },
})

hl.config({
  misc = {
    animate_mouse_windowdragging = true,
  },
})
-- (: Use this when hyprglass is incompatible or breaks : ) --
if not hl.plugin.hyprglass then
  hl.config({
    decoration = {
      blur = {
        enabled = true,
        size = 6,
        passes = 3,
        variant = "frost",
        vibrancy = 0.25,
        brightness = 0.85,
        acrylic = {
          refraction = 48.0,   -- Maximum edge lens displacement
          bulb = 140.0,        -- Wide curved glass border
          clarity = 0.88,      -- Keeps refracted background sharp
          aberration = 0.0,    -- Removes RGB/Fresnel-like color fringing
          tint = 0x00000000,   -- Removes edge tint sheen
        },
      },
    },
  })
end

hl.config({
    misc = {
        animate_mouse_windowdragging = true, -- Animates window position during mouse drags
        animate_manual_resizes = true,
    }
})


