-- Studio command bar: builds Workspace.VipLounge (2026-12-23). Touches no other map part.
-- VipAreaService uses Barrier, Zone and Exit; clients find the barrier by the tag "VipBarrier".
local CX, CZ = 742, 3575 -- free floor by the east cliff, between the two sakura trees
local old = workspace:FindFirstChild("VipLounge")
if old then
	old:Destroy()
end
local GOLD, DARK_GOLD = Color3.fromRGB(255, 196, 46), Color3.fromRGB(214, 138, 20)
local PURPLE, DARK_PURPLE, RED = Color3.fromRGB(122, 62, 196), Color3.fromRGB(74, 36, 128), Color3.fromRGB(206, 38, 58)
local model = Instance.new("Model")
model.Name = "VipLounge"
model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic

local function part(name, x, y, z, sx, sy, sz, color, props)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = Vector3.new(sx, sy, sz)
	p.CFrame = CFrame.new(CX + x, y, CZ + z)
	p.Color = color
	p.Material = Enum.Material.Plastic
	p.MaterialVariant = "Studs"
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props or {} do
		p[key] = value
	end
	p.Parent = model
	return p
end

part("Floor", 0, 0.2, 0, 24, 0.4, 24, DARK_PURPLE)
part("FloorInner", 0, 0.25, 0, 20, 0.4, 20, PURPLE)
part("Carpet", -7, 0.3, 0, 10, 0.4, 6, RED)
for _, sx in { -1, 1 } do
	for _, sz in { -1, 1 } do
		part("Pillar", sx * 11, 6, sz * 11, 2, 12, 2, GOLD)
		part("PillarBase", sx * 11, 0.9, sz * 11, 3, 1.4, 3, DARK_GOLD)
		part("PillarCap", sx * 11, 12.4, sz * 11, 3, 1, 3, DARK_GOLD)
		part("PillarBall", sx * 11, 13.7, sz * 11, 1.6, 1.6, 1.6, GOLD)
	end
end
for _, sz in { -1, 1 } do
	part("Rail", 0, 3.4, sz * 11, 20, 0.8, 0.8, GOLD)
	part("RailLow", 0, 1.4, sz * 11, 20, 0.8, 0.8, GOLD)
	for i = -2, 2 do
		part("Post", i * 4, 1.9, sz * 11, 0.8, 3, 0.8, DARK_GOLD)
	end
	part("Beam", 0, 11.2, sz * 11, 20, 1, 1, GOLD)
end
part("Rail", 11, 3.4, 0, 0.8, 0.8, 20, GOLD)
part("RailLow", 11, 1.4, 0, 0.8, 0.8, 20, GOLD)
for i = -2, 2 do
	part("Post", 11, 1.9, i * 4, 0.8, 3, 0.8, DARK_GOLD)
end
part("Beam", 11, 11.2, 0, 1, 1, 20, GOLD)

part("SignBeam", -11, 11.2, 0, 1, 1, 20, GOLD)
local sign = part("Sign", -11, 14, 0, 1.2, 5, 13, PURPLE)
part("SignFrame", -10.9, 14, 0, 1, 6, 14, GOLD)
local gui = Instance.new("SurfaceGui")
gui.Face = Enum.NormalId.Left
gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
gui.PixelsPerStud = 18
gui.LightInfluence = 0
gui.Parent = sign
local text = Instance.new("TextLabel")
text.Size = UDim2.fromScale(1, 1)
text.BackgroundTransparency = 1
text.Text = "VIP"
text.TextScaled = true
text.FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
text.TextColor3 = Color3.fromRGB(255, 220, 70)
local stroke = Instance.new("UIStroke")
stroke.Thickness = 8
stroke.Color = Color3.fromRGB(40, 16, 70)
stroke.Parent = text
text.Parent = gui

-- invisible walls, the barrier, the checked zone and where players are put back
local wall = { Transparency = 1, CanQuery = false, CanTouch = false, CastShadow = false }
local marker = { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }
for _, sz in { -1, 1 } do
	part("Wall", 0, 10, sz * 11, 22, 20, 1, GOLD, wall)
end
part("Wall", 11, 10, 0, 1, 20, 22, GOLD, wall)
part("Wall", -11, 15.4, 0, 1, 9.4, 22, GOLD, wall)
local barrier = part("Barrier", -11, 5.55, 0, 0.6, 10.3, 20, Color3.fromRGB(255, 214, 80), {
	Material = Enum.Material.Neon, MaterialVariant = "", Transparency = 0.72, CastShadow = false, CanQuery = false,
})
game:GetService("CollectionService"):AddTag(barrier, "VipBarrier")
part("Zone", 0.8, 10, 0, 20.4, 20, 20.4, GOLD, marker)
local exit = part("Exit", -18, 3.2, 0, 1, 1, 1, GOLD, marker)
exit.CFrame = CFrame.lookAt(exit.Position, exit.Position + Vector3.new(-1, 0, 0))

-- crown on a pedestal and two sofas
part("Pedestal", 6, 1.2, 0, 5, 1.6, 5, DARK_GOLD)
part("Pedestal2", 6, 2.6, 0, 3.6, 1.4, 3.6, GOLD)
local band = part("CrownBand", 6, 4.1, 0, 3, 1.2, 3, GOLD)
for _, q in { { -1.2, -1.2 }, { 1.2, -1.2 }, { -1.2, 1.2 }, { 1.2, 1.2 } } do
	part("CrownPoint", 6 + q[1], 5.3, q[2], 0.6, 1.4, 0.6, GOLD)
	part("Gem", 6 + q[1], 6.2, q[2], 0.6, 0.6, 0.6, RED)
end
part("CrownFill", 6, 4.7, 0, 2, 0.6, 2, PURPLE)
for _, sz in { -1, 1 } do
	part("SofaSeat", 1, 1.2, sz * 8.2, 9, 1.6, 3, RED)
	part("SofaBack", 1, 2.8, sz * 9.4, 9, 2.4, 1, RED)
	for _, sx in { -1, 1 } do
		part("SofaArm", 1 + sx * 4.9, 1.9, sz * 8.4, 1, 3, 3.4, GOLD)
	end
end
local light = Instance.new("PointLight")
light.Color = Color3.fromRGB(255, 214, 120)
light.Range = 22
light.Brightness = 1.2
light.Parent = band
model.PrimaryPart = model:FindFirstChild("Floor")
model.Parent = workspace
