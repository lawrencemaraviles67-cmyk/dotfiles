hl.config({
    input = {},
    cursor = {
        warp_on_change_workspace = false,
        enable_hyprcursor = true,
        no_warps = true,
        -- min_refresh_rate = 60, -- was set outside hl.config before, so it never applied
    },
})

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
hl.gesture({ fingers = 3, direction = "down",       action = "close" })
hl.gesture({ fingers = 3, direction = "up",         action = "fullscreen" })
