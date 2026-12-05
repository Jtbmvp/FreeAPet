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
	b.Name, b.Adornee, b.Size = "Nameplate", m.Head, UDim2.fromOffset(240, 50)
	b.StudsOffsetWorldSpace, b.MaxDistance, b.LightInfluence = V(0, 2.6, 0), 60, 0
	b.Parent = m.Head
	local function line(text, y, h, color, thick)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Position, t.Size = UDim2.fromScale(0.06, y), UDim2.new(0.88, 0, h, 0)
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

do -- Igloo: Mr. Frost, snowman fisher (v2 2026-12-05: smooth ellipsoid snow, mound base, ice hole, held rod, wooden bucket)
	local room = I.IglooInterior
	local old = room:FindFirstChild("QuestNpc")
	if old then old:Destroy() end
	local base = CFrame.new(630, -400, 4569.5) -- front = -Z (faces the entrance); behind the grey pelt rug
	local m = Instance.new("Model")
	m.Name = "QuestNpc"
	m:SetAttribute("NpcSource", "Snowman")
	m:SetAttribute("IdleSway", 1) -- NpcQuestServer sways the root, bobs RodRoot and Bobber
	m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local function anchor(name, cf)
		local p = Instance.new("Part")
		p.Name, p.Size, p.Transparency = name, V(0.2, 0.2, 0.2), 1
		p.Anchored, p.CanCollide, p.CanQuery, p.CFrame = true, false, false, base * cf
		p.Parent = m
		return p
	end
	local root = anchor("HumanoidRootPart", CFrame.new())
	root.Size = V(2, 0.2, 2)
	m.PrimaryPart = root
	local SNOW, MOUND, COAL = rgb(247, 250, 255), rgb(238, 245, 255), rgb(34, 34, 40)
	local RED, CREAM, HAT = rgb(212, 44, 52), rgb(255, 240, 214), rgb(32, 32, 40)
	local STICK, WOOD, WOOD2 = rgb(112, 74, 46), rgb(176, 118, 66), rgb(128, 82, 44)
	local B, CY, BL = Enum.PartType.Ball, Enum.PartType.Cylinder, Enum.PartType.Block
	-- to: part to weld to (nil = anchored, static)
	local function P(name, shape, size, cf, color, to, mat)
		local p = Instance.new("Part")
		p.Name, p.Shape, p.Size, p.CFrame, p.Color = name, shape, size, base * cf, color
		p.Material = mat or Enum.Material.SmoothPlastic
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.CanCollide, p.CanQuery, p.CastShadow = false, false, true
		p.Anchored = to == nil
		p.Parent = m
		if to then
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1, w.Parent = to, p, p
		end
		return p
	end
	local function E(name, size, cf, color, to, mat) -- ellipsoid
		local p = P(name, BL, size, cf, color, to, mat)
		local sm = Instance.new("SpecialMesh")
		sm.MeshType, sm.Parent = Enum.MeshType.Sphere, p
		return p
	end
	local function S(name, a, b, d, color, to) -- stick from a to b (local positions)
		return P(name, CY, V((b - a).Magnitude, d, d), CFrame.lookAt((a + b) / 2, b) * R(0, 90, 0), color, to)
	end
	local Z90 = R(0, 0, 90)

	-- static ground: snow mound blending into the floor, ice-fishing hole, bucket
	E("Mound", V(7.6, 1.5, 7.2), CFrame.new(0, 0, 0.2), MOUND)
	for _, l in { { -2.9, 1.9, 1.8 }, { 2.6, 2.3, 1.5 }, { -1.4, -3.0, 1.3 }, { 3.2, -0.6, 1.2 } } do
		E("MoundLump", V(l[3] * 1.3, l[3] * 0.45, l[3]), CFrame.new(l[1], 0, l[2]) * R(0, l[1] * 20, 0), MOUND)
	end
	local hole = CFrame.new(4.4, 0, -2.6)
	P("HoleWater", CY, V(0.1, 2.0, 2.0), hole * CFrame.new(0, 0.03, 0) * Z90, rgb(46, 120, 178))
	P("HoleDeep", CY, V(0.1, 1.3, 1.3), hole * CFrame.new(0, 0.05, 0) * Z90, rgb(24, 78, 140))
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2
		E("HoleRim", V(0.9, 0.42, 0.62), hole * R(0, math.deg(a), 0) * CFrame.new(1.15, 0.05, 0) * R(0, 90, 0), MOUND)
	end
	local bob = P("Bobber", B, V(0.34, 0.34, 0.34), hole * CFrame.new(0.15, 0.12, 0.1), RED)
	P("BobberCap", B, V(0.2, 0.2, 0.2), hole * CFrame.new(0.15, 0.3, 0.1), Color3.new(1, 1, 1), bob)
	local bobAtt = Instance.new("Attachment")
	bobAtt.Name, bobAtt.Position, bobAtt.Parent = "LineEnd", V(0, 0.22, 0), bob

	local bk = CFrame.new(-3.1, 0.85, -1.7) * R(0, 20, 0)
	P("Bucket", CY, V(1.25, 1.45, 1.45), bk * Z90, WOOD)
	P("BucketBand", CY, V(0.14, 1.5, 1.5), bk * CFrame.new(0, 0.38, 0) * Z90, WOOD2)
	P("BucketBand", CY, V(0.14, 1.5, 1.5), bk * CFrame.new(0, -0.38, 0) * Z90, WOOD2)
	P("BucketWater", CY, V(0.06, 1.3, 1.3), bk * CFrame.new(0, 0.5, 0) * Z90, rgb(120, 190, 235))
	for _, f in { { -0.25, 0.1, -18, rgb(110, 172, 226) }, { 0.28, -0.15, 22, rgb(250, 160, 80) } } do
		local fc = bk * CFrame.new(f[1], 0.85, f[2]) * R(0, 0, f[3])
		E("BucketFish", V(0.32, 0.8, 0.42), fc, f[4])
		P("FishTail", BL, V(0.06, 0.3, 0.45), fc * CFrame.new(0, 0.5, 0) * R(30, 0, 0), f[4])
		P("FishTail", BL, V(0.06, 0.3, 0.45), fc * CFrame.new(0, 0.5, 0) * R(-30, 0, 0), f[4])
	end

	-- body (welded to root, sways)
	E("BottomBall", V(4.8, 4.3, 4.8), CFrame.new(0, 2.55, 0), SNOW, root)
	E("MiddleBall", V(3.6, 3.3, 3.6), CFrame.new(0, 5.75, 0), SNOW, root)
	E("SnowHead", V(2.8, 2.7, 2.8), CFrame.new(0, 8.3, 0), SNOW, root).CanQuery = true
	local col = P("Collider", BL, V(4, 9, 4), CFrame.new(0, 4.5, 0), SNOW, root)
	col.Transparency, col.CanCollide, col.CanQuery = 1, true, true
	for _, x in { -0.48, 0.48 } do
		E("Eye", V(0.34, 0.42, 0.2), CFrame.new(x, 8.62, -1.26) * R(0, -x * 40, 0), COAL, root)
		P("EyeShine", B, V(0.11, 0.11, 0.11), CFrame.new(x + 0.06, 8.72, -1.37), Color3.new(1, 1, 1), root, Enum.Material.Neon)
		local cheek = E("Cheek", V(0.5, 0.3, 0.1), CFrame.new(x * 1.8, 8.1, -1.08) * R(0, -x * 72, 0), rgb(255, 150, 165), root)
		cheek.Transparency = 0.15
	end
	local nose = P("Nose", BL, V(0.4, 1.2, 0.4), CFrame.new(0, 8.25, -1.7) * R(-82, 0, 0), rgb(255, 128, 34), root)
	local cone = Instance.new("SpecialMesh")
	cone.MeshType, cone.MeshId, cone.Scale = Enum.MeshType.FileMesh, "rbxassetid://1033714", V(0.26, 1.4, 0.26)
	cone.Parent = nose
	for i = -2, 2 do
		local x = i * 0.24
		local y = 7.78 + (i * i) * 0.045
		local z = -1.4 * math.sqrt(math.max(0, 1 - (x / 1.4) ^ 2 - ((y - 8.3) / 1.35) ^ 2)) + 0.02
		P("Smile", B, V(0.17, 0.17, 0.17), CFrame.new(x, y, z), COAL, root)
	end
	for _, y in { 6.5, 5.8, 5.1 } do
		local z = -1.8 * math.sqrt(1 - ((y - 5.75) / 1.65) ^ 2) + 0.02
		E("Button", V(0.34, 0.34, 0.18), CFrame.new(0, y, z), COAL, root)
	end

	-- knitted scarf: ring + stripes, knot, hanging tail with fringe
	P("Scarf", CY, V(0.62, 2.45, 2.45), CFrame.new(0, 7.22, 0) * Z90, RED, root, Enum.Material.Fabric)
	for _, dy in { -0.16, 0.16 } do
		P("ScarfStripe", CY, V(0.08, 2.48, 2.48), CFrame.new(0, 7.22 + dy, 0) * Z90, CREAM, root, Enum.Material.Fabric)
	end
	E("ScarfKnot", V(0.6, 0.55, 0.45), CFrame.new(-0.55, 7.15, -1.12), RED, root, Enum.Material.Fabric)
	local t1a, t1b, t2b = V(-0.62, 7.0, -1.28), V(-0.7, 6.2, -1.72), V(-0.78, 5.35, -1.82)
	local seg1 = CFrame.lookAt((t1a + t1b) / 2, t1b) * R(90, 0, 0)
	local seg2 = CFrame.lookAt((t1b + t2b) / 2, t2b) * R(90, 0, 0)
	P("ScarfTail", BL, V(0.58, (t1b - t1a).Magnitude + 0.1, 0.16), seg1, RED, root, Enum.Material.Fabric)
	P("ScarfTail", BL, V(0.58, (t2b - t1b).Magnitude + 0.1, 0.16), seg2, RED, root, Enum.Material.Fabric)
	P("ScarfTailStripe", BL, V(0.6, 0.1, 0.18), seg2 * CFrame.new(0, 0.05, 0), CREAM, root, Enum.Material.Fabric)
	for i = -1.5, 1.5 do
		P("ScarfFringe", BL, V(0.08, 0.32, 0.08), seg2 * CFrame.new(i * 0.15, -0.55, 0), CREAM, root, Enum.Material.Fabric)
	end

	-- top hat, slightly tilted, red band + holly
	local hat = CFrame.new(0.1, 9.45, 0) * R(-4, 0, -7)
	P("HatBrim", CY, V(0.16, 3.0, 3.0), hat * Z90, HAT, root)
	P("Head", CY, V(1.75, 1.9, 1.9), hat * CFrame.new(0, 0.95, 0) * Z90, HAT, root) -- crown: nameplate + quest marker anchor
	P("HatBand", CY, V(0.34, 1.94, 1.94), hat * CFrame.new(0, 0.3, 0) * Z90, RED, root)
	for i, o in { V(0.5, 0.36, -0.82), V(0.68, 0.42, -0.7), V(0.58, 0.22, -0.78) } do
		P("HollyBerry", B, V(0.17, 0.17, 0.17), hat * CFrame.new(o + V(0, 0, -0.05)), rgb(230, 30, 40), root)
	end
	P("HollyLeaf", BL, V(0.42, 0.06, 0.2), hat * CFrame.new(0.28, 0.32, -0.88) * R(10, 30, 20), rgb(40, 140, 64), root)
	P("HollyLeaf", BL, V(0.42, 0.06, 0.2), hat * CFrame.new(0.88, 0.38, -0.5) * R(-10, 60, -20), rgb(40, 140, 64), root)

	-- stick arms: left waving, right holding the rod
	local lsh, lend = V(-1.5, 6.3, -0.1), V(-3.25, 7.55, -0.35)
	S("ArmL", lsh, lend, 0.2, STICK, root)
	S("TwigL", lend, lend + V(-0.35, 0.55, 0), 0.12, STICK, root)
	S("TwigL", lend, lend + V(-0.62, 0.05, -0.05), 0.12, STICK, root)
	local lmid = lsh:Lerp(lend, 0.62)
	S("TwigL", lmid, lmid + V(0.05, 0.55, -0.05), 0.11, STICK, root)
	local hand = V(3.0, 5.55, -1.35)
	S("ArmR", V(1.5, 6.2, -0.25), hand, 0.2, STICK, root)

	local rodRoot = anchor("RodRoot", CFrame.new(hand))
	local tip = V(4.55, 8.3, -2.75)
	local dir = (tip - hand).Unit
	local butt = hand - dir * 0.75
	S("Rod", butt, tip, 0.11, rgb(92, 60, 36), rodRoot)
	S("RodTip", tip - dir * 1.2, tip, 0.07, rgb(230, 70, 60), rodRoot)
	S("RodGrip", butt, hand + dir * 0.45, 0.24, rgb(214, 170, 116), rodRoot)
	local reelC = hand + dir * 0.75 + V(0, 0, 0.18)
	P("Reel", CY, V(0.16, 0.42, 0.42), CFrame.lookAt(reelC, reelC + V(1, 0, 0)) * R(0, 90, 0), rgb(190, 196, 206), rodRoot, Enum.Material.Metal)
	-- twig fingers wrapped around the grip (welded to the rod so they bob with it)
	S("TwigR", hand, hand + V(0.05, -0.32, -0.28), 0.12, STICK, rodRoot)
	S("TwigR", hand, hand + V(0.32, 0.05, -0.28), 0.12, STICK, rodRoot)
	local tipAtt = Instance.new("Attachment")
	tipAtt.Name, tipAtt.Parent = "LineStart", rodRoot
	tipAtt.WorldPosition = (base * CFrame.new(tip)).Position
	local beam = Instance.new("Beam")
	beam.Name, beam.Attachment0, beam.Attachment1 = "Line", tipAtt, bobAtt
	beam.Width0, beam.Width1, beam.FaceCamera, beam.Segments = 0.045, 0.045, true, 1
	beam.Color, beam.LightInfluence, beam.Transparency = ColorSequence.new(Color3.fromRGB(245, 245, 245)), 0, NumberSequence.new(0.1)
	beam.Parent = rodRoot

	m.Head.CanQuery = true
	nameplate(m, "Mr. Frost", "Snowman Fisher", rgb(127, 208, 255))
	m.Head.Nameplate.StudsOffsetWorldSpace = V(0, 2.6, 0)
	m.Head.Nameplate.AlwaysOnTop = true -- the hat crown would otherwise clip the text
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
