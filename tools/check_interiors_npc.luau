local I = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Interiors")
if not I then return "workspace.Map.Interiors NOT FOUND" end

local res = {}
for _, child in I:GetChildren() do
    local npc = child:FindFirstChild("QuestNpc")
    if npc then
        local p = npc:GetPivot().Position
        local head = npc:FindFirstChild("Head")
        local desc = #npc:GetDescendants()
        table.insert(res, string.format("%s -> QuestNpc at (%.1f, %.1f, %.1f), %d descendants", child.Name, p.X, p.Y, p.Z, desc))
    else
        table.insert(res, string.format("%s -> no QuestNpc", child.Name))
    end
end
return table.concat(res, "\n")
