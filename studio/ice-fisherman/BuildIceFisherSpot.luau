-- Run once in Studio (Edit, command bar / MCP), 2026-12-18: seats the Ice Fisherman (Workspace.FisherMan)
-- on the stool of the ice-fishing spot the map already has in the frozen lake in front of him
-- (Map...Ice.FrozenLake.FishingSpot: Hole, Stool, Bucket), facing the hole. The map's static Rod and
-- Line are hidden (his animated rod is client-side, IceFishermanClient). Creates the remotes.
-- Original pivot kept in the attribute OriginalPivot; hidden parts carry HiddenBy = "IceFisherman".
local RS = game:GetService("ReplicatedStorage")
local m = workspace.FisherMan
local hrp = m.HumanoidRootPart
local spot = workspace.Map.Collision.NewMap_V6.Ice.FrozenLake.FishingSpot
local stool, hole, bucket = spot.Stool, spot.Hole, spot.Bucket
if m:GetAttribute("OriginalPivot") == nil then
	m:SetAttribute("OriginalPivot", m:GetPivot())
end
local seatTop = stool.Position + Vector3.new(0, stool.Size.Y / 2, 0)
local face = Vector3.new(hole.Position.X, seatTop.Y, hole.Position.Z)
local look = (face - seatTop).Unit
local pos = seatTop + Vector3.new(0, 1, 0) + look * 0.15 -- torso on the stool, legs forward
local rootCF = CFrame.lookAt(pos, pos + look)
m:PivotTo(m:GetPivot() * hrp.CFrame:Inverse() * rootCF)
hrp.Anchored = true
for _, d in m:GetDescendants() do
	if d:IsA("BasePart") then
		d.CanCollide = false
	end
end
m.Humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- no NPC name
m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- client needs the joints
m:SetAttribute("IceHoleTop", hole.Position + Vector3.new(0, hole.Size.Y / 2 + 0.02, 0))
m:SetAttribute("IceBucketTop", bucket.CFrame * CFrame.new(0, bucket.Size.Y / 2, 0))

for _, name in { "Rod", "Line" } do -- replaced by his own animated rod and line
	local p = spot:FindFirstChild(name)
	if p then
		p.Transparency = 1
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p:SetAttribute("HiddenBy", "IceFisherman")
	end
end

local function folder(parent: Instance, name: string): Instance
	local f = parent:FindFirstChild(name) or Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end
local r = folder(folder(RS, "IceFisherman"), "Remotes")
for name, cls in { Dialog = "RemoteEvent", Action = "RemoteEvent" } do
	if not r:FindFirstChild(name) then
		local x = Instance.new(cls)
		x.Name = name
		x.Parent = r
	end
end
