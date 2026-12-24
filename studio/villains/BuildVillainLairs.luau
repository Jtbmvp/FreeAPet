-- BuildVillainLairs (2026-12-18, run in the Studio command bar / execute_luau, Edit): a few villain props in the
-- cabin, pyramid and castle, around the user's own NPC models (never touched). Re-runnable: rebuilds
-- Map.Interiors.<X>.VillainLair. Positions are relative to the NPC root (x = its right, z = in front), dropped on
-- the floor by raycast; checked against walls/pillars/furniture with GetPartBoundsInBox.
local Interiors = workspace.Map.Interiors
local Pets = game.ServerStorage.PetsV3.Models

local function part(parent, props)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, props.CanCollide == true, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in props do
		if k ~= "CanCollide" then
			(p :: any)[k] = v
		end
	end
	p.Parent = parent
	return p
end

local function setup(roomName, build)
	local room = Interiors[roomName]
	local npc = room.QuestNpc
	local root = npc.HumanoidRootPart
	local old = room:FindFirstChild("VillainLair")
	if old then
		old:Destroy()
	end
	local lair = Instance.new("Model")
	lair.Name = "VillainLair"
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	local base = CFrame.lookAt(root.Position, root.Position + look.Unit)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { npc, lair }
	local function at(x, z, yaw)
		local p = (base * CFrame.new(x, 0, -z)).Position
		-- (2026-12-18 fix) cast from just above the floor: from root + 4 it hit things above the floor and the
		-- castle braziers / pyramid jars ended up floating 4-7 studs up
		local hit = workspace:Raycast(p + Vector3.new(0, -1.5, 0), Vector3.new(0, -10, 0), params)
		local y = if hit then hit.Position.Y else p.Y - 3
		return CFrame.new(p.X, y, p.Z) * base.Rotation * CFrame.Angles(0, math.rad(yaw or 0), 0)
	end
	local function pet(id, cf, height, look)
		local m = Pets:FindFirstChild(id)
		if not m then
			return nil
		end
		m = m:Clone()
		for _, d in m:GetDescendants() do
			if d:IsA("BaseScript") or d:IsA("AnimationController") or d:IsA("Humanoid") or d:IsA("ProximityPrompt") then
				d:Destroy()
			elseif d:IsA("BasePart") then
				d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
			end
		end
		local _, size = m:GetBoundingBox()
		m:ScaleTo(m:GetScale() * height / size.Y)
		local bcf, bsize = m:GetBoundingBox()
		local offset = m:GetPivot().Position - (bcf.Position - Vector3.new(0, bsize.Y / 2, 0))
		m:PivotTo(cf * CFrame.new(offset))
		look(m)
		m.Parent = lair
		return m
	end
	-- light on the villain's face from below + a dark aura at the feet
	local faceLight = part(lair, { Name = "FaceLight", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = base * CFrame.new(0, -1.6, -2.6) })
	local feet = part(lair, { Name = "Aura", Size = Vector3.new(4, 0.2, 4), Transparency = 1, CFrame = at(0, 0) * CFrame.new(0, 0.15, 0) })
	build(lair, at, part, pet, faceLight, feet)
	lair.Parent = room
	return lair
end

local function spot(parent, color, brightness, range)
	local l = Instance.new("SpotLight")
	l.Face = Enum.NormalId.Top
	l.Angle = 70
	l.Color, l.Brightness, l.Range = color, brightness, range
	l.Shadows = true
	l.Parent = parent
end
local function aura(parent, color)
	local e = Instance.new("ParticleEmitter")
	e.Name = "VillainAura"
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(color)
	e.LightEmission = 0.2
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.75), NumberSequenceKeypoint.new(1, 1) })
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 3) })
	e.Lifetime = NumberRange.new(2.5, 3.5)
	e.Rate = 6
	e.Speed = NumberRange.new(0.3, 0.8)
	e.SpreadAngle = Vector2.new(180, 10)
	e.Acceleration = Vector3.new(0, 0.4, 0)
	e.RotSpeed = NumberRange.new(-20, 20)
	e.Parent = parent
end
local function fire(parent, color, second, size)
	local f = Instance.new("Fire")
	f.Color, f.SecondaryColor, f.Size, f.Heat = color, second, size or 3, 6
	f.Parent = parent
	local l = Instance.new("PointLight")
	l.Color, l.Brightness, l.Range = color, 1.6, 14
	l.Parent = parent
end
local function brazier(lair, part, cf, stone, color, second)
	part(lair, { Name = "BrazierBase", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.6, 1.1, 1.1), Material = Enum.Material.Slate, Color = stone, CFrame = cf * CFrame.new(0, 1.3, 0) * CFrame.Angles(0, 0, math.rad(90)), CanCollide = true })
	part(lair, { Name = "BrazierFoot", Size = Vector3.new(1.6, 0.3, 1.6), Material = Enum.Material.Slate, Color = stone, CFrame = cf * CFrame.new(0, 0.15, 0) })
	part(lair, { Name = "BrazierBowl", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 2.2, 2.2), Material = Enum.Material.Metal, Color = Color3.fromRGB(45, 40, 38), CFrame = cf * CFrame.new(0, 2.9, 0) * CFrame.Angles(0, 0, math.rad(90)) })
	local core = part(lair, { Name = "Embers", Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 0.6, 1.4), Material = Enum.Material.Neon, Color = color, CFrame = cf * CFrame.new(0, 3.2, 0) })
	fire(core, color, second, 3)
end

-- Bram: lumberjack's cabin. Axe in a chopping stump, a pile of fresh logs, a caged forest pet.
setup("CabinInterior", function(lair, at, part, pet, faceLight, feet)
	local wood, bark = Color3.fromRGB(150, 110, 70), Color3.fromRGB(86, 58, 38)
	local s = at(-4.2, 2.6, 20)
	part(lair, { Name = "Stump", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.6, 2.4, 2.4), Material = Enum.Material.Wood, Color = bark, CFrame = s * CFrame.new(0, 0.8, 0) * CFrame.Angles(0, 0, math.rad(90)), CanCollide = true })
	part(lair, { Name = "StumpTop", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.05, 2.2, 2.2), Material = Enum.Material.WoodPlanks, Color = wood, CFrame = s * CFrame.new(0, 1.62, 0) * CFrame.Angles(0, 0, math.rad(90)) })
	local axe = s * CFrame.new(0.2, 2.6, 0) * CFrame.Angles(0, 0, math.rad(-18))
	part(lair, { Name = "AxeHandle", Size = Vector3.new(0.22, 2.6, 0.22), Material = Enum.Material.Wood, Color = Color3.fromRGB(120, 80, 45), CFrame = axe })
	part(lair, { Name = "AxeHead", Size = Vector3.new(1.1, 0.7, 0.14), Material = Enum.Material.Metal, Color = Color3.fromRGB(70, 70, 76), CFrame = axe * CFrame.new(0.35, -1.05, 0) })
	part(lair, { Name = "AxeEdge", Size = Vector3.new(0.12, 0.72, 0.16), Material = Enum.Material.Metal, Color = Color3.fromRGB(190, 60, 50), CFrame = axe * CFrame.new(0.92, -1.05, 0) })
	local logs = at(4.6, 5.2, -35)
	for i, p in { { -1.1, 0.55 }, { 0, 0.55 }, { 1.1, 0.55 }, { -0.55, 1.5 }, { 0.55, 1.5 }, { 0, 2.45 } } do
		part(lair, { Name = "Log" .. i, Shape = Enum.PartType.Cylinder, Size = Vector3.new(3.6, 1.05, 1.05), Material = Enum.Material.Wood, Color = bark, CFrame = logs * CFrame.new(0, p[2], p[1]), CanCollide = true })
	end
	part(lair, { Name = "Sawdust", Size = Vector3.new(3.4, 0.08, 2.6), Material = Enum.Material.Sand, Color = Color3.fromRGB(214, 180, 128), CFrame = logs * CFrame.new(0, 0.04, -2.2) })
	-- cage with a trapped Acorn Squirrel (x = 3, z = 11: clear of the chair by the left wall)
	local c = at(3, 11, 30)
	part(lair, { Name = "CageFloor", Size = Vector3.new(3, 0.3, 3), Material = Enum.Material.WoodPlanks, Color = bark, CFrame = c * CFrame.new(0, 0.15, 0), CanCollide = true })
	part(lair, { Name = "CageTop", Size = Vector3.new(3, 0.3, 3), Material = Enum.Material.WoodPlanks, Color = bark, CFrame = c * CFrame.new(0, 3.3, 0) })
	for i = 0, 3 do
		for j = 0, 3 do
			if i == 0 or i == 3 or j == 0 or j == 3 then
				part(lair, { Name = "Bar", Size = Vector3.new(0.14, 3, 0.14), Material = Enum.Material.Metal, Color = Color3.fromRGB(60, 58, 60), CFrame = c * CFrame.new(-1.35 + i * 0.9, 1.75, -1.35 + j * 0.9) })
			end
		end
	end
	pet("AcornSquirrel", c * CFrame.new(0, 0.3, 0) * CFrame.Angles(0, math.rad(180), 0), 1.9, function() end)
	spot(faceLight, Color3.fromRGB(255, 120, 60), 2.2, 10)
	aura(feet, Color3.fromRGB(40, 30, 20))
end)

-- Old Mummy: cursed green fire urns, dried-out water jars, a petrified pet turned to sandstone.
-- (pillars stand at x = +-11.6, z = 5.8, 6.7 wide: the jars stay in front of them)
setup("PyramidInterior", function(lair, at, part, pet, faceLight, feet)
	local stone = Color3.fromRGB(150, 120, 80)
	brazier(lair, part, at(-6, 1.5), stone, Color3.fromRGB(110, 255, 90), Color3.fromRGB(20, 90, 30))
	brazier(lair, part, at(6, 1.5), stone, Color3.fromRGB(110, 255, 90), Color3.fromRGB(20, 90, 30))
	for i, p in { { -8.5, 1, 0 }, { -6.9, -0.4, 1 }, { 8.6, 1.0, 2 } } do
		local cf = at(p[1], p[2], p[3] * 40)
		local tipped = p[3] == 1
		local body = if tipped then cf * CFrame.new(0, 0.7, 0) * CFrame.Angles(math.rad(90), 0, 0) else cf * CFrame.new(0, 1, 0)
		part(lair, { Name = "DryJar" .. i, Shape = Enum.PartType.Ball, Size = Vector3.new(1.8, 1.8, 1.8), Material = Enum.Material.Slate, Color = Color3.fromRGB(176, 104, 64), CFrame = body, CanCollide = true })
		part(lair, { Name = "JarNeck" .. i, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 0.9, 0.9), Material = Enum.Material.Slate, Color = Color3.fromRGB(160, 92, 56), CFrame = body * CFrame.new(0, 1.05, 0) * CFrame.Angles(0, 0, math.rad(90)) })
	end
	part(lair, { Name = "Spill", Size = Vector3.new(2.6, 0.06, 1.6), Material = Enum.Material.Sand, Color = Color3.fromRGB(200, 170, 110), CFrame = at(-6.8, 1.6) * CFrame.new(0, 0.03, 0) })
	pet("BallScorpion", at(4.5, 6.5, -140), 1.8, function(m)
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.Material, d.Color = Enum.Material.Sandstone, Color3.fromRGB(190, 160, 110)
				if d:IsA("MeshPart") then
					d.TextureID = ""
				end
			elseif d:IsA("Decal") or d:IsA("SurfaceAppearance") then
				d:Destroy()
			end
		end
	end)
	spot(faceLight, Color3.fromRGB(120, 255, 110), 2.4, 11)
	aura(feet, Color3.fromRGB(150, 120, 70))
end)

-- Sir Gareth: ghost-fire braziers by the throne, a cracked crown on the floor, a faded (forgotten) pet.
setup("CastleInterior", function(lair, at, part, pet, faceLight, feet)
	local stone = Color3.fromRGB(70, 68, 82)
	brazier(lair, part, at(-4.2, 0.8), stone, Color3.fromRGB(120, 170, 255), Color3.fromRGB(70, 40, 160))
	brazier(lair, part, at(4.2, 0.8), stone, Color3.fromRGB(120, 170, 255), Color3.fromRGB(70, 40, 160))
	local crown = at(2.4, 4.2, 25) * CFrame.new(0, 0.3, 0) * CFrame.Angles(math.rad(14), 0, math.rad(8))
	part(lair, { Name = "CrownBand", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 1.5, 1.5), Material = Enum.Material.Metal, Color = Color3.fromRGB(140, 115, 50), CFrame = crown * CFrame.Angles(0, 0, math.rad(90)) })
	for i = 0, 4 do
		local a = math.rad(i * 72)
		part(lair, { Name = "CrownSpike", Size = Vector3.new(0.18, 0.45, 0.18), Material = Enum.Material.Metal, Color = Color3.fromRGB(140, 115, 50), CFrame = crown * CFrame.new(math.cos(a) * 0.68, 0.4, math.sin(a) * 0.68) })
	end
	part(lair, { Name = "CrownGem", Shape = Enum.PartType.Ball, Size = Vector3.new(0.3, 0.3, 0.3), Material = Enum.Material.Neon, Color = Color3.fromRGB(170, 120, 255), CFrame = crown * CFrame.new(0.72, 0.05, 0) })
	pet("CobbleRat", at(-4.2, 5, 35), 1.5, function(m)
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.Transparency = math.max(d.Transparency, 0.55)
				d.Color = Color3.fromRGB(150, 190, 255)
				d.Material = Enum.Material.Glass
			end
		end
	end)
	spot(faceLight, Color3.fromRGB(120, 150, 255), 2.4, 11)
	aura(feet, Color3.fromRGB(110, 140, 220))
end)
