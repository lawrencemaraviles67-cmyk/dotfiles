hl.curve("easeInOut", { type = "bezier", points = { { 0.42, 0 }, { 0.58, 1 } } })
hl.curve("materialEase", { type = "bezier", points = { { 0.4, 0 }, { 0.2, 1 } } })
hl.curve("easy", { type = "spring", mass = 1, stiffness = 200, dampening = 20 })
hl.curve("ez", { type = "spring", mass = 1, stiffness = 130, dampening = 20})

--hl.animation({ leaf = "workspaces", enabled = true, speed = 8, bezier = "default", style = "slide" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 8, spring = "ez", style = "slide" })
hl.animation({ leaf = "windows", enabled = true, speed = 1, spring = "easy", style = "popin" })

hl.config({
	binds = {
		drag_threshold = 20, -- Pixels the cursor must move before dragging begins
	},
})
