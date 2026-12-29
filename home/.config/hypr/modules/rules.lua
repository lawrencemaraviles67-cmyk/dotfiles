-- Window rules
hl.window_rule({
    match  = { class = "^(org.gnome.Calculator)$" },
    float  = true,
    center = true,
    size   = "350 450",
})

hl.window_rule({
    match    = { class = "^(Celestia)$" },
    no_focus = true,
})

hl.window_rule({
    match  = { class = "rofi" },
    float  = true,
    center = true,
})

hl.window_rule({
    name    = "solid-cava-bars",
    match   = { class = "^(cava-term)$" },
    opacity = "0.3 override 0.3 override",
})

-- Layer rules
hl.layer_rule({ match = { namespace = "caelestia-launcher" }, blur = true, 

-- ignore_alpha = 0.5 
})
hl.layer_rule({ match = { namespace = "nwg-drawer" }, blur = true,
--  ignore_alpha = 0.5
 })
hl.layer_rule({ match = { namespace = "rofi" }, animation = "popin 80%" })

hl.layer_rule({ match = { namespace = "caelestia-launcher2" }, blur = true, ignore_alpha = 0.2 })
hl.layer_rule({ match = { namespace = "caelestia-dock" }, blur = true, ignore_alpha = 0.2 })
