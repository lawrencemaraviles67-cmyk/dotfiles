#!/bin/bash
cat << 'EOF' > ~/.config/hypr/modules/borders3.lua
hl.config({
  general = {
    border_size = 2,
    col = {
      active_border = {
        colors = { '{{colors.on_primary_container.dark.hex}}', '{{colors.surface_bright.dark.hex}}' },
        angle = 0
      },
      inactive_border = "rgba(595959aa)",
    },
  },
})
EOF

cat << 'EOF' > ~/.config/hypr/modules/borders3.lua
hl.config({
  general = {
    border_size = 2,
    col = {
      active_border = {
        colors = { '{{colors.on_primary_container.dark.hex}}', '{{colors.surface_bright.dark.hex}}' },
        angle = 20
      },
      inactive_border = "rgba(595959aa)",
    },
  },
})
EOF

cat << 'EOF' > ~/.config/hypr/modules/borders3.lua
hl.config({
  general = {
    border_size = 2,
    col = {
      active_border = {
        colors = { '{{colors.on_primary_container.dark.hex}}', '{{colors.surface_bright.dark.hex}}' },
        angle = 20
      },
      inactive_border = "rgba(595959aa)",
    },
  },
})
EOF
