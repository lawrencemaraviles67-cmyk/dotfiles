-- Workspaces 1-9 on the first monitor
for i = 1, 9 do
    hl.workspace_rule({ workspace = tostring(i), monitor = 0 })
end

-- Workspaces 10-18 on the external monitor
for i = 10, 18 do
    hl.workspace_rule({ workspace = tostring(i), monitor = "HDMI-A-1" })
end
