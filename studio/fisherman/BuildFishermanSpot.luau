-- Run once in Studio (Edit, command bar / MCP) to seat the forest fisherman (Workspace.Gui)
-- on the grassy right shore of the waterfall lake, facing the water, on a small log.
-- Original pivot is kept in the attribute OriginalPivot. (2026-12-13)
local g = workspace.Gui
local hrp = g.HumanoidRootPart
local ground = 20
local logTop = ground + 1.1
local pos = Vector3.new(1231, logTop + 1, 3610)
local look = Vector3.new(5, 0, 10).Unit
local rootCF = CFrame.lookAt(pos, pos + look)
if g:GetAttribute("OriginalPivot") == nil then
	g:SetAttribute("OriginalPivot", g:GetPivot())
end
g:PivotTo(g:GetPivot() * hrp.CFrame:Inverse() * rootCF)
hrp.Anchored = true
local hum = g:FindFirstChildOfClass("Humanoid")
if hum then hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end -- no NPC name (2026-12-13)
g.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- client needs Head/Neck for the look-at
local old = g:FindFirstChild("FishingSeat")
if old then
	old:Destroy()
end
local seat = Instance.new("Part")
seat.Name = "FishingSeat"
seat.Shape = Enum.PartType.Cylinder
seat.Size = Vector3.new(2.6, 1.1, 1.1)
seat.CFrame = rootCF * CFrame.new(0, -1.55, 0.15)
seat.Color = Color3.fromRGB(124, 82, 46)
seat.Material = Enum.Material.Wood
seat.Anchored = true
seat.TopSurface = Enum.SurfaceType.Smooth
seat.Parent = g
for _, e in { -1, 1 } do
	local ring = Instance.new("Part")
	ring.Name = "SeatRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.12, 1.0, 1.0)
	ring.CFrame = seat.CFrame * CFrame.new(e * 1.31, 0, 0)
	ring.Color = Color3.fromRGB(214, 170, 112)
	ring.Material = Enum.Material.Wood
	ring.Anchored, ring.CanCollide = true, false
	ring.Parent = seat
end
-- Remotes: ReplicatedStorage.Fisherman.Remotes { Dialog: RemoteEvent, Action: RemoteEvent }
local RS = game:GetService("ReplicatedStorage")
local f = RS:FindFirstChild("Fisherman") or Instance.new("Folder")
f.Name = "Fisherman"
f.Parent = RS
local r = f:FindFirstChild("Remotes") or Instance.new("Folder")
r.Name = "Remotes"
r.Parent = f
for name, cls in { Dialog = "RemoteEvent", Action = "RemoteEvent" } -- shop remotes: ReplicatedStorage.TravelerShop do
	if not r:FindFirstChild(name) then
		local x = Instance.new(cls)
		x.Name = name
		x.Parent = r
	end
end
