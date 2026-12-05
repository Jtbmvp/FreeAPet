--!nonstrict
-- BuildNpcQuests (MIDAS, 2026-11-29; NPCs updated 2026-12-05). Run once in Studio Edit (command bar / MCP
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

-------------------------------------------------------------------- NPCs
local I = workspace.Map.Interiors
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
local METAL = Enum.Material.Metal

-- 2026-12-05: Castle/Cabin/Pyramid use the owner's own NPC models (R6, made in Studio),
-- not built here. adopt() keeps an existing QuestNpc; if it is missing it restores the
-- owner's model from ServerStorage.NpcBackup_20261205.<Name>_UserOriginalPlacement and
-- moves it to the quest spot. The old built R15 rigs live in that backup folder too
-- (<Name>_OurOldQuestNpc). The igloo NPC is now a snowman (Mr. Frost), built below.
local BACKUP = game:GetService("ServerStorage"):FindFirstChild("NpcBackup_20261205")
local function feetY(m)
	local y = math.huge
	for _, n in { "Left Leg", "Right Leg", "LeftFoot", "RightFoot" } do
		local p = m:FindFirstChild(n)
		if p then y = math.min(y, p.Position.Y - p.Size.Y / 2) end
	end
	return y
end
local function adopt(room, userName, title, accent, pos, lookAt)
	local m = room:FindFirstChild("QuestNpc")
	if m and m:GetAttribute("NpcSource") == "UserModel" then
		return m
	end
	local src = BACKUP and BACKUP:FindFirstChild(userName .. "_UserOriginalPlacement")
	if not src then
		warn(`[BuildNpcQuests] owner model {userName} not found; leaving {room.Name}.QuestNpc as is`)
		return m
	end
	if m then m:Destroy() end
	m = src:Clone()
	m.Name = "QuestNpc"
	m:SetAttribute("NpcSource", "UserModel")
	m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	m:PivotTo(CFrame.lookAt(pos, V(lookAt.X, pos.Y, lookAt.Z)))
	m:PivotTo(m:GetPivot() + V(0, pos.Y - feetY(m), 0))
	m.HumanoidRootPart.Anchored = true
	local h = m:FindFirstChildOfClass("Humanoid")
	h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	local np = m.Head:FindFirstChild("Nameplate")
	if np then np:Destroy() end
	nameplate(m, userName, title, accent)
	m.Parent = room
	return m
end

do -- Igloo: Mr. Frost, snowman fisher (3 snowballs, coal face, carrot, scarf, top hat, stick arms, rod, bucket)
	local room = I.IglooInterior
	local old = room:FindFirstChild("QuestNpc")
	if old then old:Destroy() end
	local base = CFrame.new(630, -399.76, 4566) -- front = -Z (faces the entrance)
	local m = Instance.new("Model")
	m.Name = "QuestNpc"
	m:SetAttribute("NpcSource", "Snowman")
	m:SetAttribute("IdleSway", 1) -- NpcQuestServer bobs/sways the anchored root
	m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local root = Instance.new("Part")
	root.Name, root.Size, root.Transparency = "HumanoidRootPart", V(2, 0.2, 2), 1
	root.Anchored, root.CanCollide, root.CFrame = true, false, base
	root.Parent = m
	m.PrimaryPart = root
	local SNOW, COAL = rgb(244, 248, 255), rgb(30, 30, 34)
	local RED, CREAM, HAT = rgb(214, 48, 52), rgb(255, 236, 200), rgb(38, 36, 44)
	local SAND, FABRIC = Enum.Material.Sand, Enum.Material.Fabric
	local B, CY, BL = Enum.PartType.Ball, Enum.PartType.Cylinder, Enum.PartType.Block
	local function P(name, shape, size, cf, color, mat)
		local p = Instance.new("Part")
		p.Name, p.Shape, p.Size, p.CFrame, p.Color = name, shape, size, base * cf, color
		p.Material = mat or Enum.Material.SmoothPlastic
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Anchored, p.CanCollide, p.CanQuery = false, false, false
		p.Parent = m
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1, w.Parent = root, p, p
		return p
	end
	local Z90 = R(0, 0, 90)
	P("BottomBall", B, V(4.6, 4.6, 4.6), CFrame.new(0, 2.1, 0), SNOW, SAND)
	P("MiddleBall", B, V(3.4, 3.4, 3.4), CFrame.new(0, 5.0, 0), SNOW, SAND)
	P("SnowHead", B, V(2.6, 2.6, 2.6), CFrame.new(0, 7.4, 0), SNOW, SAND).CanQuery = true
	local col = P("Collider", BL, V(4, 8, 4), CFrame.new(0, 4, 0), SNOW)
	col.Transparency, col.CanCollide, col.CanQuery = 1, true, true
	P("Drift", CY, V(0.6, 5.6, 5.6), CFrame.new(0, 0.3, 0) * Z90, rgb(232, 240, 252), SAND)
	for _, x in { -0.5, 0.5 } do
		P("Eye", B, V(0.38, 0.38, 0.38), CFrame.new(x, 7.75, -1.18), COAL)
		P("EyeShine", B, V(0.12, 0.12, 0.12), CFrame.new(x + 0.07, 7.84, -1.34), Color3.new(1, 1, 1), Enum.Material.Neon)
	end
	local nose = P("Nose", BL, V(0.4, 1.3, 0.4), CFrame.new(0, 7.2, -1.75) * R(-90, 0, 0), rgb(255, 128, 30))
	local cone = Instance.new("SpecialMesh")
	cone.MeshType, cone.MeshId, cone.Scale = Enum.MeshType.FileMesh, "rbxassetid://1033714", V(0.28, 1.6, 0.28)
	cone.Parent = nose
	for _, ang in { -40, -20, 0, 20, 40 } do
		local r = math.rad(ang)
		P("Smile", B, V(0.2, 0.2, 0.2), CFrame.new(math.sin(r) * 0.75, 6.88 + math.abs(math.sin(r)) * 0.25, -1.22 + math.abs(math.sin(r)) * 0.15), COAL)
	end
	P("Button", B, V(0.36, 0.36, 0.36), CFrame.new(0, 5.6, -1.62), COAL)
	P("Button", B, V(0.36, 0.36, 0.36), CFrame.new(0, 4.9, -1.7), COAL)
	P("Button", B, V(0.36, 0.36, 0.36), CFrame.new(0, 4.2, -1.62), COAL)
	P("Button", B, V(0.4, 0.4, 0.4), CFrame.new(0, 3.0, -2.2), COAL)
	P("Scarf", CY, V(0.6, 2.9, 2.9), CFrame.new(0, 6.35, 0) * Z90, RED, FABRIC)
	P("ScarfStripe", CY, V(0.14, 2.95, 2.95), CFrame.new(0, 6.35, 0) * Z90, CREAM, FABRIC)
	local tail = R(-12, 0, -8)
	P("ScarfTail", BL, V(0.7, 1.8, 0.25), CFrame.new(1.3, 5.4, -1.4) * tail, RED, FABRIC)
	P("ScarfTailStripe", BL, V(0.72, 0.14, 0.27), CFrame.new(1.36, 4.85, -1.28) * tail, CREAM, FABRIC)
	P("ScarfFringe", BL, V(0.72, 0.2, 0.27), CFrame.new(1.42, 4.5, -1.21) * tail, CREAM, FABRIC)
	P("HatBrim", CY, V(0.2, 2.9, 2.9), CFrame.new(0, 8.55, 0) * Z90, HAT)
	P("Head", CY, V(1.7, 1.9, 1.9), CFrame.new(0, 9.5, 0) * Z90, HAT) -- hat crown: nameplate + quest marker anchor
	P("HatBand", CY, V(0.32, 1.95, 1.95), CFrame.new(0, 8.85, 0) * Z90, rgb(70, 140, 220))
	P("HatHolly", B, V(0.3, 0.3, 0.3), CFrame.new(0.55, 8.95, -0.75), RED)
	P("HatLeaf", BL, V(0.45, 0.08, 0.22), CFrame.new(0.3, 8.95, -0.88) * R(0, 25, 15), rgb(40, 140, 60))
	local STICK, WOODM = rgb(105, 70, 42), Enum.Material.Wood
	P("ArmL", CY, V(2.6, 0.22, 0.22), CFrame.new(-2.6, 5.6, 0) * R(0, 0, -25), STICK, WOODM)
	P("TwigL", CY, V(0.7, 0.14, 0.14), CFrame.new(-3.6, 6.25, 0) * R(0, 0, -70), STICK, WOODM)
	P("ArmR", CY, V(2.4, 0.22, 0.22), CFrame.new(2.4, 5.3, -0.5) * R(0, 30, 15), STICK, WOODM)
	P("TwigR", CY, V(0.6, 0.14, 0.14), CFrame.new(3.3, 5.85, -0.9) * R(0, 30, 60), STICK, WOODM)
	local hand = CFrame.new(3.45, 5.0, -1.05)
	P("RodGrip", CY, V(0.9, 0.3, 0.3), hand * R(0, 0, 70), rgb(60, 40, 30), FABRIC)
	P("Rod", CY, V(5.2, 0.12, 0.12), hand * R(-35, 0, 0) * CFrame.new(0, 2.6, 0) * Z90, rgb(150, 105, 60), WOODM)
	P("Reel", CY, V(0.2, 0.45, 0.45), hand * CFrame.new(-0.15, 0.5, 0), rgb(180, 180, 190), METAL)
	local tip = (hand * R(-35, 0, 0) * CFrame.new(0, 5.2, 0)).Position
	P("Line", BL, V(0.04, 3.2, 0.04), CFrame.new(tip.X, tip.Y - 1.6, tip.Z), rgb(230, 230, 230))
	P("Bobber", B, V(0.35, 0.35, 0.35), CFrame.new(tip.X, tip.Y - 3.2, tip.Z), RED)
	P("Fish", B, V(0.8, 0.45, 0.3), CFrame.new(tip.X, tip.Y - 3.7, tip.Z) * R(0, 0, 80), rgb(120, 180, 230))
	P("Bucket", CY, V(1.1, 1.2, 1.2), CFrame.new(-2.6, 0.55, -1.3) * Z90, rgb(120, 130, 145), METAL)
	P("BucketIce", CY, V(0.1, 1.05, 1.05), CFrame.new(-2.6, 1.1, -1.3) * Z90, rgb(190, 230, 255), Enum.Material.Ice)
	m.Head.CanQuery = true
	nameplate(m, "Mr. Frost", "Snowman Fisher", rgb(127, 208, 255))
	m.Head.Nameplate.StudsOffsetWorldSpace = V(0, 2.1, 0)
	m.Parent = room
end

adopt(I.CastleInterior, "Sir Gareth", "Ghost Knight", rgb(160, 240, 255), V(-83.5, -399.445, 3551), V(-121, 0, 3551))
adopt(I.CabinInterior, "Bram", "Lumberjack", rgb(127, 228, 108), V(1320.25, -398.15, 3656.975), V(1313, 0, 3643.2))
adopt(I.PyramidInterior, "Dr. Amira", "Archaeologist", rgb(255, 210, 60), V(1378, -396.872, 4397.2), V(1378, 0, 4414.6))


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
