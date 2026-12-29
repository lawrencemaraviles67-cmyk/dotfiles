# Update this file: ~/.config/matugen/templates/tty-clock.sh

#!/bin/bash

# 1. Replace Terminal Color 1 with your Matugen Primary Container color
# 'strip' safely drops the '#' symbol so terminal escape strings don't break
echo -ne "\e]4;1;#{{colors.primary_container.default.hex | strip}}\a"

# 2. Re-map the terminal background to 'surface' for deep contrast 
echo -ne "\e]11;#{{colors.surface.default.hex | strip}}\a"

# 3. Launch tty-clock centered (-c) and blinking (-B) using Color 1 (-C 1)
tty-clock -c -B -C 1
