local currentText = ""
local currentSize = 36

function update()
    noctalia.setUpdateInterval(1000)

    local size = noctalia.getConfig("fontSize") or 36

    noctalia.runAsync("playerctl metadata --format '{{title}}  /  {{artist}}  /  {{album}}' 2>/dev/null | tr '[:lower:]' '[:upper:]'", function(result)
        local out = (result.stdout or ""):gsub("%s+$", "")
        if out ~= currentText or size ~= currentSize then
            currentText = out
            currentSize = size
            desktopWidget.render(ui.label({
                text = currentText,
                fontFamily = "Anurati",
                fontSize = currentSize,
                letterSpacing = 3,
                color = "primary",
                width = 1400,
                height = currentSize * 3
            }))
        end
    end)
end
