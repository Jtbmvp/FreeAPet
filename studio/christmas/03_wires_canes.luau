-- Christmas Update 2026 · step 3: visible wires for the string lights (RopeConstraints on 1 invisible anchor, 0 extra
-- geometry). Candy cane hooks are built cleanly in step 2; legacy 8-part canes are also upgraded if found.
-- Lobby lighting lives in StarterPlayerScripts.Client.MapV6Mood (lobby profile):
--   Lighting  ClockTime 14, Brightness 2.1, OutdoorAmbient #AEBEDC, Ambient #7A88A8, Exposure -0.1
--   Atmosphere Density 0.3, Haze 1.4, Glare 0.1, Color #DCEBFF, Decay #A7C3E6, Offset 0.15
--   Color TintColor #F1F6FF, Saturation 0.12, Contrast 0.08, Brightness 0 | Bloom 0.6 / 26 / 1.35
local Lobby = workspace.Map.Collision.NewMap_V6.Lobby
local lights = workspace.Map.ChristmasDecor.StringLights
local old = lights:FindFirstChild("WireAnchor")
if old then old:Destroy() end
local anchor = Instance.new("Part")
anchor.Name = "WireAnchor"
anchor.Anchored, anchor.CanCollide, anchor.CanTouch, anchor.CanQuery = true, false, false, false
anchor.Transparency, anchor.Size = 1, Vector3.one * 0.2
anchor.CFrame = CFrame.new(645, -2, 3550)
anchor.Parent = lights

local function att(p)
	local a = Instance.new("Attachment")
	a.Parent = anchor
	a.WorldPosition = p
	return a
end
local wires = 0
local function wire(a, b, sag)
	local r = Instance.new("RopeConstraint")
	r.Attachment0, r.Attachment1 = att(a), att(b)
	local d = (a - b).Magnitude
	r.Length = d + 8 * sag * sag / (3 * d)
	r.Visible, r.Thickness, r.Color = true, 0.08, BrickColor.new("Black")
	r.Parent = anchor
	wires += 1
end
local function lampTop(m)
	local cf, s = m:GetBoundingBox()
	return Vector3.new(cf.X, cf.Y + s.Y / 2 - 2.4, cf.Z)
end
do -- same pairs as step 2
	local ring = {}
	for _, m in ipairs(Lobby.Decor.Lamps:GetChildren()) do
		local p = lampTop(m)
		table.insert(ring, { p = p, a = math.atan2(p.Z - 3550, p.X - 645) })
	end
	table.sort(ring, function(x, y) return x.a < y.a end)
	for k = 1, #ring do
		local a, b = ring[k].p, ring[k % #ring + 1].p
		if (a - b).Magnitude < 42 then wire(a, b, 1.6) end
	end
	local ent = {}
	for _, m in ipairs(Lobby.Props:GetChildren()) do
		if m.Name == "Lamp_Post_Lantern" then table.insert(ent, lampTop(m)) end
	end
	for i = 1, #ent do
		for j = i + 1, #ent do
			local a, b = ent[i], ent[j]
			if math.sign(a.X - 645) == math.sign(b.X - 645) and (a - b).Magnitude < 32 then wire(a, b, 1.4) end
		end
	end
end

-- candy canes: only refine legacy 8-part canes (step 2 already creates 12-part Studs canes with snow collars)
local fixed = 0
for _, m in ipairs(workspace.Map.ChristmasDecor.CandyCanes:GetChildren()) do
	local parts = m:GetChildren()
	if #parts <= 9 then
		local RED, WHITE = Color3.fromRGB(214, 40, 48), Color3.fromRGB(250, 250, 250)
		table.sort(parts, function(a, b) return a.Position.Y < b.Position.Y end)
		local stem = parts[1]
		local base = stem.CFrame * CFrame.new(0, -0.5, 0)
		for i = 6, #parts do parts[i]:Destroy() end
		local function seg(size, cf, col)
			local p = stem:Clone()
			p.Size, p.CFrame, p.Color = size, cf, col
			p.MaterialVariant = "Studs"
			p.Parent = m
		end
		seg(Vector3.new(0.7, 0.8, 0.7), base * CFrame.new(0.12, 5.3, 0) * CFrame.Angles(0, 0, math.rad(-30)), WHITE)
		seg(Vector3.new(1.0, 0.7, 0.7), base * CFrame.new(0.75, 5.72, 0), RED)
		seg(Vector3.new(0.7, 0.8, 0.7), base * CFrame.new(1.38, 5.3, 0) * CFrame.Angles(0, 0, math.rad(30)), WHITE)
		seg(Vector3.new(0.7, 0.6, 0.7), base * CFrame.new(1.55, 4.75, 0), RED)
		fixed += 1
	end
end
return ("wires=%d canes=%d"):format(wires, fixed)
