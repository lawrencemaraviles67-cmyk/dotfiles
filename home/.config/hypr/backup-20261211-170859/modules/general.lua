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
            size = 8,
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
            samples = 7,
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
