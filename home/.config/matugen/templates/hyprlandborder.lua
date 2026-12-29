hl.config({
  general = {
    border_size = 2,
    col = {
      active_border = {
        colors = { '{{colors.on_primary_container.dark.hex}}', '{{colors.surface_bright.dark.hex}}' },
        angle = 90
      },
      inactive_border = '{{colors.surface_bright.dark.hex}}', 
    },
  },
})

hl.curve("linear", { type = "bezier", points = { {0, 0}, {1, 1} } })

-- 2. Correct Syntax for Animations: Pass a single flat table
hl.animation({ leaf = "borderangle", enabled = true, speed = 20, bezier = "linear", style = "loop" })
