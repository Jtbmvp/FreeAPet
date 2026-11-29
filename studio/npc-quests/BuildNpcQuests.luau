--!nonstrict
-- BuildNpcQuests (MIDAS, 2026-11-29). Run once in Studio Edit (command bar / MCP
-- execute_luau) to (re)create everything the NPC quests need besides the scripts:
--   ReplicatedStorage.NpcQuests.Remotes (Dialog, Action, State, Ready)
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

-- Face details: brows, eyes with a highlight, cheeks; all thin blocks on the head front (z = -0.6).
local function face(m, o)
	local z = -0.6
	for _, s in { -1, 1 } do
		if o.eyes ~= false then
			C(m, "Head", "Eye", V(0.17, 0.22, 0.05), V(0.22 * s, 0.08, z), o.eyeColor or DARK, { smooth = true })
			C(m, "Head", "EyeShine", V(0.06, 0.06, 0.03), V(0.22 * s + 0.04, 0.14, z - 0.03), Color3.new(1, 1, 1), { smooth = true })
		end
		if o.brow then
			C(m, "Head", "Brow", V(0.3, 0.09, 0.06), V(0.23 * s, 0.3, z - 0.01), o.brow, { smooth = true, rot = R(0, 0, (o.browTilt or 6) * s) })
		end
		if o.cheek then
			C(m, "Head", "Cheek", V(0.18, 0.1, 0.03), V(0.36 * s, -0.08, z), o.cheek, { smooth = true, tr = 0.25 })
		end
	end
	if o.nose then
		C(m, "Head", "Nose", V(0.16, 0.18, 0.12), V(0, -0.04, z - 0.04), o.nose, { smooth = true })
	end
	if o.mouth ~= false then
		C(m, "Head", "Mouth", V(0.3, 0.06, 0.04), V(0, -0.27, z), o.mouth or rgb(120, 50, 45), { smooth = true })
	end
	local decal = m.Head:FindFirstChildOfClass("Decal")
	if decal then decal:Destroy() end
end
local METAL, WOOD, DWOOD, LEATHER = Enum.Material.Metal, rgb(140, 95, 55), rgb(95, 62, 35), rgb(110, 70, 40)
local GOLD = rgb(255, 200, 60)

do -- Igloo: Old Nuka, ice fisher (fur parka, mittens, rod with reel and bobber, fish, bucket)
	local parka, parkaD, fur, furD = rgb(48, 104, 168), rgb(34, 78, 130), rgb(248, 243, 232), rgb(214, 204, 186)
	local skin = rgb(214, 160, 120)
	local m = makeRig({ skin = skin, torso = parka, legs = rgb(92, 66, 48) })
	face(m, { brow = rgb(240, 240, 245), browTilt = -8, cheek = rgb(235, 110, 100), nose = rgb(200, 140, 105), mouth = false })
	-- hood with fur ruff all round the face
	C(m, "Head", "HoodTop", V(1.6, 0.42, 1.5), V(0, 0.77, 0.08), parka)
	C(m, "Head", "HoodBack", V(1.6, 1.5, 0.36), V(0, 0.08, 0.74), parka)
	C(m, "Head", "HoodTip", V(0.9, 0.35, 0.6), V(0, 0.95, 0.45), parkaD)
	for _, s in { -1, 1 } do
		C(m, "Head", "HoodSide", V(0.3, 1.5, 1.45), V(0.75 * s, 0.08, 0.05), parka)
		C(m, "Head", "RuffSide", V(0.3, 1.45, 0.32), V(0.66 * s, 0.04, -0.62), fur)
		C(m, "Head", "RuffTuft", V(0.22, 0.3, 0.22), V(0.78 * s, 0.55, -0.6), furD, { rot = R(0, 0, 30 * s) })
	end
	C(m, "Head", "RuffTop", V(1.6, 0.32, 0.32), V(0, 0.66, -0.62), fur)
	C(m, "Head", "RuffChin", V(1.6, 0.3, 0.32), V(0, -0.66, -0.62), fur)
	-- white moustache + short beard
	C(m, "Head", "Moustache", V(0.6, 0.14, 0.12), V(0, -0.2, -0.64), rgb(236, 236, 240))
	C(m, "Head", "Beard", V(0.85, 0.32, 0.14), V(0, -0.42, -0.62), rgb(228, 228, 234))
	-- parka body: hem, front zip with toggles, pocket, belt with pouch, stripe band
	C(m, "UpperTorso", "FurHem", V(2.15, 0.32, 1.18), V(0, -0.88, 0), fur)
	C(m, "UpperTorso", "Band", V(2.08, 0.2, 1.1), V(0, -0.55, 0), rgb(200, 60, 50), { smooth = true })
	C(m, "UpperTorso", "BandDots", V(2.1, 0.08, 1.12), V(0, -0.55, 0), rgb(255, 210, 80), { smooth = true })
	C(m, "UpperTorso", "Zip", V(0.12, 1.5, 0.06), V(0, 0.05, -0.53), fur, { smooth = true })
	for i = 0, 2 do
		C(m, "UpperTorso", "Toggle", V(0.36, 0.1, 0.1), V(0, 0.55 - i * 0.42, -0.57), DWOOD, { smooth = true })
	end
	C(m, "UpperTorso", "Pocket", V(0.55, 0.42, 0.08), V(0.55, -0.2, -0.54), parkaD, { smooth = true })
	C(m, "LowerTorso", "Belt", V(2.05, 0.26, 1.08), V(0, 0.08, 0), LEATHER, { smooth = true })
	C(m, "LowerTorso", "Buckle", V(0.3, 0.24, 0.06), V(0, 0.08, -0.56), rgb(190, 190, 200), { mat = METAL })
	C(m, "LowerTorso", "Pouch", V(0.5, 0.5, 0.4), V(-0.85, -0.1, -0.2), LEATHER)
	C(m, "UpperTorso", "Shoulders", V(2.1, 0.25, 1.12), V(0, 0.75, 0), fur)
	for _, side in { "Left", "Right" } do
		C(m, side .. "UpperArm", "Sleeve", V(1.08, 1.15, 1.08), V(0, 0, 0), parka)
		C(m, side .. "LowerArm", "Cuff", V(1.16, 0.34, 1.16), V(0, -0.38, 0), fur)
		C(m, side .. "Hand", "Mitten", V(1.05, 0.55, 1.08), V(0, -0.05, 0), rgb(200, 60, 50))
		C(m, side .. "Hand", "Thumb", V(0.3, 0.35, 0.35), V(0, 0.05, -0.6), rgb(200, 60, 50))
		C(m, side .. "LowerLeg", "Legging", V(1.04, 0.9, 1.04), V(0, 0.1, 0), furD)
		C(m, side .. "Foot", "Boot", V(1.08, 0.62, 1.22), V(0, 0.12, -0.08), rgb(96, 64, 42))
		C(m, side .. "Foot", "BootFur", V(1.14, 0.26, 1.26), V(0, 0.5, -0.06), fur)
		C(m, side .. "Foot", "Sole", V(1.1, 0.12, 1.24), V(0, -0.12, -0.08), rgb(50, 36, 28), { smooth = true })
	end
	-- fishing rod: handle, cork grip, reel, rod, line, bobber, fish
	local rot = R(-25, 0, 0)
	C(m, "RightHand", "Grip", V(0.24, 0.9, 0.24), V(0, 0.1, -0.35), rgb(190, 150, 100), { rot = rot })
	C(m, "RightHand", "Reel", V(0.42, 0.42, 0.2), V(0.22, 0.25, -0.4), rgb(180, 185, 195), { mat = METAL, shape = Enum.PartType.Cylinder, rot = rot })
	C(m, "RightHand", "Rod", V(0.14, 4.2, 0.14), V(0, 2.3, -1.3), WOOD, { rot = rot, smooth = true })
	C(m, "RightHand", "RodTip", V(0.08, 0.8, 0.08), V(0, 4.55, -2.35), rgb(200, 60, 50), { rot = rot, smooth = true })
	C(m, "RightHand", "Line", V(0.04, 2.6, 0.04), V(0, 3.6, -2.6), rgb(230, 230, 230), { smooth = true })
	C(m, "RightHand", "Bobber", V(0.3, 0.3, 0.3), V(0, 2.3, -2.6), rgb(230, 60, 50), { shape = Enum.PartType.Ball, smooth = true })
	C(m, "RightHand", "Fish", V(0.32, 0.55, 0.85), V(0, 1.75, -2.6), rgb(150, 192, 214), { smooth = true })
	C(m, "RightHand", "FishTail", V(0.1, 0.45, 0.35), V(0, 1.75, -2.1), rgb(110, 160, 190), { smooth = true })
	C(m, "RightHand", "FishBelly", V(0.34, 0.2, 0.7), V(0, 1.55, -2.6), rgb(232, 240, 245), { smooth = true })
	-- bucket by the left boot
	C(m, "LeftFoot", "Bucket", V(0.9, 0.95, 0.9), V(-1.2, 0.35, -0.2), rgb(120, 125, 135), { mat = METAL, shape = Enum.PartType.Cylinder, rot = R(0, 0, 90) })
	C(m, "LeftFoot", "BucketIce", V(0.8, 0.12, 0.8), V(-1.2, 0.84, -0.2), rgb(190, 235, 255), { smooth = true, tr = 0.2 })
	nameplate(m, "Old Nuka", "Ice Fisher", rgb(127, 208, 255))
	place(m, I.IglooInterior, V(630, -399.76, 4566), V(630, 0, 4534))
end

do -- Castle: Sir Gareth, ghost knight (translucent glowing armour, shield, sword, tabard, cape)
	local ghost, steel, steelD, cape = rgb(170, 235, 255), rgb(196, 220, 236), rgb(140, 172, 196), rgb(90, 150, 210)
	local GT, AT = 0.45, 0.25 -- ghost body / armour transparency
	local m = makeRig({ skin = ghost, torso = steel, legs = steel })
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
			p.Material, p.Transparency = Enum.Material.SmoothPlastic, GT
		end
	end
	local decal = m.Head:FindFirstChildOfClass("Decal")
	if decal then decal:Destroy() end
	local A = { tr = AT, mat = Enum.Material.SmoothPlastic }
	local function glow(o) o = o or {}; o.mat = Enum.Material.Neon; return o end
	-- great helm: dome, crest ridge, visor with two glowing eye slits and breaths
	C(m, "Head", "Helm", V(1.36, 1.38, 1.36), V(0, 0.05, 0), steel, A)
	C(m, "Head", "HelmBand", V(1.4, 0.18, 1.4), V(0, -0.15, 0), steelD, { tr = AT })
	C(m, "Head", "Ridge", V(0.16, 0.28, 1.42), V(0, 0.8, 0), GOLD, { tr = 0.15 })
	C(m, "Head", "VisorPlate", V(1.2, 0.5, 0.12), V(0, 0.12, -0.7), steelD, { tr = AT })
	for _, s in { -1, 1 } do
		C(m, "Head", "EyeSlit", V(0.38, 0.08, 0.05), V(0.25 * s, 0.14, -0.77), rgb(140, 250, 255), glow())
	end
	for i = -1, 1 do
		C(m, "Head", "Breath", V(0.06, 0.24, 0.05), V(i * 0.18, -0.25, -0.71), steelD, { tr = AT })
	end
	C(m, "Head", "Plume", V(0.22, 1.0, 1.1), V(0, 1.3, 0.35), rgb(120, 240, 255), glow({ tr = 0.3, rot = R(-25, 0, 0) }))
	C(m, "Head", "PlumeTip", V(0.18, 0.7, 0.6), V(0, 1.0, 1.0), rgb(90, 210, 255), glow({ tr = 0.4, rot = R(-55, 0, 0) }))
	-- breastplate, gorget, belt, tabard with crest, faulds
	C(m, "UpperTorso", "Breastplate", V(2.08, 1.62, 1.14), V(0, 0.05, 0), steel, A)
	C(m, "UpperTorso", "Gorget", V(1.3, 0.3, 1.2), V(0, 0.92, 0), steelD, { tr = AT })
	C(m, "UpperTorso", "Tabard", V(1.1, 1.5, 0.06), V(0, -0.1, -0.6), rgb(70, 110, 190), { tr = 0.3 })
	C(m, "UpperTorso", "TabardTrim", V(1.16, 0.1, 0.07), V(0, 0.62, -0.61), GOLD, { tr = 0.2 })
	C(m, "UpperTorso", "Crest", V(0.55, 0.65, 0.05), V(0, 0.1, -0.64), GOLD, { tr = 0.15, mat = Enum.Material.SmoothPlastic })
	C(m, "UpperTorso", "CrestGem", V(0.18, 0.18, 0.05), V(0, 0.15, -0.67), rgb(120, 240, 255), glow())
	C(m, "LowerTorso", "Belt", V(2.06, 0.24, 1.1), V(0, 0.12, 0), LEATHER, { tr = 0.25 })
	C(m, "LowerTorso", "Buckle", V(0.3, 0.26, 0.06), V(0, 0.12, -0.57), GOLD, { tr = 0.15 })
	C(m, "LowerTorso", "Faulds", V(2.1, 0.7, 1.12), V(0, -0.3, 0), steelD, { tr = AT })
	C(m, "LowerTorso", "TabardSkirt", V(1.1, 1.2, 0.06), V(0, -0.6, -0.6), rgb(70, 110, 190), { tr = 0.3 })
	C(m, "UpperTorso", "Cape", V(2.1, 3.6, 0.14), V(0, -1.15, 0.64), cape, { tr = 0.4, rot = R(8, 0, 0) })
	C(m, "UpperTorso", "CapeClasp", V(2.2, 0.22, 0.2), V(0, 0.72, 0.56), GOLD, { tr = 0.2 })
	for _, side in { "Left", "Right" } do
		C(m, side .. "UpperArm", "Pauldron", V(1.3, 0.55, 1.3), V(0, 0.45, 0), steel, A)
		C(m, side .. "UpperArm", "PauldronRim", V(1.34, 0.12, 1.34), V(0, 0.18, 0), GOLD, { tr = 0.2 })
		C(m, side .. "LowerArm", "Vambrace", V(1.08, 0.9, 1.08), V(0, -0.05, 0), steel, A)
		C(m, side .. "Hand", "Gauntlet", V(1.06, 0.4, 1.1), V(0, 0, 0), steelD, { tr = AT })
		C(m, side .. "UpperLeg", "Cuisse", V(1.06, 1.0, 1.06), V(0, 0.05, 0), steel, A)
		C(m, side .. "LowerLeg", "Poleyn", V(1.1, 0.35, 1.12), V(0, 0.5, -0.02), GOLD, { tr = 0.2 })
		C(m, side .. "LowerLeg", "Greave", V(1.06, 0.9, 1.06), V(0, -0.15, 0), steel, A)
		C(m, side .. "Foot", "Sabaton", V(1.08, 0.42, 1.2), V(0, 0.05, -0.08), steelD, { tr = AT })
	end
	-- sword: glowing blade, gold crossguard, grip and pommel
	local sr = R(-15, 0, 0)
	C(m, "RightHand", "Grip", V(0.2, 0.7, 0.2), V(0, 0.05, -0.3), LEATHER, { rot = sr })
	C(m, "RightHand", "Pommel", V(0.3, 0.3, 0.3), V(0, -0.35, -0.2), GOLD, { shape = Enum.PartType.Ball, rot = sr })
	C(m, "RightHand", "Guard", V(0.26, 0.2, 1.3), V(0, 0.45, -0.42), GOLD, { tr = 0.1, rot = sr })
	C(m, "RightHand", "Blade", V(0.14, 3.8, 0.45), V(0, 2.4, -0.92), rgb(200, 250, 255), glow({ tr = 0.25, rot = sr }))
	C(m, "RightHand", "Fuller", V(0.16, 3.2, 0.1), V(0, 2.3, -0.9), rgb(120, 220, 255), glow({ tr = 0.1, rot = sr }))
	-- shield on the left forearm
	C(m, "LeftLowerArm", "Shield", V(0.2, 2.0, 1.6), V(-0.65, -0.1, -0.1), steel, { tr = AT, mat = Enum.Material.SmoothPlastic })
	C(m, "LeftLowerArm", "ShieldRim", V(0.24, 2.1, 1.7), V(-0.62, -0.1, -0.1), GOLD, { tr = 0.35 })
	C(m, "LeftLowerArm", "ShieldField", V(0.06, 1.6, 1.25), V(-0.77, -0.1, -0.1), rgb(70, 110, 190), { tr = 0.2 })
	C(m, "LeftLowerArm", "ShieldCross", V(0.07, 1.3, 0.22), V(-0.8, -0.05, -0.1), GOLD, { tr = 0.1 })
	C(m, "LeftLowerArm", "ShieldCrossH", V(0.07, 0.22, 0.95), V(-0.8, 0.15, -0.1), GOLD, { tr = 0.1 })
	-- ghost wisps trailing below the body
	C(m, "LowerTorso", "Wisp", V(1.4, 0.6, 0.9), V(0, -2.9, 0.3), rgb(150, 235, 255), glow({ tr = 0.75 }))
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Parent = rgb(140, 235, 255), 0.6, 10, m.UpperTorso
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

do -- Cabin: Bram, lumberjack (plaid shirt, rolled sleeves, suspenders, beanie, big beard, axe)
	local red, redD, jeans, jeansD = rgb(196, 44, 38), rgb(140, 26, 24), rgb(52, 84, 146), rgb(38, 62, 112)
	local skin = rgb(234, 184, 146)
	local m = makeRig({ skin = skin, torso = red, arms = red, legs = jeans })
	face(m, { brow = rgb(110, 62, 30), browTilt = -4, cheek = rgb(230, 120, 100), nose = rgb(214, 160, 124), mouth = false })
	-- plaid: dark bands + thin yellow lines
	for i = -1, 1 do C(m, "UpperTorso", "Plaid", V(2.0, 0.16, 1.06), V(0, i * 0.5, 0), redD, { smooth = true }) end
	for _, x in { -0.45, 0.45 } do C(m, "UpperTorso", "PlaidV", V(0.16, 1.74, 1.06), V(x, 0, 0), redD, { smooth = true }) end
	C(m, "UpperTorso", "PlaidLine", V(2.02, 0.05, 1.08), V(0, 0.25, 0), rgb(240, 200, 80), { smooth = true })
	C(m, "UpperTorso", "Collar", V(1.2, 0.25, 0.3), V(0, 0.78, -0.42), redD)
	for i = 0, 2 do C(m, "UpperTorso", "Button", V(0.12, 0.12, 0.05), V(0, 0.4 - i * 0.4, -0.55), rgb(240, 230, 210), { smooth = true }) end
	for _, s in { -1, 1 } do
		C(m, "UpperTorso", "Strap", V(0.24, 1.76, 1.1), V(0.55 * s, 0, 0), jeansD, { smooth = true })
		C(m, "UpperTorso", "StrapClip", V(0.3, 0.2, 0.08), V(0.55 * s, 0.55, -0.57), rgb(200, 200, 210), { mat = METAL })
	end
	C(m, "UpperTorso", "ChestPocket", V(0.5, 0.45, 0.07), V(-0.45, 0.35, -0.55), redD, { smooth = true })
	C(m, "UpperTorso", "Pencil", V(0.08, 0.5, 0.08), V(-0.55, 0.55, -0.6), rgb(240, 190, 50), { smooth = true })
	-- beanie with fold and pompom, ears of hair
	C(m, "Head", "Beanie", V(1.3, 0.58, 1.3), V(0, 0.56, 0.02), rgb(232, 122, 40))
	C(m, "Head", "BeanieFold", V(1.36, 0.28, 1.36), V(0, 0.3, 0.02), rgb(198, 92, 28))
	C(m, "Head", "Pompom", V(0.45, 0.45, 0.45), V(0, 0.98, 0.02), rgb(248, 242, 232), { shape = Enum.PartType.Ball })
	C(m, "Head", "HairBack", V(1.25, 0.5, 0.3), V(0, 0.05, 0.5), rgb(110, 62, 30))
	-- big beard in layers + moustache
	C(m, "Head", "Beard", V(1.26, 0.6, 0.36), V(0, -0.38, -0.5), rgb(124, 72, 36))
	C(m, "Head", "BeardLow", V(1.0, 0.5, 0.32), V(0, -0.82, -0.48), rgb(124, 72, 36))
	C(m, "Head", "BeardTip", V(0.6, 0.3, 0.28), V(0, -1.1, -0.45), rgb(110, 62, 30))
	for _, s in { -1, 1 } do C(m, "Head", "Sideburn", V(0.2, 0.6, 0.6), V(0.6 * s, -0.05, -0.2), rgb(124, 72, 36)) end
	C(m, "Head", "Moustache", V(0.85, 0.2, 0.14), V(0, -0.14, -0.64), rgb(104, 58, 28))
	-- jeans details, belt, boots, gloves, rolled cuffs
	C(m, "LowerTorso", "Belt", V(2.05, 0.3, 1.06), V(0, 0.1, 0), rgb(80, 50, 30))
	C(m, "LowerTorso", "Buckle", V(0.32, 0.26, 0.06), V(0, 0.1, -0.55), rgb(200, 170, 80), { mat = METAL })
	C(m, "LowerTorso", "Tape", V(0.45, 0.45, 0.45), V(0.95, -0.2, -0.1), rgb(230, 200, 60), { shape = Enum.PartType.Cylinder, rot = R(0, 90, 0) })
	for _, side in { "Left", "Right" } do
		C(m, side .. "LowerArm", "RolledCuff", V(1.08, 0.3, 1.08), V(0, 0.4, 0), redD)
		C(m, side .. "LowerArm", "Forearm", V(1.02, 0.75, 1.02), V(0, -0.12, 0), skin)
		C(m, side .. "Hand", "Glove", V(1.04, 0.42, 1.08), V(0, 0, 0), rgb(150, 110, 60))
		C(m, side .. "LowerLeg", "JeanCuff", V(1.06, 0.25, 1.06), V(0, -0.45, 0), jeansD)
		C(m, side .. "Foot", "Boot", V(1.08, 0.7, 1.24), V(0, 0.15, -0.1), rgb(92, 56, 30))
		C(m, side .. "Foot", "Laces", V(0.3, 0.45, 0.06), V(0, 0.3, -0.73), rgb(230, 200, 140), { smooth = true })
		C(m, side .. "Foot", "Sole", V(1.12, 0.14, 1.28), V(0, -0.12, -0.1), rgb(45, 32, 24), { smooth = true })
	end
	-- double-bit axe
	local ar = R(-20, 0, 0)
	C(m, "RightHand", "Handle", V(0.22, 3.6, 0.22), V(0, 1.25, -0.48), WOOD, { rot = ar })
	C(m, "RightHand", "HandleWrap", V(0.26, 0.6, 0.26), V(0, 0.05, -0.05), rgb(60, 40, 30), { rot = ar })
	C(m, "RightHand", "AxeHead", V(0.2, 0.7, 0.55), V(0, 2.85, -1.15), rgb(110, 112, 120), { mat = METAL, rot = ar })
	C(m, "RightHand", "Bit", V(0.12, 1.1, 0.45), V(0, 2.95, -1.6), rgb(200, 205, 215), { mat = METAL, rot = ar })
	C(m, "RightHand", "Edge", V(0.08, 1.2, 0.12), V(0, 3.0, -1.85), rgb(235, 238, 245), { mat = METAL, rot = ar })
	C(m, "RightHand", "BitBack", V(0.12, 0.8, 0.35), V(0, 2.75, -0.65), rgb(200, 205, 215), { mat = METAL, rot = ar })
	nameplate(m, "Bram", "Lumberjack", rgb(127, 228, 108))
	place(m, I.CabinInterior, V(1320.25, -398.15, 3656.975), V(1313, 0, 3643.2))
end

do -- Pyramid: Dr. Amira, archaeologist (pith helmet, ponytail, glasses, scarf, satchel, map, brush)
	local khaki, khakiD, sand = rgb(208, 184, 128), rgb(170, 146, 96), rgb(236, 222, 182)
	local skin, hair = rgb(160, 110, 75), rgb(40, 26, 20)
	local m = makeRig({ skin = skin, torso = khaki, arms = khaki, legs = rgb(124, 94, 62) })
	face(m, { brow = hair, browTilt = 4, cheek = rgb(190, 110, 90), mouth = rgb(150, 70, 60) })
	-- glasses over the eyes
	for _, s in { -1, 1 } do
		C(m, "Head", "Lens", V(0.32, 0.3, 0.04), V(0.22 * s, 0.08, -0.64), rgb(200, 230, 240), { smooth = true, tr = 0.55 })
		C(m, "Head", "Rim", V(0.36, 0.06, 0.05), V(0.22 * s, 0.25, -0.64), DARK, { smooth = true })
	end
	C(m, "Head", "Bridge", V(0.14, 0.05, 0.05), V(0, 0.15, -0.65), DARK, { smooth = true })
	-- pith helmet
	C(m, "Head", "HelmetBrim", V(2.0, 0.14, 2.0), V(0, 0.55, 0), sand)
	C(m, "Head", "HelmetTop", V(1.34, 0.55, 1.34), V(0, 0.86, 0), sand)
	C(m, "Head", "HelmetCrown", V(0.9, 0.22, 0.9), V(0, 1.2, 0), sand)
	C(m, "Head", "HelmetBand", V(1.36, 0.16, 1.36), V(0, 0.66, 0), rgb(124, 82, 46), { smooth = true })
	C(m, "Head", "HelmetPin", V(0.16, 0.16, 0.06), V(0, 0.66, -0.7), GOLD, { mat = METAL })
	-- hair: bangs, back, ponytail
	C(m, "Head", "HairBack", V(1.25, 1.0, 0.4), V(0, -0.05, 0.5), hair)
	for _, s in { -1, 1 } do C(m, "Head", "HairSide", V(0.2, 0.8, 0.9), V(0.6 * s, 0.05, 0.1), hair) end
	C(m, "Head", "Ponytail", V(0.38, 1.1, 0.38), V(0, -0.55, 0.85), hair, { rot = R(20, 0, 0) })
	C(m, "Head", "HairTie", V(0.42, 0.14, 0.42), V(0, 0.0, 0.72), rgb(200, 60, 50), { rot = R(20, 0, 0) })
	-- shirt: open collar, red scarf, pockets with flaps, rolled sleeves
	C(m, "UpperTorso", "Scarf", V(1.3, 0.3, 1.1), V(0, 0.75, 0), rgb(196, 58, 48))
	C(m, "UpperTorso", "ScarfKnot", V(0.35, 0.5, 0.15), V(0.2, 0.45, -0.57), rgb(176, 44, 36), { rot = R(0, 0, 15) })
	for _, s in { -1, 1 } do
		C(m, "UpperTorso", "Pocket", V(0.5, 0.45, 0.07), V(0.5 * s, 0.2, -0.54), khakiD, { smooth = true })
		C(m, "UpperTorso", "Flap", V(0.54, 0.14, 0.09), V(0.5 * s, 0.43, -0.55), khakiD)
		C(m, "UpperTorso", "FlapButton", V(0.08, 0.08, 0.05), V(0.5 * s, 0.4, -0.6), rgb(90, 60, 35), { smooth = true })
	end
	C(m, "UpperTorso", "Placket", V(0.12, 1.3, 0.06), V(0, -0.1, -0.53), khakiD, { smooth = true })
	-- satchel strap across the chest, satchel on the hip with buckle flap
	C(m, "UpperTorso", "Strap", V(0.22, 2.4, 1.12), V(0, 0, 0), rgb(110, 70, 40), { rot = R(0, 0, 40), smooth = true })
	C(m, "LowerTorso", "Satchel", V(0.5, 0.9, 1.0), V(1.22, -0.25, 0), rgb(134, 88, 46))
	C(m, "LowerTorso", "SatchelFlap", V(0.54, 0.45, 1.04), V(1.22, 0.05, 0), rgb(110, 70, 40))
	C(m, "LowerTorso", "SatchelBuckle", V(0.1, 0.18, 0.18), V(1.5, -0.05, 0), GOLD, { mat = METAL })
	C(m, "LowerTorso", "Belt", V(2.05, 0.3, 1.06), V(0, 0.1, 0), rgb(92, 62, 36))
	C(m, "LowerTorso", "Buckle", V(0.3, 0.24, 0.06), V(0, 0.1, -0.55), GOLD, { mat = METAL })
	C(m, "LowerTorso", "Canteen", V(0.5, 0.5, 0.25), V(-1.05, -0.15, -0.1), rgb(90, 110, 80), { shape = Enum.PartType.Cylinder, rot = R(0, 90, 0) })
	for _, side in { "Left", "Right" } do
		C(m, side .. "LowerArm", "RolledCuff", V(1.08, 0.28, 1.08), V(0, 0.4, 0), khakiD)
		C(m, side .. "LowerArm", "Forearm", V(1.02, 0.75, 1.02), V(0, -0.12, 0), skin)
		C(m, side .. "LowerLeg", "Puttee", V(1.06, 0.8, 1.06), V(0, -0.2, 0), sand)
		C(m, side .. "Foot", "Boot", V(1.06, 0.66, 1.22), V(0, 0.12, -0.08), rgb(88, 58, 36))
		C(m, side .. "Foot", "Sole", V(1.1, 0.12, 1.26), V(0, -0.12, -0.08), rgb(45, 32, 24), { smooth = true })
	end
	-- map in the left hand (parchment with a red route), brush in the right
	C(m, "LeftHand", "Map", V(0.06, 1.1, 1.4), V(0, 0.35, -0.55), rgb(240, 224, 176), { smooth = true, rot = R(-20, 0, 0) })
	C(m, "LeftHand", "MapRoute", V(0.07, 0.5, 0.08), V(0.01, 0.4, -0.65), rgb(200, 60, 50), { smooth = true, rot = R(-20, 0, 35) })
	C(m, "LeftHand", "MapX", V(0.07, 0.2, 0.2), V(0.01, 0.6, -0.9), rgb(200, 60, 50), { smooth = true, rot = R(-20, 0, 45) })
	C(m, "LeftHand", "MapRoll", V(0.2, 1.12, 0.2), V(0, 0.35, 0.15), rgb(220, 200, 150), { rot = R(-20, 0, 0) })
	C(m, "RightHand", "BrushHandle", V(0.14, 1.0, 0.14), V(0, 0.35, -0.35), WOOD, { rot = R(-30, 0, 0) })
	C(m, "RightHand", "BrushFerrule", V(0.2, 0.18, 0.2), V(0, 0.88, -0.66), rgb(200, 170, 80), { mat = METAL, rot = R(-30, 0, 0) })
	C(m, "RightHand", "Bristles", V(0.26, 0.35, 0.18), V(0, 1.1, -0.8), rgb(230, 210, 170), { rot = R(-30, 0, 0) })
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
