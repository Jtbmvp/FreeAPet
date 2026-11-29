--!nonstrict
-- BuildNpcQuests (MIDAS, 2026-11-29). Run once in Studio Edit (command bar / MCP
-- execute_luau) to (re)create everything the NPC quests need besides the scripts:
--   ReplicatedStorage.NpcQuests.Remotes (Dialog, Action, State, Ready)
--   ReplicatedStorage.Assets.Animals.{FrostPup, Wispling, TimberCub, PharaohScarab}
--   Workspace.Map.Interiors.<Igloo|Castle|Cabin|Pyramid>Interior.QuestNpc
--   Workspace.NpcQuestItems.{FrostCrystal(5), SpiritFlame(4), GoldenScarab(5)}
-- Scripts (same folder): QuestData -> ReplicatedStorage.NpcQuests.QuestData,
-- NpcQuestServer -> ServerScriptService, NpcQuestClient -> StarterPlayerScripts.
-- Idempotent: replaces its own objects only.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local V = Vector3.new
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local function R(x, y, z) return CFrame.Angles(math.rad(x or 0), math.rad(y or 0), math.rad(z or 0)) end
local DARK = rgb(25, 27, 35)

-------------------------------------------------------------------- remotes
local folder = RS:FindFirstChild("NpcQuests") or Instance.new("Folder")
folder.Name = "NpcQuests"
folder.Parent = RS
local remotes = folder:FindFirstChild("Remotes") or Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = folder
for _, n in { "Dialog", "Action", "State", "Ready" } do
	if not remotes:FindFirstChild(n) then
		local e = Instance.new("RemoteEvent")
		e.Name = n
		e.Parent = remotes
	end
end

-------------------------------------------------------------------- pets (face -Z)
local animals = RS.Assets.Animals
local function P(m, name, size, pos, color, opts)
	opts = opts or {}
	local p = Instance.new(opts.class or "Part")
	p.Name = name
	p.Size = size
	p.CFrame = CFrame.new(pos) * (opts.rot or CFrame.identity)
	p.Color = color
	p.Material = opts.mat or Enum.Material.Plastic
	p.TopSurface = opts.smooth and Enum.SurfaceType.Smooth or Enum.SurfaceType.Studs
	p.BottomSurface = Enum.SurfaceType.Inlet
	if opts.shape then p.Shape = opts.shape end
	p.Transparency = opts.tr or 0
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Parent = m
	return p
end
local function newPet(name)
	local old = animals:FindFirstChild(name)
	if old then old:Destroy() end
	local m = Instance.new("Model")
	m.Name = name
	m:SetAttribute("MadeBy", "MIDAS NpcQuests 2026-11-29")
	return m
end

do -- Frost Pup
	local m = newPet("FrostPup")
	local W, B, LB, ICE = rgb(242, 248, 255), rgb(120, 185, 240), rgb(175, 215, 250), rgb(90, 230, 255)
	P(m, "Body", V(2, 1.6, 2.6), V(0, 1.6, 0.2), W)
	P(m, "Back", V(2.02, 0.4, 1.8), V(0, 2.25, 0.4), LB)
	P(m, "Head", V(1.7, 1.5, 1.5), V(0, 2.7, -1.3), W)
	P(m, "Mask", V(1.72, 0.35, 1.1), V(0, 3.3, -1.2), LB)
	P(m, "Snout", V(0.9, 0.6, 0.6), V(0, 2.35, -2.3), W, { smooth = true })
	P(m, "Nose", V(0.38, 0.26, 0.2), V(0, 2.55, -2.62), DARK, { smooth = true })
	for _, s in { -1, 1 } do
		P(m, "Eye", V(0.28, 0.36, 0.1), V(0.4 * s, 2.95, -2.06), DARK, { smooth = true })
		P(m, "EyeShine", V(0.1, 0.1, 0.05), V(0.4 * s + 0.06, 3.04, -2.12), W, { smooth = true })
		P(m, "Ear", V(0.4, 0.75, 0.55), V(0.55 * s, 3.85, -1.3), B, { class = "WedgePart" })
		P(m, "Cheek", V(0.25, 0.15, 0.05), V(0.62 * s, 2.62, -2.06), rgb(255, 190, 205), { smooth = true })
		for _, z in { -0.7, 1.1 } do
			P(m, "Leg", V(0.5, 0.8, 0.5), V(0.65 * s, 0.5, z), W)
			P(m, "Paw", V(0.56, 0.22, 0.6), V(0.65 * s, 0.11, z - 0.03), B)
		end
	end
	P(m, "Tail", V(0.45, 0.45, 1.1), V(0, 2.5, 1.75), W, { rot = R(40, 0, 0) })
	P(m, "TailTip", V(0.47, 0.47, 0.4), V(0, 2.95, 2.15), B, { rot = R(40, 0, 0) })
	P(m, "Collar", V(1.75, 0.28, 0.3), V(0, 2.1, -0.95), B)
	P(m, "Pendant", V(0.3, 0.42, 0.18), V(0, 1.82, -1.12), ICE, { mat = Enum.Material.Neon, rot = R(0, 0, 45) })
	P(m, "Gem", V(0.26, 0.38, 0.12), V(0, 3.15, -2.07), ICE, { mat = Enum.Material.Neon, rot = R(0, 0, 45) })
	m.Parent = animals
end

do -- Wispling
	local m = newPet("Wispling")
	local G, G2, GOLD = rgb(175, 238, 255), rgb(130, 215, 250), rgb(255, 205, 70)
	P(m, "Body", V(2, 2, 1.8), V(0, 1.9, 0), G, { tr = 0.08 })
	P(m, "Top", V(1.4, 0.6, 1.3), V(0, 3.2, 0), G, { tr = 0.08 })
	P(m, "Tip", V(0.75, 0.75, 0.75), V(0, 3.75, 0.15), G2, { tr = 0.1, rot = R(0, 45, 35) })
	for i, x in { -0.6, 0, 0.6 } do
		P(m, "Wisp", V(0.6, 0.5, 0.6), V(x, 0.7 + (i == 2 and -0.15 or 0), 0.15 * (i - 2)), G2, { tr = 0.15, rot = R(0, 20 * i, 0) })
	end
	for _, s in { -1, 1 } do
		P(m, "Eye", V(0.36, 0.56, 0.1), V(0.42 * s, 2.2, -0.92), rgb(20, 30, 70), { smooth = true })
		P(m, "EyeShine", V(0.12, 0.12, 0.05), V(0.42 * s + 0.07, 2.35, -0.98), rgb(255, 255, 255), { smooth = true })
		P(m, "Arm", V(0.42, 0.55, 0.42), V(1.15 * s, 1.8, -0.1), G2, { tr = 0.08, rot = R(0, 0, -20 * s) })
		P(m, "Blush", V(0.25, 0.12, 0.05), V(0.68 * s, 1.88, -0.92), rgb(255, 180, 220), { smooth = true })
	end
	P(m, "Mouth", V(0.32, 0.12, 0.1), V(0, 1.72, -0.92), rgb(20, 30, 70), { smooth = true })
	P(m, "CrownBand", V(1.5, 0.3, 1.4), V(0, 2.95, 0), GOLD, { mat = Enum.Material.SmoothPlastic })
	for _, c in { V(-0.6, 0, -0.55), V(0.6, 0, -0.55), V(-0.6, 0, 0.55), V(0.6, 0, 0.55), V(0, 0, -0.62) } do
		P(m, "CrownSpike", V(0.24, 0.36, 0.24), V(c.X, 3.25, c.Z), GOLD, { mat = Enum.Material.SmoothPlastic })
	end
	P(m, "CrownGem", V(0.22, 0.22, 0.1), V(0, 2.95, -0.72), rgb(110, 240, 255), { mat = Enum.Material.Neon })
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range = rgb(150, 235, 255), 0.6, 8
	light.Parent = m.Body
	m.Parent = animals
end

do -- Timber Cub
	local m = newPet("TimberCub")
	local BR, TAN, RED = rgb(140, 90, 55), rgb(215, 175, 125), rgb(200, 45, 40)
	P(m, "Body", V(2.2, 2, 2.2), V(0, 1.5, 0.1), BR)
	P(m, "Belly", V(1.4, 1.3, 0.12), V(0, 1.4, -1.02), TAN, { smooth = true })
	P(m, "Head", V(1.9, 1.6, 1.6), V(0, 3.2, -0.4), BR)
	P(m, "Muzzle", V(0.95, 0.62, 0.5), V(0, 2.92, -1.42), TAN, { smooth = true })
	P(m, "Nose", V(0.42, 0.26, 0.2), V(0, 3.12, -1.72), DARK, { smooth = true })
	for _, s in { -1, 1 } do
		P(m, "Ear", V(0.55, 0.55, 0.38), V(0.7 * s, 4.15, -0.4), BR)
		P(m, "EarIn", V(0.3, 0.3, 0.06), V(0.7 * s, 4.13, -0.62), TAN, { smooth = true })
		P(m, "Eye", V(0.26, 0.32, 0.1), V(0.45 * s, 3.45, -1.22), DARK, { smooth = true })
		P(m, "EyeShine", V(0.09, 0.09, 0.05), V(0.45 * s + 0.05, 3.53, -1.28), rgb(255, 255, 255), { smooth = true })
		for _, z in { -0.6, 0.8 } do
			P(m, "Leg", V(0.72, 0.72, 0.72), V(0.65 * s, 0.36, z), BR)
			P(m, "Pad", V(0.5, 0.08, 0.4), V(0.65 * s, 0.36, z - 0.38), TAN, { smooth = true, rot = R(90, 0, 0) })
		end
	end
	P(m, "Tail", V(0.5, 0.5, 0.4), V(0, 1.4, 1.35), BR)
	P(m, "Scarf", V(2, 0.36, 1.8), V(0, 2.45, -0.35), RED)
	P(m, "ScarfStripe", V(2.02, 0.1, 1.82), V(0, 2.45, -0.35), DARK, { smooth = true })
	P(m, "ScarfEnd", V(0.42, 0.75, 0.16), V(0.5, 2.0, -1.3), RED, { rot = R(0, 0, -8) })
	P(m, "LeafStem", V(0.1, 0.35, 0.1), V(0.3, 4.15, -0.25), rgb(90, 60, 30), { smooth = true })
	P(m, "Leaf", V(0.12, 0.55, 0.75), V(0.3, 4.45, -0.05), rgb(95, 200, 70), { class = "WedgePart", rot = R(0, 90, 0) })
	m.Parent = animals
end

do -- Pharaoh Scarab
	local m = newPet("PharaohScarab")
	local TEAL, TEAL2, GOLD, BLUE = rgb(30, 150, 140), rgb(60, 190, 170), rgb(255, 200, 60), rgb(40, 70, 170)
	P(m, "Shell", V(2.2, 1.2, 2.6), V(0, 1.25, 0.3), TEAL)
	P(m, "Dome", V(1.8, 0.45, 2.2), V(0, 2.05, 0.35), TEAL2)
	P(m, "Split", V(0.1, 1.66, 2.64), V(0, 1.45, 0.3), DARK, { smooth = true })
	P(m, "Trim", V(2.3, 0.25, 2.7), V(0, 0.68, 0.3), GOLD, { mat = Enum.Material.SmoothPlastic })
	P(m, "SunDisc", V(0.12, 0.95, 0.95), V(0, 2.33, 0.45), rgb(255, 160, 40), { shape = Enum.PartType.Cylinder, rot = R(0, 0, 90), mat = Enum.Material.SmoothPlastic })
	P(m, "Head", V(1.4, 0.9, 0.9), V(0, 1.3, -1.4), GOLD, { mat = Enum.Material.SmoothPlastic })
	P(m, "Nemes", V(1.6, 0.8, 0.95), V(0, 1.85, -1.35), BLUE)
	for _, y in { 1.65, 1.95 } do
		P(m, "NemesStripe", V(1.62, 0.12, 0.97), V(0, y, -1.35), GOLD, { smooth = true })
	end
	for _, s in { -1, 1 } do
		P(m, "NemesFlap", V(0.3, 0.95, 0.75), V(0.85 * s, 1.35, -1.25), BLUE)
		P(m, "FlapStripe", V(0.32, 0.12, 0.77), V(0.85 * s, 1.4, -1.25), GOLD, { smooth = true })
		P(m, "Eye", V(0.26, 0.26, 0.1), V(0.35 * s, 1.38, -1.86), DARK, { smooth = true })
		P(m, "EyeShine", V(0.09, 0.09, 0.05), V(0.35 * s + 0.05, 1.44, -1.92), rgb(255, 255, 255), { smooth = true })
		for _, z in { -0.6, 0.3, 1.2 } do
			P(m, "Leg", V(0.9, 0.22, 0.22), V(1.35 * s, 0.45, z), rgb(170, 120, 40), { rot = R(0, 0, -25 * s) })
		end
	end
	P(m, "Horn", V(0.26, 0.65, 0.26), V(0, 2.35, -1.7), GOLD, { mat = Enum.Material.SmoothPlastic, rot = R(-20, 0, 0) })
	P(m, "Uraeus", V(0.18, 0.18, 0.1), V(0, 2.0, -1.84), rgb(230, 40, 40), { mat = Enum.Material.Neon })
	m.Parent = animals
end

-------------------------------------------------------------------- NPCs (R15 + welded stud costume)
local I = workspace.Map.Interiors
local function makeRig(colors)
	local d = Instance.new("HumanoidDescription")
	d.HeadColor = colors.skin
	d.LeftArmColor, d.RightArmColor = colors.arms or colors.torso, colors.arms or colors.torso
	d.TorsoColor = colors.torso
	d.LeftLegColor, d.RightLegColor = colors.legs, colors.legs
	local m = Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15)
	m.Name = "QuestNpc"
	local h = m:FindFirstChildOfClass("Humanoid")
	h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	m.HumanoidRootPart.Anchored = true
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then p.CanCollide = false end
	end
	m.HumanoidRootPart.CanCollide = true
	return m
end
local function C(m, partName, name, size, offset, color, opts)
	opts = opts or {}
	local body = m:FindFirstChild(partName)
	local p = Instance.new(opts.class or "Part")
	p.Name, p.Size, p.Color = name, size, color
	p.Material = opts.mat or Enum.Material.Plastic
	p.TopSurface = opts.smooth and Enum.SurfaceType.Smooth or Enum.SurfaceType.Studs
	p.BottomSurface = Enum.SurfaceType.Smooth
	if opts.shape then p.Shape = opts.shape end
	p.Transparency = opts.tr or 0
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.Anchored = false, false, false, true, false
	p.CFrame = body.CFrame * CFrame.new(offset) * (opts.rot or CFrame.identity)
	p.Parent = m
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1, w.Parent = body, p, p
	return p
end
local function nameplate(m, name, title, accent)
	local b = Instance.new("BillboardGui")
	b.Name, b.Adornee, b.Size = "Nameplate", m.Head, UDim2.fromOffset(200, 46)
	b.StudsOffsetWorldSpace, b.MaxDistance, b.LightInfluence = V(0, 2.6, 0), 60, 0
	b.Parent = m.Head
	local function line(text, y, h, color, thick)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Position, t.Size = UDim2.fromScale(0, y), UDim2.new(1, 0, h, 0)
		t.FontFace = Font.fromName("Montserrat", Enum.FontWeight.Heavy)
		t.TextScaled, t.Text, t.TextColor3 = true, text, color
		t.Parent = b
		local s = Instance.new("UIStroke")
		s.Thickness, s.Color, s.Parent = thick, rgb(13, 17, 25), t
	end
	line(name, 0, 0.58, Color3.new(1, 1, 1), 2.5)
	line(string.upper(title), 0.58, 0.42, accent, 2)
end
local function place(m, room, pos, lookAt)
	local old = room:FindFirstChild("QuestNpc")
	if old then old:Destroy() end
	m.Parent = room
	m:PivotTo(CFrame.lookAt(pos, V(lookAt.X, pos.Y, lookAt.Z)))
	local minY = math.huge
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Transparency < 1 then
			local cf, sz = p.CFrame, p.Size
			minY = math.min(minY, cf.Position.Y - (math.abs(cf.UpVector.Y) * sz.Y + math.abs(cf.RightVector.Y) * sz.X + math.abs(cf.LookVector.Y) * sz.Z) / 2)
		end
	end
	m:PivotTo(m:GetPivot() + V(0, pos.Y - minY, 0))
end

do -- Igloo: Old Nuka (behind the hearth, facing the arrival)
	local parka, fur, boots = rgb(45, 95, 150), rgb(245, 240, 230), rgb(90, 60, 40)
	local m = makeRig({ skin = rgb(214, 160, 120), torso = parka, legs = rgb(70, 50, 40) })
	C(m, "Head", "HoodTop", V(1.6, 0.4, 1.5), V(0, 0.75, 0.1), parka)
	C(m, "Head", "HoodBack", V(1.6, 1.4, 0.35), V(0, 0.1, 0.72), parka)
	for _, s in { -1, 1 } do
		C(m, "Head", "HoodSide", V(0.3, 1.4, 1.4), V(0.72 * s, 0.1, 0.05), parka)
		C(m, "Head", "FurSide", V(0.25, 1.3, 0.25), V(0.62 * s, 0.05, -0.62), fur)
	end
	C(m, "Head", "FurTop", V(1.5, 0.3, 0.28), V(0, 0.62, -0.62), fur)
	C(m, "Head", "FurChin", V(1.5, 0.25, 0.28), V(0, -0.6, -0.62), fur)
	C(m, "Head", "Beard", V(0.9, 0.35, 0.15), V(0, -0.45, -0.62), rgb(230, 230, 235), { smooth = true })
	C(m, "UpperTorso", "FurHem", V(2.1, 0.3, 1.15), V(0, -0.9, 0), fur)
	C(m, "UpperTorso", "Stripe", V(2.06, 0.18, 1.08), V(0, 0.1, 0), rgb(200, 60, 50), { smooth = true })
	for _, side in { "Left", "Right" } do
		C(m, side .. "LowerArm", "Cuff", V(1.1, 0.3, 1.1), V(0, -0.2, 0), fur)
		C(m, side .. "Foot", "Boot", V(1.05, 0.6, 1.15), V(0, 0.1, -0.05), boots)
		C(m, side .. "Foot", "BootFur", V(1.1, 0.25, 1.2), V(0, 0.45, -0.05), fur)
	end
	C(m, "RightHand", "Rod", V(0.15, 4.5, 0.15), V(0, 1.6, -0.6), rgb(120, 85, 50), { rot = R(-25, 0, 0), smooth = true })
	C(m, "RightHand", "Line", V(0.04, 2.4, 0.04), V(0, 2.3, -2.4), rgb(220, 220, 220), { smooth = true })
	C(m, "RightHand", "Fish", V(0.3, 0.5, 0.7), V(0, 1.0, -2.4), rgb(150, 190, 210), { smooth = true })
	nameplate(m, "Old Nuka", "Ice Fisher", rgb(127, 208, 255))
	place(m, I.IglooInterior, V(630, -399.76, 4566), V(630, 0, 4534))
end

do -- Castle: Sir Gareth, ghost knight (translucent, hovers)
	local ghost, steel, cape = rgb(170, 235, 255), rgb(190, 215, 230), rgb(110, 170, 220)
	local m = makeRig({ skin = ghost, torso = steel, legs = steel })
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
			p.Material, p.Transparency = Enum.Material.SmoothPlastic, 0.35
		end
	end
	local face = m.Head:FindFirstChildOfClass("Decal")
	if face then face:Destroy() end
	C(m, "Head", "Helm", V(1.35, 1.35, 1.35), V(0, 0.05, 0), steel, { tr = 0.25, mat = Enum.Material.SmoothPlastic })
	C(m, "Head", "Visor", V(1.1, 0.2, 0.1), V(0, 0.1, -0.69), rgb(140, 250, 255), { mat = Enum.Material.Neon })
	C(m, "Head", "Ridge", V(0.15, 0.25, 1.4), V(0, 0.78, 0), steel, { tr = 0.2 })
	C(m, "Head", "Plume", V(0.2, 0.9, 0.9), V(0, 1.25, 0.3), rgb(120, 240, 255), { tr = 0.3, mat = Enum.Material.Neon, rot = R(-20, 0, 0) })
	C(m, "UpperTorso", "Breastplate", V(2.1, 1.6, 1.15), V(0, 0.05, 0), steel, { tr = 0.25, mat = Enum.Material.SmoothPlastic })
	C(m, "UpperTorso", "Crest", V(0.6, 0.7, 0.06), V(0, 0.1, -0.6), rgb(255, 205, 70), { tr = 0.2, mat = Enum.Material.SmoothPlastic })
	C(m, "UpperTorso", "Cape", V(2, 3.4, 0.15), V(0, -1.1, 0.62), cape, { tr = 0.4, rot = R(8, 0, 0) })
	for _, side in { "Left", "Right" } do
		C(m, side .. "UpperArm", "Pauldron", V(1.25, 0.55, 1.25), V(0, 0.45, 0), steel, { tr = 0.25 })
	end
	C(m, "RightHand", "Blade", V(0.2, 4, 0.5), V(0, 1.9, -0.35), rgb(200, 250, 255), { tr = 0.3, mat = Enum.Material.Neon, rot = R(-15, 0, 0) })
	C(m, "RightHand", "Guard", V(0.3, 0.2, 1.2), V(0, 0, -0.1), rgb(255, 205, 70), { tr = 0.2 })
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Parent = rgb(140, 235, 255), 0.8, 12, m.UpperTorso
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(rgb(160, 240, 255))
	pe.Size, pe.Transparency = NumberSequence.new(0.3, 0), NumberSequence.new(0.3, 1)
	pe.Lifetime, pe.Rate, pe.Speed = NumberRange.new(1, 2), 6, NumberRange.new(0.5, 1.5)
	pe.SpreadAngle, pe.LightEmission, pe.Parent = Vector2.new(180, 180), 1, m.LowerTorso
	m:SetAttribute("IdleSpeed", 0.6)
	nameplate(m, "Sir Gareth", "Ghost Knight", rgb(160, 240, 255))
	place(m, I.CastleInterior, V(-83.5, -399.845, 3551), V(-121, 0, 3551))
	m:PivotTo(m:GetPivot() + V(0, 0.4, 0))
end

do -- Cabin: Bram, lumberjack
	local red, jeans = rgb(190, 40, 35), rgb(50, 80, 140)
	local m = makeRig({ skin = rgb(234, 184, 146), torso = red, arms = red, legs = jeans })
	for i = -1, 1 do C(m, "UpperTorso", "Plaid", V(2.04, 0.14, 1.04), V(0, i * 0.5, 0), DARK, { smooth = true }) end
	C(m, "UpperTorso", "PlaidV", V(0.14, 2.04, 1.04), V(0.45, 0, 0), DARK, { smooth = true })
	C(m, "UpperTorso", "PlaidV2", V(0.14, 2.04, 1.04), V(-0.45, 0, 0), DARK, { smooth = true })
	C(m, "Head", "Beanie", V(1.3, 0.55, 1.3), V(0, 0.55, 0.02), rgb(230, 120, 40))
	C(m, "Head", "BeanieFold", V(1.35, 0.25, 1.35), V(0, 0.3, 0.02), rgb(200, 95, 30))
	C(m, "Head", "Pompom", V(0.4, 0.4, 0.4), V(0, 0.95, 0.02), rgb(245, 240, 230), { shape = Enum.PartType.Ball })
	C(m, "Head", "Beard", V(1.25, 0.7, 0.35), V(0, -0.38, -0.5), rgb(120, 70, 35))
	C(m, "Head", "Mustache", V(0.8, 0.18, 0.12), V(0, -0.12, -0.63), rgb(110, 62, 30), { smooth = true })
	C(m, "LowerTorso", "Belt", V(2.05, 0.3, 1.05), V(0, 0.1, 0), rgb(80, 50, 30))
	for _, side in { "Left", "Right" } do
		C(m, side .. "Foot", "Boot", V(1.05, 0.65, 1.2), V(0, 0.12, -0.08), rgb(90, 55, 30))
		C(m, "UpperTorso", "Strap", V(0.25, 2.05, 1.1), V(side == "Left" and -0.65 or 0.65, 0, 0), jeans, { smooth = true })
	end
	C(m, "RightHand", "Handle", V(0.2, 3.4, 0.2), V(0, 1.2, -0.3), rgb(140, 95, 55), { rot = R(-20, 0, 0) })
	C(m, "RightHand", "AxeHead", V(0.15, 0.8, 1.0), V(0, 2.75, -1.15), rgb(170, 175, 185), { mat = Enum.Material.Metal, rot = R(-20, 0, 0) })
	nameplate(m, "Bram", "Lumberjack", rgb(127, 228, 108))
	place(m, I.CabinInterior, V(1320.25, -398.15, 3656.975), V(1313, 0, 3643.2))
end

do -- Pyramid: Dr. Amira, archaeologist
	local khaki = rgb(205, 180, 125)
	local m = makeRig({ skin = rgb(160, 110, 75), torso = khaki, arms = khaki, legs = rgb(120, 90, 60) })
	C(m, "Head", "HelmetBrim", V(2.0, 0.15, 2.0), V(0, 0.55, 0), rgb(235, 220, 180))
	C(m, "Head", "HelmetTop", V(1.3, 0.55, 1.3), V(0, 0.85, 0), rgb(235, 220, 180))
	C(m, "Head", "HelmetBand", V(1.32, 0.15, 1.32), V(0, 0.65, 0), rgb(120, 80, 45), { smooth = true })
	C(m, "Head", "Hair", V(1.25, 0.9, 0.4), V(0, -0.1, 0.5), rgb(40, 25, 20))
	C(m, "Head", "Glasses", V(1.0, 0.18, 0.1), V(0, 0.12, -0.62), DARK, { smooth = true })
	C(m, "UpperTorso", "Strap", V(0.25, 2.3, 1.1), V(0, 0, 0), rgb(110, 70, 40), { rot = R(0, 0, 40), smooth = true })
	C(m, "UpperTorso", "Pocket", V(0.5, 0.45, 0.08), V(-0.5, 0.35, -0.53), rgb(185, 160, 105), { smooth = true })
	C(m, "LowerTorso", "Satchel", V(0.9, 0.8, 0.5), V(0.85, -0.1, -0.1), rgb(130, 85, 45))
	C(m, "LowerTorso", "Belt", V(2.05, 0.3, 1.05), V(0, 0.1, 0), rgb(90, 60, 35))
	for _, side in { "Left", "Right" } do
		C(m, side .. "Foot", "Boot", V(1.05, 0.65, 1.2), V(0, 0.12, -0.08), rgb(85, 55, 35))
	end
	C(m, "RightHand", "Scroll", V(0.4, 1.4, 0.4), V(0, 0, -0.4), rgb(240, 225, 180), { shape = Enum.PartType.Cylinder, rot = R(0, 90, 0) })
	C(m, "LeftHand", "Torch", V(0.2, 1.4, 0.2), V(0, 0.5, -0.2), rgb(120, 80, 45))
	local flame = C(m, "LeftHand", "Flame", V(0.35, 0.45, 0.35), V(0, 1.35, -0.2), rgb(255, 170, 60), { mat = Enum.Material.Neon })
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Parent = rgb(255, 180, 90), 0.7, 12, flame
	nameplate(m, "Dr. Amira", "Archaeologist", rgb(255, 210, 60))
	place(m, I.PyramidInterior, V(1378, -396.872, 4397.2), V(1378, 0, 4414.6))
end

-------------------------------------------------------------------- quest items
local function IP(parent, name, size, cf, color, opts)
	opts = opts or {}
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color = name, size, cf, color
	p.Material, p.Transparency = opts.mat or Enum.Material.Plastic, opts.tr or 0
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = opts.collide or false, opts.collide or false, false
	p.Parent = parent
	return p
end
local function sparkle(parent, color)
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(color)
	pe.Size, pe.Transparency = NumberSequence.new(0.35, 0), NumberSequence.new(0.2, 1)
	pe.Lifetime, pe.Rate, pe.Speed = NumberRange.new(0.8, 1.5), 5, NumberRange.new(0.5, 1.2)
	pe.SpreadAngle, pe.LightEmission, pe.Parent = Vector2.new(180, 180), 1, parent
end
-- Ground points sampled by raycast on each island (open sky, flat, spread out).
local SETS = {
	FrostCrystal = { V(723.3, 45, 4391.5), V(712.7, 45, 4596.2), V(670, 45, 4486), V(627.3, 45, 4375.8), V(605.9, 45, 4596.2) },
	SpiritFlame = { V(-70.1, 70, 3657.1), V(-79.7, 70, 3442.9), V(-157, 70, 3657.1), V(-166.7, 70, 3454.8) },
	GoldenScarab = { V(1466.2, -15, 4367), V(1466.2, -15, 4581.2), V(1456.4, -14.6, 4474.1), V(1368.2, -15, 4605), V(1329, -15, 4367) },
}
local META = { FrostCrystal = { "Pick up", "Frost Crystal" }, SpiritFlame = { "Light", "Spirit Brazier" }, GoldenScarab = { "Pick up", "Golden Scarab" } }
local root = workspace:FindFirstChild("NpcQuestItems")
if root then root:Destroy() end
root = Instance.new("Folder")
root.Name = "NpcQuestItems"
for setName, list in SETS do
	local set = Instance.new("Folder")
	set.Name = setName
	set.Parent = root
	for i, g in list do
		local m = Instance.new("Model")
		m.Name = setName .. "_" .. i
		m:SetAttribute("ItemIndex", i)
		m:SetAttribute("QuestItem", setName)
		local hit = IP(m, "Hit", V(3, 4, 3), CFrame.new(g + V(0, 2, 0)), Color3.new(1, 1, 1), { tr = 1 })
		local pr = Instance.new("ProximityPrompt")
		pr.ActionText, pr.ObjectText = META[setName][1], META[setName][2]
		pr.HoldDuration, pr.MaxActivationDistance, pr.RequiresLineOfSight = 0.4, 10, false
		pr.KeyboardKeyCode = Enum.KeyCode.E
		pr.Parent = hit
		if setName == "FrostCrystal" then
			local spin = Instance.new("Model")
			spin.Name = "Spin"
			spin.Parent = m
			local c = CFrame.new(g + V(0, 1.8, 0))
			local core = IP(spin, "Core", V(0.8, 2, 0.8), c, rgb(110, 230, 255), { mat = Enum.Material.Neon })
			IP(spin, "ShardA", V(0.55, 1.3, 0.55), c * CFrame.new(0.5, -0.3, 0) * R(0, 0, -25), rgb(170, 240, 255), { mat = Enum.Material.Glass, tr = 0.2 })
			IP(spin, "ShardB", V(0.5, 1.1, 0.5), c * CFrame.new(-0.45, -0.4, 0.2) * R(15, 0, 25), rgb(170, 240, 255), { mat = Enum.Material.Glass, tr = 0.2 })
			IP(spin, "ShardC", V(0.45, 0.9, 0.45), c * CFrame.new(0, -0.5, -0.45) * R(-25, 0, 0), rgb(200, 248, 255), { mat = Enum.Material.Glass, tr = 0.2 })
			spin.PrimaryPart = core
			local l = Instance.new("PointLight")
			l.Color, l.Brightness, l.Range, l.Parent = rgb(120, 225, 255), 0.7, 10, core
			sparkle(core, rgb(170, 240, 255))
			IP(m, "SnowMound", V(2.2, 0.5, 2.2), CFrame.new(g + V(0, 0.2, 0)), rgb(240, 246, 255))
		elseif setName == "GoldenScarab" then
			IP(m, "SandMound", V(2.4, 0.5, 2.4), CFrame.new(g + V(0, 0.2, 0)), rgb(230, 200, 140))
			local spin = Instance.new("Model")
			spin.Name = "Spin"
			spin.Parent = m
			local c = CFrame.new(g + V(0, 1.4, 0))
			local shell = IP(spin, "Shell", V(1.1, 0.6, 1.3), c, rgb(255, 195, 50), { mat = Enum.Material.Metal })
			IP(spin, "Dome", V(0.9, 0.25, 1.1), c * CFrame.new(0, 0.4, 0.05), rgb(255, 215, 90), { mat = Enum.Material.Metal })
			IP(spin, "Head", V(0.6, 0.4, 0.4), c * CFrame.new(0, 0, -0.82), rgb(230, 165, 30), { mat = Enum.Material.Metal })
			IP(spin, "Gem", V(0.25, 0.25, 0.1), c * CFrame.new(0, 0.42, -0.4), rgb(40, 200, 190), { mat = Enum.Material.Neon })
			spin.PrimaryPart = shell
			local l = Instance.new("PointLight")
			l.Color, l.Brightness, l.Range, l.Parent = rgb(255, 210, 90), 0.6, 9, shell
			sparkle(shell, rgb(255, 225, 120))
		else -- SpiritFlame brazier; the flame is shown per player by the client
			local stone, dark = rgb(120, 115, 135), rgb(80, 76, 95)
			IP(m, "Base", V(2.6, 0.6, 2.6), CFrame.new(g + V(0, 0.3, 0)), dark, { collide = true })
			IP(m, "Pillar", V(1.5, 3, 1.5), CFrame.new(g + V(0, 2.1, 0)), stone, { collide = true })
			IP(m, "Bowl", V(2.6, 0.6, 2.6), CFrame.new(g + V(0, 3.9, 0)), dark, { collide = true })
			for _, o in { V(1.15, 0, 0), V(-1.15, 0, 0), V(0, 0, 1.15), V(0, 0, -1.15) } do
				IP(m, "Rim", V(o.X ~= 0 and 0.3 or 2.6, 0.5, o.Z ~= 0 and 0.3 or 2.6), CFrame.new(g + V(0, 4.45, 0) + o), stone)
			end
			IP(m, "Moss", V(1.52, 0.3, 1.52), CFrame.new(g + V(0, 1.0, 0)), rgb(120, 160, 110))
			local flame = Instance.new("Model")
			flame.Name = "Flame"
			flame.Parent = m
			local f = IP(flame, "Core", V(1, 1.4, 1), CFrame.new(g + V(0, 4.9, 0)) * R(0, 45, 0), rgb(130, 240, 255), { mat = Enum.Material.Neon, tr = 0.15 })
			local fire = Instance.new("Fire")
			fire.Color, fire.SecondaryColor, fire.Size, fire.Heat, fire.Enabled = rgb(120, 230, 255), rgb(200, 250, 255), 4, 8, false
			fire.Parent = f
			local l = Instance.new("PointLight")
			l.Color, l.Brightness, l.Range, l.Enabled, l.Parent = rgb(130, 235, 255), 1, 14, false, f
			hit.Size, hit.CFrame = V(4, 6, 4), CFrame.new(g + V(0, 3, 0))
		end
		m.PrimaryPart = hit
		m.Parent = set
	end
end
root.Parent = workspace
print("[BuildNpcQuests] done")
