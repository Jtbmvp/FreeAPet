--!nonstrict
-- BuildMrFrost (2026-12-18). Run once in Studio Edit (command bar / MCP execute_luau). Idempotent.
-- Mr. Frost is the snow biome's villain: the snowman in the igloo who freezes pets into ice statues "to keep them
-- perfect forever" (owner decision 2026-12-18; replaced Isolde Hailstrom). No quest, no reward, no boss fight.
--   Map.Interiors.IglooInterior.QuestNpc      the villain snowman (toy style): icy-blue snow, ice shards, coal-shard
--                                             grin, glowing blue eyes, cracked top hat with icicles, tattered scarf,
--                                             claw twigs, frost mist + cold light. Anchored HumanoidRootPart at the
--                                             FLOOR (pivot = bottom, raycast) carries the body; anchored HeadRoot
--                                             carries the head + hat. MrFrostServer sways both from these poses.
--   Map.Interiors.IglooInterior.FrozenStatues pets frozen in translucent ice blocks (ServerStorage.PetsV3.Models)
--   Hearth fire / lights                      recoloured cold blue and dimmer (originals kept as Warm* attributes)
-- Scripts: MrFrostServer -> ServerScriptService, MrFrostClient -> StarterPlayerScripts.
local V = Vector3.new
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local function R(x, y, z) return CFrame.Angles(math.rad(x or 0), math.rad(y or 0), math.rad(z or 0)) end

local room = workspace.Map.Interiors.IglooInterior
local SCALE = 0.655 -- v5: ~15% bigger than v4 (0.57)
local SPOT = V(630, -390, 4566) -- floor point is found by raycast; front = -Z (faces the entrance)

local old = room:FindFirstChild("QuestNpc")
if old then old:Destroy() end
local oldStatues = room:FindFirstChild("FrozenStatues")
if oldStatues then oldStatues:Destroy() end

local function floorAt(p: Vector3, ignore): Vector3
	local rp = RaycastParams.new()
	rp.FilterType, rp.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, ignore or {}
	local hit = workspace:Raycast(V(p.X, -392, p.Z), V(0, -20, 0), rp)
	return if hit then hit.Position else V(p.X, -400, p.Z)
end

-------------------------------------------------------------------- the snowman
local base = CFrame.new(floorAt(SPOT, { room:FindFirstChild("Markers") }))
local m = Instance.new("Model")
m.Name = "QuestNpc"
m:SetAttribute("NpcSource", "SnowmanVillain")
m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

local SNOW, SNOW2 = rgb(214, 234, 250), rgb(196, 222, 244)
local ICE, ICE2 = rgb(150, 215, 255), rgb(205, 238, 255)
local COAL, HAT, SCARF = rgb(24, 24, 32), rgb(30, 34, 52), rgb(52, 44, 70)
local TWIG, GLOW = rgb(56, 40, 32), rgb(90, 200, 255)
local BL, CY = Enum.PartType.Block, Enum.PartType.Cylinder
local PLASTIC, GLASS, NEON = Enum.Material.Plastic, Enum.Material.Glass, Enum.Material.Neon

local function P(name, shape, size, cf, color, to, mat, tr)
	local p = Instance.new("Part")
	p.Name, p.Shape, p.Size, p.CFrame, p.Color = name, shape, size, base * cf, color
	p.Material, p.Transparency = mat or PLASTIC, tr or 0
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, true
	p.Anchored = to == nil
	p.Parent = m
	if to then
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1, w.Parent = to, p, p
	end
	return p
end
local function E(name, size, cf, color, to, mat, tr) -- ellipsoid
	local p = P(name, BL, size, cf, color, to, mat, tr)
	local sm = Instance.new("SpecialMesh")
	sm.MeshType, sm.Parent = Enum.MeshType.Sphere, p
	return p
end
-- block from a to b (local positions), d thick; twist = roll around its own axis
local function S(name, a, b, d, color, to, mat, tr, twist)
	local len = (b - a).Magnitude
	return P(name, BL, V(d, d, len), CFrame.lookAt((a + b) / 2, b) * R(0, 0, twist or 0), color, to, mat, tr)
end
-- jagged ice shard: crystal block + narrower tip, from `at` outwards along dir
local function shard(at, dir, len, w, to)
	dir = dir.Unit
	local mid = at + dir * len * 0.33
	S("IceShard", at - dir * 0.3, mid + dir * len * 0.33, w, ICE, to, GLASS, 0.15, 45)
	S("IceShardTip", mid + dir * len * 0.25, at + dir * len, w * 0.5, ICE2, to, GLASS, 0.1, 45)
end
local function onEllipsoid(c, r, dir) -- point on an ellipsoid surface along dir
	dir = dir.Unit
	local k = 1 / math.sqrt((dir.X / r.X) ^ 2 + (dir.Y / r.Y) ^ 2 + (dir.Z / r.Z) ^ 2)
	return c + dir * k
end

local root = P("HumanoidRootPart", BL, V(2, 0.2, 2), CFrame.new(), SNOW, nil, nil, 1) -- pivot = floor
root.CanCollide = false
m.PrimaryPart = root
local headRoot = P("HeadRoot", BL, V(0.4, 0.4, 0.4), CFrame.new(0, 6.6, 0), SNOW, nil, nil, 1) -- neck pivot
local col = P("Collider", BL, V(4, 9.5, 4), CFrame.new(0, 4.75, 0), SNOW, root, nil, 1)
col.CanCollide, col.CanQuery = true, true

-- static frost patch + jagged ice around his base
P("FrostPatch", CY, V(0.12, 8.5, 8.5), CFrame.new(0, 0.05, 0) * R(0, 0, 90), rgb(185, 225, 250), nil, Enum.Material.Ice, 0.2)
for i, a in { 20, 75, 140, 200, 250, 310 } do
	local d = CFrame.Angles(0, math.rad(a), 0).LookVector
	local p = d * (3 + (i % 2) * 0.6)
	local s = P("GroundShard", BL, V(0.7, 1.4 + (i % 3) * 0.5, 0.7), CFrame.new(p + V(0, 0.4, 0)) * R(20 * d.Z, a, -20 * d.X) * R(0, 45, 0), ICE, nil, GLASS, 0.15)
	s.CanCollide = false
end

-- body (sways with the root; the bottom touches the floor)
local bc, br = V(0, 2.1, 0), V(2.4, 2.15, 2.4)
local mc, mr = V(0, 5.3, 0), V(1.8, 1.65, 1.8)
E("BottomBall", br * 2, CFrame.new(bc), SNOW, root)
E("MiddleBall", mr * 2, CFrame.new(mc), SNOW, root)
E("SnowDrift", V(5.2, 0.9, 5.0), CFrame.new(0, 0.15, 0), SNOW2, root) -- flattened foot, hides any gap
for _, d in { V(-1, 0.3, 0.5), V(1, 0.5, 0.6), V(0.3, 0.2, 1), V(-0.6, 0.9, 0.8), V(1, -0.2, -0.2), V(-1, -0.3, -0.1), V(0.45, 0.6, -1) } do
	shard(onEllipsoid(bc, br, d) - d.Unit * 0.2, d + V(0, 0.35, 0), 1.6 + (d.Y + 1) * 0.5, 0.5, root)
end
for _, d in { V(-1, 0.6, 0.6), V(1, 0.7, 0.4), V(0, 0.5, 1), V(-0.8, 0.1, -0.4) } do
	shard(onEllipsoid(mc, mr, d) - d.Unit * 0.2, d + V(0, 0.4, 0), 1.3, 0.4, root)
end
for _, y in { 6.15, 5.45, 4.75 } do -- coal-shard buttons
	local p = onEllipsoid(mc, mr, V(0, y - mc.Y, -1)) + V(0, 0, 0.05)
	P("Button", BL, V(0.32, 0.32, 0.2), CFrame.new(p) * R(0, 0, 45), COAL, root)
end

-- tattered dark scarf: ring, knot, two ragged tails
P("Scarf", CY, V(0.6, 2.5, 2.5), CFrame.new(0, 6.65, 0) * R(0, 0, 90), SCARF, root, Enum.Material.Fabric)
E("ScarfKnot", V(0.6, 0.55, 0.45), CFrame.new(0.55, 6.55, -1.1), SCARF, root, Enum.Material.Fabric)
for i, tail in { { V(0.62, 6.4, -1.25), V(0.95, 4.9, -1.75), 0.55 }, { V(0.45, 6.35, -1.2), V(0.35, 5.3, -1.75), 0.45 } } do
	local seg = CFrame.lookAt((tail[1] + tail[2]) / 2, tail[2]) * R(90, 0, 0)
	local len = (tail[2] - tail[1]).Magnitude
	P("ScarfTail", BL, V(tail[3], len, 0.14), seg, SCARF, root, Enum.Material.Fabric)
	for j = 1, 3 do -- ragged ends of uneven length
		local x = (j - 2) * tail[3] / 3
		P("ScarfRag", BL, V(tail[3] / 3.4, 0.25 + ((i + j) % 3) * 0.2, 0.12), seg * CFrame.new(x, -len / 2 - 0.15, 0) * R(0, 0, (j - 2) * 8), SCARF, root, Enum.Material.Fabric)
	end
end

-- claw-like twig arms, raised forward
for _, side in { -1, 1 } do
	local sh = V(side * 1.55, 5.75, -0.1)
	local el = V(side * 2.75, 6.55, -0.7)
	local hand = V(side * 3.25, 6.35, -1.6)
	S("Arm", sh, el, 0.22, TWIG, root)
	S("Arm", el, hand, 0.2, TWIG, root)
	for k, c in { V(side * 0.15, 0.55, -0.6), V(side * 0.45, 0.05, -0.7), V(side * 0.05, -0.45, -0.65) } do
		local mid = hand + c * 0.6
		local tip = hand + c + V(0, -0.15, -0.25)
		S("Claw", hand, mid, 0.13, TWIG, root)
		S("Claw", mid, tip, 0.1, TWIG, root)
		P("ClawFrost", BL, V(0.12, 0.12, 0.12), CFrame.new(tip) * R(45, 45, 0), ICE2, root, GLASS, 0.1)
		if k == 2 then
			S("Twig", el, el + V(side * 0.4, 0.55, 0.1), 0.1, TWIG, root)
		end
	end
end

-- head (sways + tilts with HeadRoot)
local hc, hr = V(0, 7.85, 0), V(1.4, 1.35, 1.4)
local head = E("SnowHead", hr * 2, CFrame.new(hc), SNOW, headRoot)
head.CanQuery = true
for _, side in { -1, 1 } do
	local eye = onEllipsoid(hc, hr, V(side * 0.42, 0.22, -1)) + V(0, 0, 0.04)
	E("EyeSocket", V(0.5, 0.36, 0.14), CFrame.new(eye + V(0, 0, 0.03)) * R(0, -side * 22, side * 14), COAL, headRoot)
	E("Eye", V(0.34, 0.2, 0.1), CFrame.new(eye + V(0, 0, -0.03)) * R(0, -side * 22, side * 14), GLOW, headRoot, NEON)
	-- angry brow: inner end low
	P("Brow", BL, V(0.62, 0.14, 0.16), CFrame.new(eye + V(-side * 0.02, 0.3, -0.04)) * R(0, -side * 22, side * 22), COAL, headRoot)
end
-- icicle nose
local nb = onEllipsoid(hc, hr, V(0, -0.05, -1))
S("Nose", nb + V(0, 0, 0.3), nb + V(0, -0.08, -0.55), 0.3, ICE, headRoot, GLASS, 0.1, 45)
S("NoseTip", nb + V(0, -0.06, -0.4), nb + V(0, -0.14, -1.0), 0.15, ICE2, headRoot, GLASS, 0.05, 45)
-- sinister coal-shard grin, wide and up at the corners
for i = -3, 3 do
	local x = i * 0.27
	local y = -0.42 + (x * x) * 0.32
	local p = onEllipsoid(hc, hr, V(x, y, -1.15)) + V(0, 0, 0.03)
	P("Grin", BL, V(0.2, 0.26 + (i % 2) * 0.1, 0.14), CFrame.new(p) * R(0, -x * 30, (i % 2 == 0) and 28 or -28), COAL, headRoot)
end
-- cracked top hat, tilted, with icicles hanging from the brim
local hat = CFrame.new(-0.15, 9.0, 0.05) * R(-6, 0, 9)
P("HatBrim", CY, V(0.16, 3.0, 3.0), hat * R(0, 0, 90), HAT, headRoot)
P("Head", CY, V(1.85, 1.9, 1.9), hat * CFrame.new(0, 0.95, 0) * R(0, 0, 90), HAT, headRoot) -- crown (named Head)
P("HatBand", CY, V(0.3, 1.94, 1.94), hat * CFrame.new(0, 0.28, 0) * R(0, 0, 90), rgb(70, 140, 200), headRoot, Enum.Material.Ice)
for _, c in { { V(0.25, 0.5, -0.96), 30 }, { V(0.38, 1.05, -0.94), -40 }, { V(0.2, 1.5, -0.95), 25 } } do
	P("HatCrack", BL, V(0.06, 0.55, 0.06), hat * CFrame.new(c[1]) * R(0, 0, c[2]), GLOW, headRoot, NEON)
end
P("HatChip", BL, V(0.5, 0.35, 0.3), hat * CFrame.new(-0.55, 1.75, -0.75) * R(20, 30, 15), ICE2, headRoot, GLASS, 0.1)
for i, a in { 0, 50, 110, 170, 230, 290 } do
	local d = CFrame.Angles(0, math.rad(a), 0).LookVector
	local top = hat * CFrame.new(d * 1.35 + V(0, -0.05, 0))
	local len = 0.45 + (i % 3) * 0.25
	P("Icicle", BL, V(0.14, len, 0.14), top * CFrame.new(0, -len / 2, 0) * R(0, 45, 0), ICE2, headRoot, GLASS, 0.1)
end

-- frost mist, snow sparkles, cold light
local mistAt = Instance.new("Attachment")
mistAt.Name, mistAt.Position, mistAt.Parent = "Mist", V(0, 0.6, 0), root
local mist = Instance.new("ParticleEmitter")
mist.Name = "FrostMist"
mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
mist.Color = ColorSequence.new(rgb(200, 232, 255))
mist.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 2.6) })
mist.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.88), NumberSequenceKeypoint.new(1, 1) })
mist.Lifetime, mist.Rate, mist.Speed = NumberRange.new(3, 5), 2, NumberRange.new(0.4, 1)
mist.SpreadAngle, mist.Acceleration = Vector2.new(180, 12), V(0, 0.15, 0)
mist.RotSpeed, mist.Rotation, mist.LightEmission = NumberRange.new(-15, 15), NumberRange.new(0, 360), 0.2
mist.Parent = mistAt
local flakes = Instance.new("ParticleEmitter")
flakes.Name = "FrostSparkle"
flakes.Texture = "rbxasset://textures/particles/sparkles_main.dds"
flakes.Color = ColorSequence.new(rgb(170, 230, 255))
flakes.Size, flakes.Transparency = NumberSequence.new(0.25, 0), NumberSequence.new(0.2, 1)
flakes.Lifetime, flakes.Rate, flakes.Speed = NumberRange.new(1, 2), 3, NumberRange.new(0.3, 0.8)
flakes.SpreadAngle, flakes.LightEmission = Vector2.new(180, 180), 1
flakes.Parent = m.MiddleBall
local light = Instance.new("PointLight")
light.Name, light.Color, light.Brightness, light.Range, light.Shadows = "ColdLight", rgb(110, 180, 255), 1.4, 16, true
light.Parent = m.MiddleBall
local eyeLight = Instance.new("PointLight")
eyeLight.Name, eyeLight.Color, eyeLight.Brightness, eyeLight.Range = "EyeGlow", GLOW, 0.8, 5
eyeLight.Parent = head

m.Parent = room
m:ScaleTo(SCALE) -- scales around the pivot (root = floor), so he stays on the floor
-- re-ground exactly (floor under him, ignoring himself)
local f = floorAt(SPOT, { m, room:FindFirstChild("Markers") })
m:PivotTo(m:GetPivot() + V(0, f.Y - m:GetPivot().Y, 0))

-------------------------------------------------------------------- the lair
local statues = Instance.new("Folder")
statues.Name = "FrozenStatues"
local PETS = game:GetService("ServerStorage"):FindFirstChild("PetsV3")
PETS = PETS and PETS:FindFirstChild("Models")
local CENTER = V(630, -400, 4553)
for _, s in { { "Tusklet", V(637.5, 0, 4562.5), 2.4 }, { "SnowHorn", V(622, 0, 4563.5), 3.0 }, { "FrostClaw", V(641, 0, 4547), 2.8 } } do
	local src = PETS and PETS:FindFirstChild(s[1])
	local g = floorAt(s[2], { m })
	local face = CFrame.lookAt(g, V(CENTER.X, g.Y, CENTER.Z))
	local statue = Instance.new("Model")
	statue.Name = "Frozen" .. s[1]
	local w = s[3] + 0.9
	local pet
	if src then
		pet = src:Clone()
		for _, d in pet:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false
				d.Color = d.Color:Lerp(rgb(150, 205, 255), 0.45)
			elseif d:IsA("LuaSourceContainer") or d:IsA("Humanoid") or d:IsA("AnimationController") or d:IsA("Sound")
				or d:IsA("ParticleEmitter") or d:IsA("BillboardGui") or d:IsA("ProximityPrompt") or d:IsA("Light") then
				d:Destroy()
			end
		end
		if not pet.PrimaryPart then
			pet.PrimaryPart = pet:FindFirstChildWhichIsA("BasePart", true)
		end
		local _, size = pet:GetBoundingBox()
		pet:ScaleTo(pet:GetScale() * s[3] / math.max(size.Y, 0.1))
		pet:PivotTo(face) -- faces the room centre
		local cf2, size2 = pet:GetBoundingBox()
		local want = g + V(0, 0.5 + size2.Y / 2, 0) -- bbox centre: standing on the plinth, centred in the block
		pet:PivotTo(pet:GetPivot() + (want - cf2.Position))
		w = math.max(size2.X, size2.Z) + 0.9
		pet.Name = "Pet"
		pet.Parent = statue
	end
	local blockH = s[3] + 1.1
	local block = Instance.new("Part")
	block.Name, block.Size, block.CFrame = "IceBlock", V(w, blockH, w), face * CFrame.new(0, 0.4 + blockH / 2, 0)
	block.Material, block.Color, block.Transparency, block.Reflectance = GLASS, rgb(175, 222, 255), 0.55, 0.08
	block.Anchored, block.CanCollide, block.CanQuery, block.CastShadow = true, true, false, false
	block.Parent = statue
	local plinth = Instance.new("Part")
	plinth.Name, plinth.Size, plinth.CFrame = "SnowPlinth", V(w + 0.6, 0.5, w + 0.6), face * CFrame.new(0, 0.25, 0)
	plinth.Material, plinth.Color, plinth.Anchored, plinth.CanCollide = PLASTIC, SNOW2, true, true
	plinth.TopSurface = Enum.SurfaceType.Studs
	plinth.Parent = statue
	for i, c in { V(1, 1, 1), V(-1, 1, -1), V(-1, 1, 1) } do -- shards growing from the top corners
		local sp = Instance.new("Part")
		sp.Name, sp.Size = "IceSpike", V(0.4, 0.9 + i * 0.25, 0.4)
		sp.CFrame = face * CFrame.new(c.X * w / 2.4, 0.4 + blockH + 0.2, c.Z * w / 2.4) * R(c.Z * 18, 45, -c.X * 18)
		sp.Material, sp.Color, sp.Transparency = GLASS, ICE2, 0.15
		sp.Anchored, sp.CanCollide, sp.CanQuery = true, false, false
		sp.Parent = statue
	end
	statue.PrimaryPart = block
	statue.Parent = statues
end
statues.Parent = room

-- colder, darker lair: blue hearth flame, dim cold lights (originals kept as attributes)
for _, d in room:GetDescendants() do
	if d:IsA("Fire") then
		if d:GetAttribute("WarmColor") == nil then
			d:SetAttribute("WarmColor", d.Color)
			d:SetAttribute("WarmSecondary", d.SecondaryColor)
		end
		d.Color, d.SecondaryColor = rgb(80, 170, 255), rgb(200, 240, 255)
	elseif d:IsA("PointLight") and not d:IsDescendantOf(m) then
		if d:GetAttribute("WarmColor") == nil then
			d:SetAttribute("WarmColor", d.Color)
			d:SetAttribute("WarmBrightness", d.Brightness)
		end
		d.Color = d:GetAttribute("WarmColor"):Lerp(rgb(110, 170, 255), 0.85)
		d.Brightness = d:GetAttribute("WarmBrightness") * 0.6
	end
end
local COLD = { FlameCore = rgb(120, 200, 255), FlameMid = rgb(80, 160, 255), FlameLick = rgb(70, 140, 240), FlameTip = rgb(200, 240, 255) }
for _, d in (room:FindFirstChild("Hearth") or room):GetDescendants() do
	if d:IsA("BasePart") and COLD[d.Name] then
		if d:GetAttribute("WarmColor") == nil then
			d:SetAttribute("WarmColor", d.Color)
		end
		d.Color = COLD[d.Name]
	end
end
local items = workspace:FindFirstChild("NpcQuestItems")
local crystals = items and items:FindFirstChild("FrostCrystal")
if crystals then crystals:Destroy() end -- the old friendly quest's pickups
print("[BuildMrFrost] done")
