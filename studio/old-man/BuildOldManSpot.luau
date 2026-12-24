-- Run once in Edit (execute_luau): Old Man leaning on the east wall of the Kingdom village House_1,
-- facing the street (+X), remotes, door lock attributes. Pose itself is client-side (OldManClient).
local m = workspace.OldMan
local root = m.HumanoidRootPart
if m:GetAttribute("OriginalPivot") == nil then
	m:SetAttribute("OriginalPivot", m:GetPivot()) -- was at (-227.4, 81, 3534)
end
root.Anchored = true
m.Humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- no nametag
m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
for _, p in m:GetDescendants() do
	if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
		p.CanCollide = false
	end
end
-- wall face x = -255 at z 3515-3517.8 (House_1.Wall_left), ground y = 70
local cf = CFrame.lookAt(Vector3.new(-254, 73, 3516), Vector3.new(-244, 73, 3516))
m:PivotTo(cf * (root.CFrame:Inverse() * m:GetPivot()))

local RS = game:GetService("ReplicatedStorage")
local f = RS:FindFirstChild("OldMan") or Instance.new("Folder")
f.Name = "OldMan"
f.Parent = RS
local rem = f:FindFirstChild("Remotes") or Instance.new("Folder")
rem.Name = "Remotes"
rem.Parent = f
for _, n in { "Dialog", "Action" } do
	if not rem:FindFirstChild(n) then
		local r = Instance.new("RemoteEvent")
		r.Name = n
		r.Parent = rem
	end
end

-- interior doors locked until the biome's story NPC was met (ServerScriptService.NpcMet)
local doors = workspace.Map.Interiors.Doors
local req = {
	IglooEntrance = { "IceFisher", "Ice Fisherman" },
	PyramidEntrance = { "Thirsty", "Thirsty Man" },
	CabinEntrance = { "Fisher", "Fisherman" },
	CastleEntrance = { "OldMan", "Old Man" },
}
for name, r in req do
	doors[name]:SetAttribute("RequiresNpc", r[1])
	doors[name]:SetAttribute("RequiresNpcName", r[2])
end
