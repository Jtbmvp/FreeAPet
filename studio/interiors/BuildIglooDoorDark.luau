--!nonstrict
-- BuildIglooDoorDark (2026-12-05). Run once in Studio Edit (command bar / MCP execute_luau).
-- No door: the igloo tunnel opening reads as pitch-black darkness going inside.
-- Removes the old DoorFlap (fur curtain + bar), turns the tunnel shades/back wall pure black
-- and lines the tunnel (z 4526.6 -> 4537.1) with black walls/floor/ceiling, with a soft
-- snow-to-black gradient on the first ~2.5 studs so it reads as depth, not a flat panel.
-- Purely visual (no collision/query/touch): IglooEntrance prompt and enter cutscene unchanged.
-- Idempotent: replaces SealedEntrance.DarkTunnel.
local se = workspace.Map.Collision.NewMap_V6.Ice.Igloo_Mesh.SealedEntrance
for _, n in { "DoorFlap", "DarkTunnel" } do
	local o = se:FindFirstChild(n)
	if o then o:Destroy() end
end
local BLACK = Color3.new(0, 0, 0)
local function blacken(p)
	p.Color, p.Material, p.Reflectance, p.CastShadow = BLACK, Enum.Material.Neon, 0, false -- black Neon: unlit, no sky tint, no bloom
end
for _, n in { "FloorShade_1", "FloorShade_2", "WallShade_L", "WallShade_R", "DarkInterior" } do
	local p = se:FindFirstChild(n)
	if p then blacken(p) end
end
local V = Vector3.new
local m = Instance.new("Model")
m.Name = "DarkTunnel"
local Z0, Z1 = 4526.6, 4537.1
local ZL, ZC = Z1 - Z0, (Z0 + Z1) / 2
local function P(name, size, cf, face, gradRot)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame = name, size, cf
	blacken(p)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if face then -- snow-tinted rim fading to black a couple of studs in
		local g = Instance.new("SurfaceGui")
		g.Face, g.LightInfluence, g.SizingMode = face, 0, Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 20
		local f = Instance.new("Frame")
		f.Size, f.BorderSizePixel = UDim2.fromScale(1, 1), 0
		f.BackgroundColor3 = Color3.fromRGB(120, 135, 160)
		local u = Instance.new("UIGradient")
		u.Rotation = gradRot
		u.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.15),
			NumberSequenceKeypoint.new(0.08, 0.55),
			NumberSequenceKeypoint.new(0.24, 1),
			NumberSequenceKeypoint.new(1, 1),
		})
		u.Parent, f.Parent, g.Parent = f, g, p
	end
	p.Parent = m
	return p
end
-- side walls (inner faces point toward x=630), floor (Top), ceiling (Bottom)
P("WallL", V(0.2, 9.4, ZL), CFrame.new(630 - 3.95, 49.6, ZC), Enum.NormalId.Right, 180)
P("WallR", V(0.2, 9.4, ZL), CFrame.new(630 + 3.95, 49.6, ZC), Enum.NormalId.Left, 0)
P("Floor", V(7.8, 0.1, ZL), CFrame.new(630, 45.06, ZC), Enum.NormalId.Top, 90)
P("Ceiling", V(7.8, 0.2, ZL), CFrame.new(630, 54.2, ZC), Enum.NormalId.Bottom, 90)
P("Back", V(8.2, 10, 0.2), CFrame.new(630, 49.6, Z1))
m.Parent = se
