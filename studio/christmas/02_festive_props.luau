-- Christmas Update 2026 · step 2: giant tree, presents, snowmen, candy canes, wreaths, string lights, winter props, NPC accessories.
-- Everything new lives in Workspace.Map.ChristmasDecor (except the 2 Accessory objects on the shop NPCs).
-- All parts Anchored, CanTouch/CanQuery false, CanCollide false except tree trunk/lower tier and snowman bases.
-- Style: PetBattles toy-plastic with MaterialVariants ("Studs", "Universal", "Weld") matching the lobby map.
local CS = game:GetService("CollectionService")
local CHS = game:GetService("ChangeHistoryService")
local V6 = workspace.Map.Collision.NewMap_V6
local Lobby = V6.Lobby
local decor = workspace.Map:FindFirstChild("ChristmasDecor") or Instance.new("Folder")
decor.Name = "ChristmasDecor"
decor.Parent = workspace.Map

pcall(function() CHS:SetWaypoint("BeforeChristmasProps") end)

local C = Color3.fromRGB
local SNOW = C(246, 249, 253)
local SNOW_SHADE = C(214, 228, 244)
local RED, GOLD, WHITE = C(214, 40, 48), C(255, 196, 60), C(250, 250, 250)
local PINE, PINE2, PINE3 = C(36, 118, 68), C(46, 138, 80), C(28, 96, 56)
local WOOD, WOOD_D = C(110, 70, 45), C(88, 54, 34)
local COAL = C(35, 35, 40)
local BULBS = { C(255, 70, 70), C(255, 200, 70), C(80, 170, 255), C(255, 240, 210), C(255, 120, 200) }
local SOCKET_COL = C(26, 56, 36)

local count = 0
local function folder(name)
	local m = decor:FindFirstChild(name)
	if m then m:Destroy() end
	m = Instance.new("Model")
	m.Name = name
	m.Parent = decor
	return m
end
local function mk(parent, size, cf, color, o)
	o = o or {}
	local p = Instance.new("Part")
	p.Shape = o.shape or Enum.PartType.Block
	p.Anchored = true
	p.CanCollide = o.collide or false
	p.CanTouch, p.CanQuery = false, false
	p.CastShadow = o.shadow or false
	p.Material = o.mat or Enum.Material.Plastic
	p.MaterialVariant = o.mv or ""
	p.Reflectance = o.refl or 0
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Color = color
	p.Size, p.CFrame = size, cf
	if o.name then p.Name = o.name end
	p.Parent = parent
	count += 1
	return p
end
local function bulb(parent, pos, i, size, socketDir)
	local s = size or 0.55
	local b = mk(parent, Vector3.one * s, CFrame.new(pos), BULBS[(i - 1) % #BULBS + 1], { shape = Enum.PartType.Ball, mat = Enum.Material.Neon })
	local off = socketDir or Vector3.new(0, s * 0.45, 0)
	mk(parent, Vector3.new(s * 0.46, s * 0.42, s * 0.46), CFrame.new(pos + off), SOCKET_COL, { mv = "Weld" })
	return b
end
local function light(parent, pos, color, range, bright)
	local a = mk(parent, Vector3.one * 0.2, CFrame.new(pos), color, { mat = Enum.Material.Neon })
	a.Transparency = 1
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, range, bright, false
	l.Parent = a
	return a
end

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude
rp.FilterDescendantsInstances = { decor }
local function clear(pos, size)
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Exclude
	op.FilterDescendantsInstances = { decor }
	for _, p in ipairs(workspace:GetPartBoundsInBox(CFrame.new(pos + Vector3.new(0, size.Y / 2 + 1.2, 0)), size, op)) do
		if p.Transparency < 1 then return false end
	end
	return true
end
local function groundY(x, z)
	local hit = workspace:Raycast(Vector3.new(x, 60, z), Vector3.new(0, -120, 0), rp)
	return hit and hit.Position.Y or 0
end

---------------------------------------------------------------- giant Christmas tree (NE lawn, clear of paths/bases)
local TREE = Vector3.new(722, 0, 3521)
local tree = folder("GiantChristmasTree")
do
	local g = groundY(TREE.X, TREE.Z)
	local base = Vector3.new(TREE.X, g, TREE.Z)
	-- Stepped octagonal tree skirt (Studs outer + Universal inner + Weld gold rim)
	for _, ang in ipairs({ 0, 45 }) do
		local cf = CFrame.new(base + Vector3.new(0, 0.14, 0)) * CFrame.Angles(0, math.rad(ang), 0)
		mk(tree, Vector3.new(17.5, 0.28, 17.5), cf, RED, { mv = "Studs" })
		mk(tree, Vector3.new(15.2, 0.34, 15.2), cf * CFrame.new(0, 0.03, 0), WHITE, { mv = "Universal" })
		mk(tree, Vector3.new(12.2, 0.40, 12.2), cf * CFrame.new(0, 0.06, 0), RED, { mv = "Studs" })
	end
	-- Trunk + 4 flaring root buttresses
	mk(tree, Vector3.new(3.6, 6.6, 3.6), CFrame.new(base + Vector3.new(0, 3.3, 0)), WOOD, { mv = "Studs", collide = true, shadow = true })
	for k = 0, 3 do
		local ang = k * math.pi / 2 + math.pi / 4
		local rf = CFrame.new(base + Vector3.new(math.cos(ang) * 2.1, 1.1, math.sin(ang) * 2.1))
			* CFrame.Angles(0, -ang + math.pi / 2, 0) * CFrame.Angles(math.rad(28), 0, 0)
		mk(tree, Vector3.new(1.3, 2.8, 1.5), rf, WOOD_D, { mv = "Studs", shadow = true })
	end

	local y = 5.0
	local widths = { 25, 22, 19, 16, 13, 10, 7 }
	local bi = 0
	local orbCols = { RED, GOLD, C(90, 175, 255), C(255, 115, 185), C(240, 245, 255) }
	for i, w in ipairs(widths) do
		local baseYaw = (i % 2 == 0) and 45 or 0
		local rot = CFrame.Angles(0, math.rad(baseYaw), 0)
		local lowerH, upperH = 2.6, 2.4
		local lower = CFrame.new(base + Vector3.new(0, y + lowerH / 2, 0)) * rot
		-- 8-point silhouette: main square tier + slightly thinner 45-deg sub-bough + tapered upper tier
		mk(tree, Vector3.new(w, lowerH, w), lower, i % 2 == 0 and PINE2 or PINE, { mv = "Studs", shadow = true, collide = i == 1 })
		local subCF = lower * CFrame.Angles(0, math.rad(45), 0) * CFrame.new(0, -0.15, 0)
		local subH = lowerH - 0.35
		local subW = w * 0.85
		mk(tree, Vector3.new(subW, subH, subW), subCF,
			i % 2 == 0 and PINE3 or PINE2, { mv = "Studs", shadow = true })
		local sh = subW / 2
		for _, sx in ipairs({ -1, 1 }) do
			for _, sz in ipairs({ -1, 1 }) do
				local tipW = math.max(1.4, w * 0.16)
				mk(tree, Vector3.new(tipW, 0.34, tipW), subCF * CFrame.new(sx * (sh - tipW * 0.4), subH / 2 + 0.14, sz * (sh - tipW * 0.4)), SNOW, { mv = "Studs" })
			end
		end
		local uw = w * 0.72
		mk(tree, Vector3.new(uw, upperH, uw), lower * CFrame.new(0, lowerH / 2 + upperH / 2 - 0.05, 0),
			i % 2 == 0 and PINE or PINE2, { mv = "Studs", shadow = true })

		-- Scalloped studded snow patches along outer corners & mid edges (keeps green pine clearly visible!)
		local h = w / 2
		for _, sx in ipairs({ -1, 1 }) do
			for _, sz in ipairs({ -1, 1 }) do
				local patchW = math.max(1.8, w * 0.24)
				local cx, cz = sx * (h - patchW * 0.42), sz * (h - patchW * 0.42)
				mk(tree, Vector3.new(patchW, 0.42, patchW), lower * CFrame.new(cx, lowerH / 2 + 0.18, cz), SNOW, { mv = "Studs" })
				-- corner snow drip
				mk(tree, Vector3.new(0.65, 0.75, 0.65), lower * CFrame.new(sx * (h - 0.15), lowerH / 2 - 0.28, sz * (h - 0.15)), SNOW, { mv = "Studs" })
			end
		end
		for _, dir in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
			local edgeL = w * 0.36
			local sx, sz = (dir[1] == 0 and edgeL or w * 0.14), (dir[2] == 0 and edgeL or w * 0.14)
			mk(tree, Vector3.new(sx, 0.36, sz), lower * CFrame.new(dir[1] * (h - sx * 0.35), lowerH / 2 + 0.15, dir[2] * (h - sz * 0.35)), SNOW, { mv = "Studs" })
		end

		-- Ornaments with gold caps at corners + mid edges
		for k = 0, 7 do
			local a = k * math.pi / 4
			local local_
			if k % 2 == 1 then
				local_ = Vector3.new(math.sign(math.cos(a)) * h * 0.96, -lowerH / 2 - 0.25, math.sign(math.sin(a)) * h * 0.96)
			else
				local_ = Vector3.new(math.cos(a) * h * 1.0, -lowerH / 2 - 0.2, math.sin(a) * h * 1.0)
			end
			local bs = 1.08 + (7 - i) * 0.05
			local col = orbCols[(k + i) % #orbCols + 1]
			local orbCF = lower * CFrame.new(local_)
			mk(tree, Vector3.one * bs, orbCF, col, { shape = Enum.PartType.Ball, mat = Enum.Material.SmoothPlastic, refl = 0.22 })
			mk(tree, Vector3.new(bs * 0.36, bs * 0.24, bs * 0.36), orbCF * CFrame.new(0, bs * 0.52, 0), GOLD, { mv = "Weld" })
		end

		-- Gold bead garland + rim bulbs along the 4 edges
		local n = math.max(8, math.floor(w * 1.35))
		for k = 1, n do
			local t = (k - 0.5) / n * 4
			local side, f = math.floor(t), t - math.floor(t)
			local a, b
			if side == 0 then a, b = Vector3.new(-h, 0, -h), Vector3.new(h, 0, -h)
			elseif side == 1 then a, b = Vector3.new(h, 0, -h), Vector3.new(h, 0, h)
			elseif side == 2 then a, b = Vector3.new(h, 0, h), Vector3.new(-h, 0, h)
			else a, b = Vector3.new(-h, 0, h), Vector3.new(-h, 0, -h) end
			local sag = math.sin(f * math.pi) * 0.85
			local pnt = a:Lerp(b, f) * 1.03 + Vector3.new(0, lowerH / 2 - 0.35 - sag, 0)
			local wp = (lower * CFrame.new(pnt)).Position
			if k % 2 == 0 then
				bi += 1
				bulb(tree, wp, bi, 0.58, Vector3.new(0, 0.26, 0))
			else
				mk(tree, Vector3.one * 0.36, CFrame.new(wp), GOLD, { shape = Enum.PartType.Ball, mat = Enum.Material.SmoothPlastic, refl = 0.2 })
			end
		end
		y += lowerH + upperH - 0.25
	end

	-- Top cone + finial + 3D 8-ray golden star
	mk(tree, Vector3.new(3.8, 2.8, 3.8), CFrame.new(base + Vector3.new(0, y + 1.2, 0)), PINE, { mv = "Studs", shadow = true })
	mk(tree, Vector3.new(2.2, 1.8, 2.2), CFrame.new(base + Vector3.new(0, y + 3.2, 0)) * CFrame.Angles(0, math.rad(45), 0), PINE2, { mv = "Studs", shadow = true })
	mk(tree, Vector3.new(1.1, 1.1, 1.1), CFrame.new(base + Vector3.new(0, y + 4.3, 0)), GOLD, { mv = "Weld" })
	local starC = CFrame.new(base + Vector3.new(0, y + 6.1, 0))
	-- 3D Star: central glowing boss + vertical/horizontal tapered spikes + diagonal rays
	mk(tree, Vector3.one * 1.9, starC, GOLD, { shape = Enum.PartType.Ball, mat = Enum.Material.Neon })
	for _, yaw in ipairs({ 0, 90 }) do
		local f = starC * CFrame.Angles(0, math.rad(yaw), 0)
		mk(tree, Vector3.new(0.9, 5.2, 0.9), f, GOLD, { mat = Enum.Material.Neon })
		mk(tree, Vector3.new(4.8, 0.9, 0.9), f, GOLD, { mat = Enum.Material.Neon })
		mk(tree, Vector3.new(0.65, 3.6, 0.65), f * CFrame.Angles(0, 0, math.rad(45)), GOLD, { mat = Enum.Material.Neon })
		mk(tree, Vector3.new(3.6, 0.65, 0.65), f * CFrame.Angles(0, 0, math.rad(45)), GOLD, { mat = Enum.Material.Neon })
	end
	light(tree, starC.Position, C(255, 214, 140), 26, 2.2)
	light(tree, base + Vector3.new(0, 9, 0), C(255, 180, 110), 24, 1.4)
	light(tree, base + Vector3.new(0, 22, 0), C(255, 190, 120), 22, 1.1)
end
task.wait()

---------------------------------------------------------------- presents (Studs boxes + overhanging lids + Universal 3D bows)
local presents = folder("Presents")
local PCOL = {
	{ RED, GOLD }, { C(40, 140, 80), RED }, { C(70, 120, 230), WHITE }, { GOLD, RED },
	{ C(150, 80, 200), WHITE }, { WHITE, RED }, { C(255, 120, 170), WHITE }, { C(60, 190, 200), GOLD },
}
local pi_ = 0
local function present(pos, s, yaw, stacked)
	pi_ += 1
	local col = PCOL[(pi_ - 1) % #PCOL + 1]
	local m = Instance.new("Model")
	m.Name = "Present"
	local boxH = math.max(1.0, s.Y - 0.32)
	local lidH = 0.40
	local cf = CFrame.new(pos + Vector3.new(0, boxH / 2, 0)) * CFrame.Angles(0, math.rad(yaw), 0)
	-- Body + Overhanging Lid (Studs)
	mk(m, Vector3.new(s.X, boxH, s.Z), cf, col[1], { mv = "Studs", shadow = math.max(s.X, s.Z) > 2.2 })
	local lidCF = cf * CFrame.new(0, boxH / 2 - 0.08 + lidH / 2, 0)
	mk(m, Vector3.new(s.X + 0.28, lidH, s.Z + 0.28), lidCF, col[1], { mv = "Studs", shadow = true })
	-- Crossed Ribbon wraps (Universal) around body and lid without z-fighting
	local rw = math.clamp(math.min(s.X, s.Z) * 0.2, 0.32, 0.48)
	mk(m, Vector3.new(s.X + 0.08, boxH + 0.02, rw), cf, col[2], { mv = "Universal" })
	mk(m, Vector3.new(rw, boxH + 0.02, s.Z + 0.08), cf, col[2], { mv = "Universal" })
	mk(m, Vector3.new(s.X + 0.34, lidH + 0.08, rw + 0.04), lidCF, col[2], { mv = "Universal" })
	mk(m, Vector3.new(rw + 0.04, lidH + 0.08, s.Z + 0.34), lidCF, col[2], { mv = "Universal" })
	-- 3D Sculpted Bow on lid top
	local top = lidCF * CFrame.new(0, lidH / 2 + 0.04, 0)
	mk(m, Vector3.new(rw * 1.25, 0.34, rw * 1.25), top * CFrame.new(0, 0.15, 0), col[2], { mv = "Universal" })
	for k = 0, 3 do
		local a = k * math.pi / 2 + math.pi / 4
		local loopCF = top * CFrame.Angles(0, a, 0) * CFrame.new(0.42, 0.24, 0) * CFrame.Angles(0, 0, math.rad(26))
		mk(m, Vector3.new(0.76, 0.38, rw * 0.85), loopCF, col[2], { mv = "Universal" })
	end
	for _, sgn in ipairs({ -1, 1 }) do
		local tailCF = top * CFrame.Angles(0, math.rad(sgn * 25 + 45), 0) * CFrame.new(sgn * 0.52, 0.06, 0) * CFrame.Angles(0, 0, math.rad(-sgn * 12))
		mk(m, Vector3.new(0.75, 0.12, rw * 0.72), tailCF, col[2], { mv = "Universal" })
	end
	-- Gift tag on larger presents
	if math.min(s.X, s.Z) >= 2.0 then
		mk(m, Vector3.new(0.55, 0.06, 0.36), top * CFrame.new(0.45, 0.05, -0.45) * CFrame.Angles(0, math.rad(18), 0), C(250, 240, 215), { mv = "Universal" })
	end
	m.Parent = presents
	CS:AddTag(m, "BattleHideable")

	if stacked then
		local topY = pos.Y + boxH + lidH - 0.08
		present(Vector3.new(pos.X, topY, pos.Z), s * 0.58, yaw + 22, false)
	end
end
local rng = Random.new(2512)
do -- under the tree (10 presents, 2 stacked)
	local g = groundY(TREE.X, TREE.Z)
	for k = 0, 9 do
		local a = k / 10 * math.pi * 2 + 0.3
		local r = (k % 2 == 0) and 6.2 or 8.8
		local s = Vector3.new(rng:NextNumber(1.9, 3.0), rng:NextNumber(1.4, 2.5), rng:NextNumber(1.9, 3.0))
		present(Vector3.new(TREE.X + math.cos(a) * r, g + 0.32, TREE.Z + math.sin(a) * r), s, rng:NextNumber(0, 90), k == 1 or k == 6)
	end
end
-- scattered: next to shops, benches, spawn entrance, bases
local scatter = {
	Vector3.new(588, 0, 3525), Vector3.new(589.8, 0, 3527.8), Vector3.new(588, 0, 3575), Vector3.new(626, 0, 3640),
	Vector3.new(664, 0, 3640), Vector3.new(612, 0, 3497), Vector3.new(678, 0, 3604), Vector3.new(560, 0, 3540),
}
for idx, p in ipairs(scatter) do
	local s = Vector3.new(rng:NextNumber(1.6, 2.4), rng:NextNumber(1.3, 2.1), rng:NextNumber(1.6, 2.4))
	if clear(p, s + Vector3.new(0.6, 0, 0.6)) then
		present(Vector3.new(p.X, groundY(p.X, p.Z), p.Z), s, rng:NextNumber(0, 90), idx == 1)
	end
end
task.wait()

---------------------------------------------------------------- snowmen (expressive characters, Studs mounds/hats/scarves/arms)
local snowmen = folder("Snowmen")
local function twigArm(m, startCF, dirSign, armPose)
	-- Articulated 2-segment branch + 3 splayed twig fingers
	local sh = startCF * CFrame.Angles(0, math.rad(armPose.yaw or 0), math.rad(armPose.pitch or (dirSign * 22)))
	local uLen = 1.65
	mk(m, Vector3.new(uLen, 0.32, 0.32), sh * CFrame.new(dirSign * (uLen / 2 - 0.1), 0, 0), WOOD, { mv = "Studs", shadow = true })
	local elbow = sh * CFrame.new(dirSign * (uLen - 0.15), 0, 0) * CFrame.Angles(0, math.rad(armPose.eyaw or (dirSign * -15)), math.rad(armPose.epitch or (dirSign * 24)))
	local fLen = 1.55
	mk(m, Vector3.new(fLen, 0.25, 0.25), elbow * CFrame.new(dirSign * (fLen / 2 - 0.08), 0, 0), WOOD_D, { mv = "Studs", shadow = true })
	local hand = elbow * CFrame.new(dirSign * (fLen - 0.1), 0, 0)
	for _, ang in ipairs({ -32, 0, 32 }) do
		mk(m, Vector3.new(0.65, 0.15, 0.15), hand * CFrame.Angles(0, math.rad(ang * 0.4), math.rad(ang)), WOOD_D, { mv = "Studs" })
	end
	return hand
end

local function snowman(pos, faceTo, style)
	local m = Instance.new("Model")
	m.Name = "Snowman_" .. style.name
	local g = groundY(pos.X, pos.Z)
	local base = CFrame.lookAt(Vector3.new(pos.X, g, pos.Z), Vector3.new(faceTo.X, g, faceTo.Z))
	local function at(x, y, z) return base * CFrame.new(x, y, z) end

	-- Integrated stepped Studs snow mound base
	mk(m, Vector3.new(5.1, 0.44, 5.1), at(0, 0.22, 0), SNOW, { mv = "Studs", collide = true })
	mk(m, Vector3.new(4.8, 0.36, 4.8), at(0, 0.18, 0) * CFrame.Angles(0, math.rad(45), 0), SNOW_SHADE, { mv = "Studs" })
	for k = 0, 7 do
		local a = k * math.pi / 4 + 0.2
		local r = 2.02 + (k % 2) * 0.16
		local bw = 1.62 + (k % 3) * 0.24
		local bh = 0.58 + (k % 2) * 0.24
		mk(m, Vector3.new(bw, bh, bw * 0.92), at(math.cos(a) * r, bh / 2, math.sin(a) * r) * CFrame.Angles(0, a, 0),
			k % 2 == 0 and SNOW or SNOW_SHADE, { mv = "Studs" })
	end

	-- 3 smooth snowballs (organic curved body)
	mk(m, Vector3.one * 5.2, at(0, 2.5, 0), SNOW, { shape = Enum.PartType.Ball, collide = true, shadow = true })
	mk(m, Vector3.one * 3.9, at(0, 5.65, 0), SNOW, { shape = Enum.PartType.Ball, shadow = true })
	local headY, headR = 8.25, 1.475
	mk(m, Vector3.one * (headR * 2), at(0, headY, 0), SNOW, { shape = Enum.PartType.Ball, shadow = true })

	-- Expressive Face (facing -Z)
	for _, sgn in ipairs({ -1, 1 }) do
		-- Eyes + white eye-shine highlight
		local eyeCF = at(sgn * 0.48, headY + 0.34, -1.35) * CFrame.Angles(0, math.rad(-sgn * 16), 0)
		mk(m, Vector3.new(0.38, 0.44, 0.26), eyeCF, COAL, { mat = Enum.Material.SmoothPlastic, refl = 0.08 })
		mk(m, Vector3.new(0.13, 0.13, 0.12), eyeCF * CFrame.new(0.08, 0.11, -0.10), WHITE, { mat = Enum.Material.SmoothPlastic })
		-- Cheerful friendly eyebrows (arched up toward center)
		mk(m, Vector3.new(0.44, 0.13, 0.16), at(sgn * 0.50, headY + 0.76, -1.25) * CFrame.Angles(0, math.rad(-sgn * 15), math.rad(-sgn * 10)), COAL)
		-- Rosy cheeks
		mk(m, Vector3.new(0.38, 0.22, 0.18), at(sgn * 0.84, headY - 0.06, -1.16) * CFrame.Angles(0, math.rad(-sgn * 28), 0), C(255, 155, 170))
	end
	-- 3-segment tapered carrot nose
	mk(m, Vector3.new(0.46, 0.46, 0.46), at(0, headY, -1.52) * CFrame.Angles(math.rad(4), 0, 0), C(255, 130, 35))
	mk(m, Vector3.new(0.35, 0.35, 0.48), at(0, headY + 0.03, -1.92) * CFrame.Angles(math.rad(4), 0, 0), C(255, 144, 45))
	mk(m, Vector3.new(0.22, 0.22, 0.44), at(0, headY + 0.06, -2.30) * CFrame.Angles(math.rad(4), 0, 0), C(238, 108, 24))
	-- 5-pebble curved coal smile hugging head sphere
	for k = -2, 2 do
		local x = k * 0.27
		local y = (headY - 0.52) + (k * k) * 0.055
		local z = -math.sqrt(math.max(0.4, (headR - 0.04) ^ 2 - x ^ 2 - (y - headY) ^ 2))
		mk(m, Vector3.new(0.22, 0.22, 0.20), at(x, y, z) * CFrame.Angles(0, math.atan2(-x, -z), 0), COAL)
	end

	-- 3 coal belly buttons flush along torso sphere (center Y = 5.65, R = 1.95)
	for _, by in ipairs({ 6.28, 5.58, 4.88 }) do
		local bz = -math.sqrt(math.max(0.5, 1.93 ^ 2 - (by - 5.65) ^ 2))
		mk(m, Vector3.new(0.40, 0.40, 0.24), at(0, by, bz), COAL, { mat = Enum.Material.SmoothPlastic, refl = 0.06 })
	end

	-- Cozy layered scarf (Studs + Universal stripe trim + knot + 2 clear-of-torso tails + fringe)
	local sCol, sTrim = style.scarfCol, style.scarfTrim
	mk(m, Vector3.new(3.28, 0.56, 3.28), at(0, 7.04, 0), sCol, { mv = "Studs" })
	mk(m, Vector3.new(3.36, 0.22, 3.36), at(0, 7.04, 0), sTrim, { mv = "Universal" })
	-- Knot
	mk(m, Vector3.new(0.86, 0.72, 0.80), at(0.92, 6.92, -1.62) * CFrame.Angles(0, math.rad(-22), 0), sCol, { mv = "Studs" })
	-- Tail 1 (front-left, positioned clearly outside chest radius)
	local t1 = at(0.78, 6.06, -1.96) * CFrame.Angles(math.rad(-18), math.rad(-10), math.rad(10))
	mk(m, Vector3.new(0.66, 1.62, 0.26), t1, sCol, { mv = "Studs" })
	mk(m, Vector3.new(0.68, 0.24, 0.28), t1 * CFrame.new(0, -0.56, 0), sTrim, { mv = "Universal" })
	for _, fx in ipairs({ -0.20, 0, 0.20 }) do
		mk(m, Vector3.new(0.12, 0.24, 0.16), t1 * CFrame.new(fx, -0.88, 0), sTrim, { mv = "Universal" })
	end
	-- Tail 2 (outer shorter drape)
	local t2 = at(1.26, 6.26, -1.72) * CFrame.Angles(math.rad(-20), math.rad(-28), math.rad(22))
	mk(m, Vector3.new(0.56, 1.28, 0.24), t2, sCol, { mv = "Studs" })
	mk(m, Vector3.new(0.58, 0.20, 0.26), t2 * CFrame.new(0, -0.44, 0), sTrim, { mv = "Universal" })

	-- Articulated Branch Arms
	twigArm(m, at(-1.65, 6.15, 0), -1, style.leftArm)
	local rightHand = twigArm(m, at(1.65, 6.15, 0), 1, style.rightArm)

	-- Character-specific Hat & Extra Prop
	if style.hat == "tophat" or style.hat == "tiltedhat" then
		local hCF = at(0, headY + 1.32, 0)
		if style.hat == "tiltedhat" then
			hCF = at(-0.08, headY + 1.28, 0) * CFrame.Angles(math.rad(4), 0, math.rad(8))
		end
		local hatCol = style.hat == "tophat" and COAL or C(48, 52, 62)
		-- Octagonal Studs brim
		mk(m, Vector3.new(3.65, 0.26, 3.65), hCF, hatCol, { mv = "Studs", shadow = true })
		mk(m, Vector3.new(3.45, 0.22, 3.45), hCF * CFrame.Angles(0, math.rad(45), 0), hatCol, { mv = "Studs" })
		-- Crown + band + gold buckle
		mk(m, Vector3.new(2.35, 1.85, 2.35), hCF * CFrame.new(0, 1.02, 0), hatCol, { mv = "Studs", shadow = true })
		mk(m, Vector3.new(2.46, 0.42, 2.46), hCF * CFrame.new(0, 0.34, 0), style.bandCol, { mv = "Universal" })
		mk(m, Vector3.new(0.68, 0.56, 0.16), hCF * CFrame.new(0, 0.34, -1.24), GOLD, { mv = "Weld" })
		mk(m, Vector3.new(0.36, 0.28, 0.20), hCF * CFrame.new(0, 0.34, -1.25), hatCol, { mv = "Studs" })
		-- Holly sprig on side of hat
		mk(m, Vector3.new(0.45, 0.22, 0.20), hCF * CFrame.new(-1.22, 0.48, -0.55) * CFrame.Angles(0, math.rad(25), math.rad(25)), PINE, { mv = "Studs" })
		mk(m, Vector3.new(0.45, 0.22, 0.20), hCF * CFrame.new(-1.22, 0.42, -0.35) * CFrame.Angles(0, math.rad(15), math.rad(-18)), PINE2, { mv = "Studs" })
		mk(m, Vector3.one * 0.24, hCF * CFrame.new(-1.28, 0.46, -0.45), RED, { shape = Enum.PartType.Ball, mat = Enum.Material.SmoothPlastic })
		mk(m, Vector3.one * 0.22, hCF * CFrame.new(-1.24, 0.32, -0.52), RED, { shape = Enum.PartType.Ball, mat = Enum.Material.SmoothPlastic })
		if style.hat == "tiltedhat" then
			-- Snow dusting on hat top + brim
			mk(m, Vector3.new(2.15, 0.22, 2.15), hCF * CFrame.new(0, 2.02, 0), SNOW, { mv = "Studs" })
			mk(m, Vector3.new(1.1, 0.18, 0.7), hCF * CFrame.new(1.2, 0.20, -0.8), SNOW, { mv = "Studs" })
		end
	elseif style.hat == "beanie" then
		local hCF = at(0, headY + 1.15, 0)
		local bCol1, bCol2 = C(55, 115, 225), C(85, 145, 245)
		-- Folded white cuff
		mk(m, Vector3.new(3.15, 0.58, 3.15), hCF, WHITE, { mv = "Studs" })
		mk(m, Vector3.new(2.98, 0.52, 2.98), hCF * CFrame.Angles(0, math.rad(45), 0), SNOW_SHADE, { mv = "Studs" })
		-- Stepped knit dome
		mk(m, Vector3.new(2.70, 0.70, 2.70), hCF * CFrame.new(0, 0.60, 0), bCol1, { mv = "Studs" })
		mk(m, Vector3.new(2.15, 0.62, 2.15), hCF * CFrame.new(0, 1.22, 0), bCol2, { mv = "Studs" })
		mk(m, Vector3.new(1.50, 0.50, 1.50), hCF * CFrame.new(0, 1.72, 0), bCol1, { mv = "Studs" })
		-- Fluffy white pom-pom
		mk(m, Vector3.one * 0.92, hCF * CFrame.new(0, 2.28, 0), WHITE, { shape = Enum.PartType.Ball })
		-- Cozy red earmuffs
		for _, sgn in ipairs({ -1, 1 }) do
			mk(m, Vector3.new(0.45, 0.85, 0.85), at(sgn * 1.52, headY + 0.08, 0), RED, { mv = "Studs" })
		end
	end

	-- Extra character touch: Snowman 2 holds a mini candy cane; Snowman 3 has a cute mini snow-buddy stack beside him!
	if style.prop == "cane" then
		local cc = rightHand * CFrame.Angles(0, 0, math.rad(-20))
		for k = 0, 3 do
			mk(m, Vector3.new(0.32, 0.55, 0.32), cc * CFrame.new(0, -0.4 + k * 0.55, 0), k % 2 == 0 and RED or WHITE, { mv = "Studs" })
		end
		mk(m, Vector3.new(0.32, 0.45, 0.32), cc * CFrame.new(0.14, 1.75, 0) * CFrame.Angles(0, 0, math.rad(-35)), RED, { mv = "Studs" })
		mk(m, Vector3.new(0.50, 0.32, 0.32), cc * CFrame.new(0.44, 1.92, 0), WHITE, { mv = "Studs" })
		mk(m, Vector3.new(0.32, 0.42, 0.32), cc * CFrame.new(0.68, 1.70, 0) * CFrame.Angles(0, 0, math.rad(20)), RED, { mv = "Studs" })
	elseif style.prop == "minipile" then
		local mp = at(-3.2, 0, -0.8)
		mk(m, Vector3.new(1.5, 0.35, 1.5), mp * CFrame.new(0, 0.17, 0), SNOW_SHADE, { mv = "Studs" })
		mk(m, Vector3.one * 1.15, mp * CFrame.new(0, 0.82, 0), SNOW, { shape = Enum.PartType.Ball, shadow = true })
		mk(m, Vector3.new(0.84, 0.18, 0.84), mp * CFrame.new(0, 1.28, 0), RED, { mv = "Studs" })
		mk(m, Vector3.one * 0.78, mp * CFrame.new(0, 1.60, 0), SNOW, { shape = Enum.PartType.Ball, shadow = true })
		mk(m, Vector3.new(0.12, 0.12, 0.10), mp * CFrame.new(-0.14, 1.70, -0.36), COAL)
		mk(m, Vector3.new(0.12, 0.12, 0.10), mp * CFrame.new(0.14, 1.70, -0.36), COAL)
		mk(m, Vector3.new(0.14, 0.14, 0.32), mp * CFrame.new(0, 1.60, -0.45), C(255, 130, 35))
	end

	m.Parent = snowmen
	CS:AddTag(m, "BattleHideable")
end

local plaza = Vector3.new(645, 0, 3550)
local smSpots = { Vector3.new(604, 0, 3506), Vector3.new(686, 0, 3596), Vector3.new(604, 0, 3596), Vector3.new(686, 0, 3506) }
local smStyles = {
	{
		name = "Classic",
		hat = "tophat",
		scarfCol = RED,
		scarfTrim = GOLD,
		bandCol = RED,
		leftArm = { pitch = 18, epitch = 20, yaw = -10 },
		rightArm = { pitch = 42, epitch = 35, yaw = 12 }, -- cheerful wave!
	},
	{
		name = "Beanie",
		hat = "beanie",
		scarfCol = C(55, 115, 225),
		scarfTrim = WHITE,
		leftArm = { pitch = 20, epitch = 16, yaw = -12 },
		rightArm = { pitch = -8, epitch = 28, yaw = 18 },
		prop = "cane",
	},
	{
		name = "Caroler",
		hat = "tiltedhat",
		scarfCol = PINE2,
		scarfTrim = RED,
		bandCol = PINE2,
		leftArm = { pitch = 26, epitch = 22, yaw = -18 },
		rightArm = { pitch = 28, epitch = 24, yaw = 16 },
		prop = "minipile",
	},
}
local placed = 0
for _, p in ipairs(smSpots) do
	if placed >= 3 then break end
	if clear(p, Vector3.new(6, 9, 6)) then
		placed += 1
		snowman(p, plaza, smStyles[placed])
	end
end
task.wait()

---------------------------------------------------------------- candy canes (Studs stripes + rounded 5-part hook + snow mound collar)
local canes = folder("CandyCanes")
local function cane(pos, yaw)
	local m = Instance.new("Model")
	m.Name = "CandyCane"
	local g = groundY(pos.X, pos.Z)
	local base = CFrame.new(pos.X, g, pos.Z) * CFrame.Angles(0, math.rad(yaw), 0)
	-- Studs snow collar at base
	mk(m, Vector3.new(1.75, 0.32, 1.75), base * CFrame.new(0, 0.16, 0), SNOW, { mv = "Studs" })
	mk(m, Vector3.new(1.30, 0.36, 1.30), base * CFrame.new(0, 0.34, 0) * CFrame.Angles(0, math.rad(45), 0), SNOW_SHADE, { mv = "Studs" })
	-- 5 vertical striped segments
	for k = 0, 4 do
		mk(m, Vector3.new(0.8, 1.0, 0.8), base * CFrame.new(0, 0.5 + k, 0), k % 2 == 0 and RED or WHITE, { mv = "Studs", shadow = false })
	end
	-- Smooth 5-segment rounded J-hook
	local hook = base * CFrame.new(0, 5.0, 0)
	mk(m, Vector3.new(0.8, 0.82, 0.8), hook * CFrame.new(0.14, 0.34, 0) * CFrame.Angles(0, 0, math.rad(-28)), WHITE, { mv = "Studs" })
	mk(m, Vector3.new(0.8, 0.78, 0.8), hook * CFrame.new(0.50, 0.70, 0) * CFrame.Angles(0, 0, math.rad(-62)), RED, { mv = "Studs" })
	mk(m, Vector3.new(0.86, 0.8, 0.8), hook * CFrame.new(0.95, 0.78, 0), WHITE, { mv = "Studs" })
	mk(m, Vector3.new(0.8, 0.78, 0.8), hook * CFrame.new(1.40, 0.62, 0) * CFrame.Angles(0, 0, math.rad(38)), RED, { mv = "Studs" })
	mk(m, Vector3.new(0.8, 0.72, 0.8), hook * CFrame.new(1.62, 0.18, 0), WHITE, { mv = "Studs" })
	m.Parent = canes
	CS:AddTag(m, "BattleHideable")
end
do
	local cf, s = Lobby.EntrancePath:GetBoundingBox()
	local x0, x1 = cf.X - s.X / 2 - 1.2, cf.X + s.X / 2 + 1.2
	for z = 3608, 3642, 8.5 do
		cane(Vector3.new(x0, 0, z), 180)
		cane(Vector3.new(x1, 0, z), 0)
	end
	local zmin, zmax, xmin, xmax = 1e9, -1e9, 1e9, -1e9
	for _, p in ipairs(Lobby.Paths:GetChildren()) do
		if p.Position.X > 700 and math.abs(p.Position.Z - 3550) < 14 then
			zmin = math.min(zmin, p.Position.Z - 3); zmax = math.max(zmax, p.Position.Z + 3)
			xmin = math.min(xmin, p.Position.X); xmax = math.max(xmax, p.Position.X)
		end
	end
	if xmin < xmax then
		local ez0, ez1 = 1e9, -1e9
		for _, p in ipairs(Lobby.Paths:GetChildren()) do
			if p.Position.X > 700 and math.abs(p.Position.Z - 3550) < 14 then
				local half = (math.abs(p.CFrame.RightVector.Z) * p.Size.X + math.abs(p.CFrame.LookVector.Z) * p.Size.Z) / 2
				ez0 = math.min(ez0, p.Position.Z - half); ez1 = math.max(ez1, p.Position.Z + half)
			end
		end
		for x = xmin + 2, xmax - 2, 10 do
			cane(Vector3.new(x, 0, ez0 - 1.2), 90)
			cane(Vector3.new(x, 0, ez1 + 1.2), -90)
		end
	end
end
task.wait()

---------------------------------------------------------------- wreaths (lush 12-bough Studs ring + berries + gold bells + 3D bow)
local wreaths = folder("Wreaths")
local function wreath(origin, dir, r, onlyUnder)
	local hit = workspace:Raycast(origin, dir, rp)
	if not hit or (onlyUnder and not hit.Instance:IsDescendantOf(onlyUnder)) then return false end
	r = r or 1
	local m = Instance.new("Model")
	m.Name = "Wreath"
	local cf = CFrame.lookAt(hit.Position + hit.Normal * 0.24, hit.Position + hit.Normal * 2)
	-- 12 overlapping Studs pine segments with subtle depth alternation
	for k = 0, 11 do
		local a = k * math.pi / 6
		local dz = (k % 2 == 0) and 0 or -0.10
		local col = (k % 3 == 0) and PINE3 or ((k % 2 == 0) and PINE or PINE2)
		mk(m, Vector3.new(r * 0.72, r * 0.48, 0.34),
			cf * CFrame.new(math.cos(a) * r, math.sin(a) * r, dz) * CFrame.Angles(0, 0, a + math.pi / 2),
			col, { mv = "Studs" })
	end
	-- 4 clusters of glossy red holly berries + gold jingle studs
	for k = 0, 3 do
		local a = k * math.pi / 2 + math.pi / 4
		local bc = cf * CFrame.new(math.cos(a) * r, math.sin(a) * r, -0.22)
		mk(m, Vector3.one * (r * 0.22), bc, RED, { shape = Enum.PartType.Ball, mat = Enum.Material.SmoothPlastic, refl = 0.15 })
		mk(m, Vector3.one * (r * 0.18), bc * CFrame.new(r * 0.14, r * 0.10, 0.02), RED, { shape = Enum.PartType.Ball, mat = Enum.Material.SmoothPlastic, refl = 0.15 })
		local ga = a + math.pi / 4
		mk(m, Vector3.one * (r * 0.20), cf * CFrame.new(math.cos(ga) * (r * 0.96), math.sin(ga) * (r * 0.96), -0.22), GOLD, { mv = "Weld" })
	end
	-- Sculpted 3D red bow (Universal) at bottom
	local bow = cf * CFrame.new(0, -r * 0.96, -0.24)
	mk(m, Vector3.new(r * 0.42, r * 0.36, 0.30), bow, RED, { mv = "Universal" })
	mk(m, Vector3.new(r * 0.64, r * 0.40, 0.26), bow * CFrame.new(-r * 0.38, r * 0.06, 0) * CFrame.Angles(0, 0, math.rad(-18)), RED, { mv = "Universal" })
	mk(m, Vector3.new(r * 0.64, r * 0.40, 0.26), bow * CFrame.new(r * 0.38, r * 0.06, 0) * CFrame.Angles(0, 0, math.rad(18)), RED, { mv = "Universal" })
	mk(m, Vector3.new(r * 0.28, r * 0.85, 0.20), bow * CFrame.new(-0.24 * r, -0.52 * r, -0.02) * CFrame.Angles(0, 0, math.rad(-14)), RED, { mv = "Universal" })
	mk(m, Vector3.new(r * 0.28, r * 0.85, 0.20), bow * CFrame.new(0.24 * r, -0.52 * r, -0.02) * CFrame.Angles(0, 0, math.rad(14)), RED, { mv = "Universal" })
	m.Parent = wreaths
	return true
end
local nW = 0
for _, shop in ipairs({ Lobby.Shops.Shop_ItemShop, Lobby.Shops.Shop_Cosmetics }) do
	local posts = {}
	for _, p in ipairs(shop:GetChildren()) do if p.Name == "Post" then table.insert(posts, p) end end
	table.sort(posts, function(a, b) return a.Position.X > b.Position.X end)
	for k = 1, math.min(2, #posts) do
		local p = posts[k]
		if wreath(Vector3.new(p.Position.X + 6, 8.4, p.Position.Z), Vector3.new(-8, 0, 0), 0.9, shop) then nW += 1 end
	end
end
-- Fixed SpawnPortal front pillar wreaths (pillars at X = 645 ± 10.5, Z ~ 3677.6)
for _, dx in ipairs({ -10.5, 10.5 }) do
	if wreath(Vector3.new(645 + dx, 14.2, 3655), Vector3.new(0, 0, 40), 1.25, Lobby.SpawnPortal) then nW += 1 end
end
for _, m in ipairs(Lobby.Props:GetChildren()) do
	if m.Name == "Lamp_Post_Lantern" then
		local pv = m:GetBoundingBox().Position
		if pv.Z < 3660 then
			if wreath(Vector3.new(645, 5.2, pv.Z), Vector3.new((pv.X - 645) * 1.2, 0, 0), 0.78, m) then nW += 1 end
		end
	end
end
task.wait()

---------------------------------------------------------------- string lights + festive plaza lamp collars
local lights = folder("StringLights")
local bi = 0
local function strand(a, b, step, sag)
	local n = math.max(2, math.floor((b - a).Magnitude / step))
	for k = 1, n - 1 do
		local t = k / n
		bi += 1
		bulb(lights, a:Lerp(b, t) - Vector3.new(0, sag * 4 * t * (1 - t), 0), bi, 0.5)
	end
end
local function lampTop(m)
	local cf, s = m:GetBoundingBox()
	return Vector3.new(cf.X, cf.Y + s.Y / 2 - 2.4, cf.Z)
end
-- plaza ring lamps: connect neighbours + add festive pine & bow collar on each post
do
	local ring = {}
	for _, m in ipairs(Lobby.Decor.Lamps:GetChildren()) do
		local p = lampTop(m)
		table.insert(ring, { p = p, a = math.atan2(p.Z - 3550, p.X - 645) })
		-- Find vertical post for festive collar
		for _, part in ipairs(m:GetDescendants()) do
			if part:IsA("BasePart") and part.Size.Y > 6 then
				local collarCF = CFrame.lookAt(Vector3.new(part.Position.X, part.Position.Y + 2.3, part.Position.Z), Vector3.new(645, part.Position.Y + 2.3, 3550))
				mk(lights, Vector3.new(1.5, 0.52, 1.5), collarCF, PINE, { mv = "Studs" })
				mk(lights, Vector3.new(1.38, 0.36, 1.38), collarCF * CFrame.Angles(0, math.rad(45), 0), PINE2, { mv = "Studs" })
				-- small red bow facing plaza
				local bow = collarCF * CFrame.new(0, -0.05, -0.82)
				mk(lights, Vector3.new(0.36, 0.30, 0.24), bow, RED, { mv = "Universal" })
				mk(lights, Vector3.new(0.45, 0.32, 0.20), bow * CFrame.new(-0.28, 0.04, 0) * CFrame.Angles(0, 0, math.rad(-15)), RED, { mv = "Universal" })
				mk(lights, Vector3.new(0.45, 0.32, 0.20), bow * CFrame.new(0.28, 0.04, 0) * CFrame.Angles(0, 0, math.rad(15)), RED, { mv = "Universal" })
				break
			end
		end
	end
	table.sort(ring, function(x, y) return x.a < y.a end)
	for k = 1, #ring do
		local a, b = ring[k].p, ring[k % #ring + 1].p
		if (a - b).Magnitude < 42 then strand(a, b, 2.6, 1.6) end
	end
end
-- entrance lamp posts
do
	local ent = {}
	for _, m in ipairs(Lobby.Props:GetChildren()) do
		if m.Name == "Lamp_Post_Lantern" then table.insert(ent, lampTop(m)) end
	end
	for i = 1, #ent do
		for j = i + 1, #ent do
			local a, b = ent[i], ent[j]
			local sameSide = math.sign(a.X - 645) == math.sign(b.X - 645)
			local d = (a - b).Magnitude
			if sameSide and d < 32 then strand(a, b, 2.5, 1.4) end
		end
	end
end
-- shop roof front (low) edges
for _, shop in ipairs({ Lobby.Shops.Shop_ItemShop, Lobby.Shops.Shop_Cosmetics }) do
	for _, p in ipairs(shop:GetChildren()) do
		if p.Name == "RoofStripe" then
			local e1 = p.CFrame:PointToWorldSpace(Vector3.new(0, -0.3, p.Size.Z / 2))
			local e2 = p.CFrame:PointToWorldSpace(Vector3.new(0, -0.3, -p.Size.Z / 2))
			local low = e1.Y < e2.Y and e1 or e2
			local side = p.CFrame.RightVector
			bi += 1; bulb(lights, low - Vector3.new(0, 0.35, 0) + side * 0.5, bi, 0.5)
			bi += 1; bulb(lights, low - Vector3.new(0, 0.35, 0) - side * 0.5, bi, 0.5)
		end
	end
end
-- base fences: bulbs along the rail facing the plaza
for _, b in ipairs(workspace.Map.Bases:GetChildren()) do
	local fence = b:FindFirstChild("Fence", true)
	if fence then
		local cf, s = fence:GetBoundingBox()
		local north = cf.Z < 3550
		local edgeZ = north and (cf.Z + s.Z / 2) or (cf.Z - s.Z / 2)
		local topY = -1e9
		local rails = {}
		for _, p in ipairs(fence:GetDescendants()) do
			if p:IsA("BasePart") then
				local ex = math.abs(p.CFrame.RightVector.X) * p.Size.X + math.abs(p.CFrame.UpVector.X) * p.Size.Y + math.abs(p.CFrame.LookVector.X) * p.Size.Z
				local ez = math.abs(p.CFrame.RightVector.Z) * p.Size.X + math.abs(p.CFrame.UpVector.Z) * p.Size.Y + math.abs(p.CFrame.LookVector.Z) * p.Size.Z
				if ex > 3 and ex > ez * 3 and math.abs(p.Position.Z - edgeZ) < 1.5 then
					table.insert(rails, { p = p, ex = ex, ez = ez })
					topY = math.max(topY, p.Position.Y)
				end
			end
		end
		for _, r in ipairs(rails) do
			if math.abs(r.p.Position.Y - topY) < 0.2 then
				local p = r.p
				local out = north and 1 or -1
				local n = math.floor(r.ex / 3)
				for k = 0, n do
					local x = p.Position.X - r.ex / 2 + 0.6 + (r.ex - 1.2) * (k / math.max(1, n))
					bi += 1
					bulb(lights, Vector3.new(x, p.Position.Y - 0.1, p.Position.Z + out * (r.ez / 2 + 0.3)), bi, 0.45, Vector3.new(0, 0.18, 0))
				end
			end
		end
	end
end
task.wait()

---------------------------------------------------------------- small winter props (snowy lantern crates + stepped snow drifts)
local wProps = folder("WinterProps")
local function lanternCrate(pos, yaw)
	local m = Instance.new("Model")
	m.Name = "LanternCrate"
	local g = groundY(pos.X, pos.Z)
	local cf = CFrame.new(pos.X, g, pos.Z) * CFrame.Angles(0, math.rad(yaw), 0)
	-- Studs crate body + corner trim + snow cap
	mk(m, Vector3.new(2.2, 2.0, 2.2), cf * CFrame.new(0, 1.0, 0), WOOD, { mv = "Studs", shadow = true })
	mk(m, Vector3.new(2.34, 0.28, 2.34), cf * CFrame.new(0, 1.88, 0), WOOD_D, { mv = "Weld" })
	mk(m, Vector3.new(2.36, 0.32, 2.36), cf * CFrame.new(0, 2.16, 0), SNOW, { mv = "Studs" })
	-- Mini iron & warm neon lantern sitting on snow cap
	local lBase = cf * CFrame.new(0, 2.32, 0)
	mk(m, Vector3.new(1.0, 0.20, 1.0), lBase * CFrame.new(0, 0.10, 0), COAL, { mv = "Weld" })
	mk(m, Vector3.new(0.76, 0.92, 0.76), lBase * CFrame.new(0, 0.66, 0), C(255, 205, 110), { mat = Enum.Material.Neon })
	for _, sx in ipairs({ -0.38, 0.38 }) do
		for _, sz in ipairs({ -0.38, 0.38 }) do
			mk(m, Vector3.new(0.14, 0.96, 0.14), lBase * CFrame.new(sx, 0.68, sz), COAL, { mv = "Weld" })
		end
	end
	mk(m, Vector3.new(1.12, 0.24, 1.12), lBase * CFrame.new(0, 1.24, 0), COAL, { mv = "Weld" })
	mk(m, Vector3.new(0.65, 0.28, 0.65), lBase * CFrame.new(0, 1.50, 0), COAL, { mv = "Weld" })
	mk(m, Vector3.new(0.95, 0.18, 0.95), lBase * CFrame.new(0, 1.40, 0), SNOW, { mv = "Studs" })
	m.Parent = wProps
	CS:AddTag(m, "BattleHideable")
end

local function snowDrift(pos, yaw)
	local m = Instance.new("Model")
	m.Name = "SnowDrift"
	local g = groundY(pos.X, pos.Z)
	local cf = CFrame.new(pos.X, g, pos.Z) * CFrame.Angles(0, math.rad(yaw), 0)
	mk(m, Vector3.new(3.8, 0.55, 2.6), cf * CFrame.new(0, 0.275, 0), SNOW_SHADE, { mv = "Studs" })
	mk(m, Vector3.new(2.6, 0.65, 1.9), cf * CFrame.new(0.25, 0.80, -0.1), SNOW, { mv = "Studs", shadow = true })
	mk(m, Vector3.new(1.5, 0.55, 1.2), cf * CFrame.new(-0.6, 0.65, 0.25), SNOW, { mv = "Studs" })
	mk(m, Vector3.new(1.4, 0.48, 1.1), cf * CFrame.new(0.35, 1.32, -0.15), SNOW, { mv = "Studs" })
	m.Parent = wProps
	CS:AddTag(m, "BattleHideable")
end

for _, spot in ipairs({
	{ Vector3.new(708, 0, 3532), 25 },
	{ Vector3.new(736, 0, 3534), -35 },
	{ Vector3.new(580, 0, 3550), 8 },
	{ Vector3.new(631, 0, 3612), -15 },
}) do
	if clear(spot[1], Vector3.new(3.2, 4, 3.2)) then lanternCrate(spot[1], spot[2]) end
end

for _, spot in ipairs({
	{ Vector3.new(706, 0, 3510), 18 },
	{ Vector3.new(659, 0, 3612), -24 },
	{ Vector3.new(596, 0, 3585), 40 },
	{ Vector3.new(690, 0, 3584), -30 },
}) do
	if clear(spot[1], Vector3.new(4.2, 2.2, 3.2)) then snowDrift(spot[1], spot[2]) end
end
task.wait()

---------------------------------------------------------------- festive accessories on the 2 shop NPCs (welded, massless, Studs)
local nAcc = 0
local function weldTo(part, to)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = part, to
	w.Parent = part
end
local function accPart(acc, size, cf, color, shape, mv)
	local p = Instance.new("Part")
	p.Shape = shape or Enum.PartType.Block
	p.Anchored = false
	p.Massless = true
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	p.Material = Enum.Material.Plastic
	p.MaterialVariant = mv or "Studs"
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.CFrame, p.Color = size, cf, color
	p.Parent = acc
	count += 1
	return p
end
for _, name in ipairs({ "Merchant_ItemShop", "Merchant_Cosmetics" }) do
	local npc = Lobby.Shops:FindFirstChild(name)
	local head, torso = npc and npc:FindFirstChild("Head"), npc and npc:FindFirstChild("Torso")
	if head and torso then
		for _, oldAcc in ipairs({ "XmasSantaHat", "XmasScarf" }) do
			local ex = npc:FindFirstChild(oldAcc)
			if ex then ex:Destroy() end
		end
		local hat = Instance.new("Accessory")
		hat.Name = "XmasSantaHat"
		local hc = head.CFrame
		local handle = accPart(hat, Vector3.new(2.25, 0.4, 1.3), hc * CFrame.new(0, 0.68, 0), WHITE, nil, "Studs")
		handle.Name = "Handle"
		for _, d in ipairs({
			{ Vector3.new(1.9, 0.6, 1.1), hc * CFrame.new(0, 1.15, 0), RED },
			{ Vector3.new(1.3, 0.5, 0.8), hc * CFrame.new(0.15, 1.65, 0), RED },
			{ Vector3.new(0.8, 0.45, 0.55), hc * CFrame.new(0.65, 1.85, 0) * CFrame.Angles(0, 0, math.rad(-25)), RED },
		}) do weldTo(accPart(hat, d[1], d[2], d[3], nil, "Studs"), handle) end
		weldTo(accPart(hat, Vector3.one * 0.6, hc * CFrame.new(1.1, 1.7, 0), WHITE, Enum.PartType.Ball, ""), handle)
		weldTo(handle, head)
		hat.Parent = npc

		local scarf = Instance.new("Accessory")
		scarf.Name = "XmasScarf"
		local tc = torso.CFrame
		local frontSign = (tc.LookVector.X > 0) and -1 or 1
		local col = name == "Merchant_ItemShop" and RED or C(70, 120, 230)
		local sh = accPart(scarf, Vector3.new(2.15, 0.42, 1.18), tc * CFrame.new(0, 0.95, 0), col, nil, "Studs")
		sh.Name = "Handle"
		weldTo(accPart(scarf, Vector3.new(0.5, 1.2, 0.2), tc * CFrame.new(0.5, 0.25, frontSign * 0.62), col, nil, "Studs"), sh)
		weldTo(accPart(scarf, Vector3.new(0.52, 0.18, 0.22), tc * CFrame.new(0.5, -0.2, frontSign * 0.63), WHITE, nil, "Universal"), sh)
		weldTo(sh, torso)
		scarf.Parent = npc
		nAcc += 2
	end
end

pcall(function() CHS:SetWaypoint("AfterChristmasProps") end)
return ("parts=%d wreaths=%d snowmen=%d accessories=%d bulbsIdx=%d"):format(count, nW, placed, nAcc, bi)
