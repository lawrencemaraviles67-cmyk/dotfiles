hl.curve("easeInOut",    { type = "bezier", points = { {0.42, 0}, {0.58, 1} } })
hl.curve("materialEase", { type = "bezier", points = { {0.4, 0},  {0.2, 1}  } })
hl.curve("easy",         { type = "spring", mass = 1, stiffness = 200, dampening = 20 })
hl.curve("ez",           { type = "spring", mass = 1, stiffness = 10,  dampening = 15 })

hl.animation({ leaf = "workspaces", enabled = true, speed = 8, bezier = "default", style = "slide" })
hl.animation({ leaf = "windows",    enabled = true, speed = 1, spring = "easy",    style = "popin" })
