hl.config({
  general = {
    border_size = 2,
    col = {
      active_border = {
        colors = { '#ffd9dc', '#413737' },
        angle = 90
      },
      inactive_border = '#413737', 
    },
  },
})

hl.curve("linear", { type = "bezier", points = { {0, 0}, {1, 1} } })

-- 2. Correct Syntax for Animations: Pass a single flat table
hl.animation({ leaf = "borderangle", enabled = true, speed = 20, bezier = "linear", style = "loop" })
