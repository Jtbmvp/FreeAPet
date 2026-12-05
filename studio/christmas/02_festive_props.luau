-- Christmas Update 2026 · step 2: giant tree, presents, snowmen, candy canes, wreaths, string lights, NPC accessories.
-- Everything new lives in Workspace.Map.ChristmasDecor (except the 2 Accessory objects on the shop NPCs).
-- All parts Anchored, CanTouch/CanQuery false, CanCollide false except tree trunk + snowman bases.
local CS = game:GetService("CollectionService")
local V6 = workspace.Map.Collision.NewMap_V6
local Lobby = V6.Lobby
local decor = workspace.Map.ChristmasDecor

local C = Color3.fromRGB
local SNOW = C(246, 249, 253)
local RED, GOLD, WHITE = C(214, 40, 48), C(255, 196, 60), C(250, 250, 250)
local PINE, PINE2 = C(36, 118, 68), C(46, 138, 80)
local BULBS = { C(255, 70, 70), C(255, 200, 70), C(80, 170, 255), C(255, 240, 210), C(255, 120, 200) }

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
	p.Reflectance = o.refl or 0
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Color = color
	p.Size, p.CFrame = size, cf
	p.Parent = parent
	count += 1
	return p
end
local function bulb(parent, pos, i, size)
	return mk(parent, Vector3.one * (size or 0.55), CFrame.new(pos), BULBS[(i - 1) % #BULBS + 1], { shape = Enum.PartType.Ball, mat = Enum.Material.Neon })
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
	mk(tree, Vector3.new(0.3, 19, 19), CFrame.new(base + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90)), WHITE, { shape = Enum.PartType.Cylinder })
	mk(tree, Vector3.new(0.32, 17, 17), CFrame.new(base + Vector3.new(0, 0.17, 0)) * CFrame.Angles(0, 0, math.rad(90)), RED, { shape = Enum.PartType.Cylinder })
	mk(tree, Vector3.new(3.4, 6, 3.4), CFrame.new(base + Vector3.new(0, 3, 0)), C(110, 70, 45), { collide = true, shadow = true })
	local y = 5
	local widths = { 25, 22, 19, 16, 13, 10, 7 }
	local bi = 0
	for i, w in ipairs(widths) do
		local rot = CFrame.Angles(0, math.rad(i % 2 == 0 and 45 or 0), 0)
		local lowerH, upperH = 2.6, 2.4
		local lower = CFrame.new(base + Vector3.new(0, y + lowerH / 2, 0)) * rot
		mk(tree, Vector3.new(w, lowerH, w), lower, i % 2 == 0 and PINE2 or PINE, { shadow = true, collide = i == 1 })
		-- snow rim on the exposed ledge
		mk(tree, Vector3.new(w + 0.3, 0.45, w + 0.3), lower * CFrame.new(0, lowerH / 2 + 0.2, 0), SNOW)
		local uw = w * 0.74
		mk(tree, Vector3.new(uw, upperH, uw), lower * CFrame.new(0, lowerH / 2 + upperH / 2 + 0.4, 0), i % 2 == 0 and PINE or PINE2, { shadow = true })
		-- ornaments on the ledge corners + mid edges, bulbs along the rim
		local h = w / 2
		for k = 0, 7 do
			local a = k * math.pi / 4
			local r = (k % 2 == 0) and h * 0.98 or h * math.sqrt(2) * 0.97
			local local_ = Vector3.new(math.cos(a) * r, -lowerH / 2 + 0.3, math.sin(a) * r)
			if k % 2 == 1 then local_ = Vector3.new(math.sign(math.cos(a)) * h * 0.95, -lowerH / 2 + 0.3, math.sign(math.sin(a)) * h * 0.95) end
			local col = ({ RED, GOLD, C(90, 160, 255), RED, C(235, 235, 245) })[(k + i) % 5 + 1]
			mk(tree, Vector3.one * (1.1 + (7 - i) * 0.05), lower * CFrame.new(local_ - Vector3.new(0, 0.5, 0)), col, { shape = Enum.PartType.Ball, mat = Enum.Material.SmoothPlastic, refl = 0.12 })
		end
		local n = math.max(6, math.floor(w * 4 / 3))
		for k = 1, n do
			local t = (k - 0.5) / n * 4
			local side, f = math.floor(t), t - math.floor(t)
			local a, b
			if side == 0 then a, b = Vector3.new(-h, 0, -h), Vector3.new(h, 0, -h)
			elseif side == 1 then a, b = Vector3.new(h, 0, -h), Vector3.new(h, 0, h)
			elseif side == 2 then a, b = Vector3.new(h, 0, h), Vector3.new(-h, 0, h)
			else a, b = Vector3.new(-h, 0, h), Vector3.new(-h, 0, -h) end
			local pnt = a:Lerp(b, f) * 1.03 + Vector3.new(0, lowerH / 2 - 0.15 - math.sin(f * math.pi) * 0.6, 0)
			bi += 1
			bulb(tree, (lower * CFrame.new(pnt)).Position, bi, 0.6)
		end
		y += lowerH + upperH + 0.4 - 0.6
	end
	-- top + star
	mk(tree, Vector3.new(3.5, 3, 3.5), CFrame.new(base + Vector3.new(0, y + 1.5, 0)), PINE, { shadow = true })
	local starC = CFrame.new(base + Vector3.new(0, y + 5.4, 0))
	for _, yaw in ipairs({ 0, 90 }) do
		local f = starC * CFrame.Angles(0, math.rad(yaw), 0)
		mk(tree, Vector3.new(3.6, 3.6, 0.9), f, GOLD, { mat = Enum.Material.Neon })
		mk(tree, Vector3.new(3.6, 3.6, 0.9), f * CFrame.Angles(0, 0, math.rad(45)), GOLD, { mat = Enum.Material.Neon })
	end
	light(tree, starC.Position, C(255, 214, 140), 26, 2.2)
	light(tree, base + Vector3.new(0, 9, 0), C(255, 180, 110), 24, 1.4)
	light(tree, base + Vector3.new(0, 22, 0), C(255, 190, 120), 22, 1.1)
end
task.wait()

---------------------------------------------------------------- presents
local presents = folder("Presents")
local PCOL = {
	{ RED, GOLD }, { C(40, 140, 80), RED }, { C(70, 120, 230), WHITE }, { GOLD, RED },
	{ C(150, 80, 200), WHITE }, { WHITE, RED }, { C(255, 120, 170), WHITE }, { C(60, 190, 200), GOLD },
}
local pi_ = 0
local function present(pos, s, yaw)
	pi_ += 1
	local col = PCOL[(pi_ - 1) % #PCOL + 1]
	local m = Instance.new("Model")
	m.Name = "Present"
	local cf = CFrame.new(pos + Vector3.new(0, s.Y / 2, 0)) * CFrame.Angles(0, math.rad(yaw), 0)
	mk(m, s, cf, col[1], { shadow = math.max(s.X, s.Z) > 2.5 })
	mk(m, Vector3.new(s.X + 0.06, s.Y + 0.06, 0.38), cf, col[2])
	mk(m, Vector3.new(0.38, s.Y + 0.06, s.Z + 0.06), cf, col[2])
	local top = cf * CFrame.new(0, s.Y / 2 + 0.25, 0)
	mk(m, Vector3.new(0.9, 0.5, 0.35), top * CFrame.Angles(0, math.rad(45), math.rad(25)) * CFrame.new(-0.35, 0, 0), col[2])
	mk(m, Vector3.new(0.9, 0.5, 0.35), top * CFrame.Angles(0, math.rad(45), math.rad(-25)) * CFrame.new(0.35, 0, 0), col[2])
	m.Parent = presents
	CS:AddTag(m, "BattleHideable")
end
local rng = Random.new(2512)
do -- under the tree
	local g = groundY(TREE.X, TREE.Z)
	for k = 0, 8 do
		local a = k / 9 * math.pi * 2 + 0.3
		local r = (k % 2 == 0) and 6.5 or 9
		local s = Vector3.new(rng:NextNumber(1.8, 3), rng:NextNumber(1.4, 2.6), rng:NextNumber(1.8, 3))
		present(Vector3.new(TREE.X + math.cos(a) * r, g + 0.3, TREE.Z + math.sin(a) * r), s, rng:NextNumber(0, 90))
	end
end
-- scattered: next to shops, benches, spawn entrance, bases
local scatter = {
	Vector3.new(588, 0, 3525), Vector3.new(589.5, 0, 3527.5), Vector3.new(588, 0, 3575), Vector3.new(626, 0, 3640),
	Vector3.new(664, 0, 3640), Vector3.new(612, 0, 3497), Vector3.new(678, 0, 3604), Vector3.new(560, 0, 3540),
}
for _, p in ipairs(scatter) do
	local s = Vector3.new(rng:NextNumber(1.6, 2.4), rng:NextNumber(1.3, 2.1), rng:NextNumber(1.6, 2.4))
	if clear(p, s + Vector3.new(0.5, 0, 0.5)) then present(Vector3.new(p.X, groundY(p.X, p.Z) + 0.2, p.Z), s, rng:NextNumber(0, 90)) end
end
task.wait()

---------------------------------------------------------------- snowmen (static décor, toy style)
local snowmen = folder("Snowmen")
local function snowman(pos, faceTo, scarfCol)
	local m = Instance.new("Model")
	m.Name = "Snowman"
	local g = groundY(pos.X, pos.Z)
	local base = CFrame.lookAt(Vector3.new(pos.X, g, pos.Z), Vector3.new(faceTo.X, g, faceTo.Z))
	local function at(x, y, z) return base * CFrame.new(x, y, z) end
	mk(m, Vector3.one * 5.2, at(0, 2.4, 0), SNOW, { shape = Enum.PartType.Ball, collide = true, shadow = true })
	mk(m, Vector3.one * 3.9, at(0, 5.6, 0), SNOW, { shape = Enum.PartType.Ball, shadow = true })
	mk(m, Vector3.one * 2.9, at(0, 8.2, 0), SNOW, { shape = Enum.PartType.Ball, shadow = true })
	local coal = C(35, 35, 40)
	mk(m, Vector3.new(0.35, 0.35, 0.2), at(-0.5, 8.55, -1.33), coal)
	mk(m, Vector3.new(0.35, 0.35, 0.2), at(0.5, 8.55, -1.33), coal)
	mk(m, Vector3.new(0.4, 0.4, 1.3), at(0, 8.15, -1.85), C(255, 140, 40))
	mk(m, Vector3.new(0.4, 0.4, 0.2), at(0, 6.1, -1.9), coal)
	mk(m, Vector3.new(0.4, 0.4, 0.2), at(0, 5.1, -1.92), coal)
	mk(m, Vector3.new(3.2, 0.6, 3.2), at(0, 7.05, 0), scarfCol)
	mk(m, Vector3.new(0.7, 1.8, 0.25), at(0.8, 6.3, -1.75) * CFrame.Angles(math.rad(-12), 0, math.rad(8)), scarfCol)
	mk(m, Vector3.new(0.3, 0.3, 3.2), at(-2.6, 6.3, 0) * CFrame.Angles(0, math.rad(90), math.rad(-25)), C(110, 70, 45))
	mk(m, Vector3.new(0.3, 0.3, 3.2), at(2.6, 6.3, 0) * CFrame.Angles(0, math.rad(90), math.rad(25)), C(110, 70, 45))
	mk(m, Vector3.new(0.3, 3.4, 3.4), at(0, 9.55, 0) * CFrame.Angles(0, 0, math.rad(90)), coal, { shape = Enum.PartType.Cylinder })
	mk(m, Vector3.new(2, 2.2, 2.2), at(0, 10.6, 0) * CFrame.Angles(0, 0, math.rad(90)), coal, { shape = Enum.PartType.Cylinder })
	mk(m, Vector3.new(0.45, 2.25, 2.25), at(0, 9.9, 0) * CFrame.Angles(0, 0, math.rad(90)), RED, { shape = Enum.PartType.Cylinder })
	m.Parent = snowmen
	CS:AddTag(m, "BattleHideable")
end
local plaza = Vector3.new(645, 0, 3550)
local smSpots = { Vector3.new(604, 0, 3506), Vector3.new(686, 0, 3596), Vector3.new(604, 0, 3596), Vector3.new(686, 0, 3506) }
local smCols = { RED, C(70, 120, 230), RED }
local placed = 0
for _, p in ipairs(smSpots) do
	if placed >= 3 then break end
	if clear(p, Vector3.new(6, 9, 6)) then
		placed += 1
		snowman(p, plaza, smCols[placed])
	end
end
task.wait()

---------------------------------------------------------------- candy canes lining the entrance + east paths
local canes = folder("CandyCanes")
local function cane(pos, yaw)
	local m = Instance.new("Model")
	m.Name = "CandyCane"
	local g = groundY(pos.X, pos.Z)
	local base = CFrame.new(pos.X, g, pos.Z) * CFrame.Angles(0, math.rad(yaw), 0)
	for k = 0, 4 do
		mk(m, Vector3.new(0.7, 1, 0.7), base * CFrame.new(0, 0.5 + k, 0), k % 2 == 0 and RED or WHITE, { shadow = false })
	end
	local hook = base * CFrame.new(0, 5, 0)
	mk(m, Vector3.new(0.7, 1, 0.7), hook * CFrame.new(0.25, 0.45, 0) * CFrame.Angles(0, 0, math.rad(-45)), WHITE)
	mk(m, Vector3.new(1, 0.7, 0.7), hook * CFrame.new(0.95, 0.85, 0), RED)
	mk(m, Vector3.new(0.7, 0.9, 0.7), hook * CFrame.new(1.6, 0.45, 0) * CFrame.Angles(0, 0, math.rad(-20)), WHITE)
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
	-- east path: stones with x>700 whose long side runs along X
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

---------------------------------------------------------------- wreaths (raycast onto doors/posts/portal)
local wreaths = folder("Wreaths")
local function wreath(origin, dir, r, onlyUnder)
	local hit = workspace:Raycast(origin, dir, rp)
	if not hit or (onlyUnder and not hit.Instance:IsDescendantOf(onlyUnder)) then return false end
	r = r or 1
	local m = Instance.new("Model")
	m.Name = "Wreath"
	local cf = CFrame.lookAt(hit.Position + hit.Normal * 0.22, hit.Position + hit.Normal * 2)
	for k = 0, 7 do
		local a = k * math.pi / 4
		mk(m, Vector3.new(r * 0.85, r * 0.55, 0.35), cf * CFrame.new(math.cos(a) * r, math.sin(a) * r, 0) * CFrame.Angles(0, 0, a + math.pi / 2), k % 2 == 0 and PINE or PINE2)
	end
	mk(m, Vector3.new(r * 0.9, r * 0.5, 0.3), cf * CFrame.new(0, -r, -0.2), RED)
	mk(m, Vector3.new(r * 0.3, r * 0.8, 0.2), cf * CFrame.new(-0.25 * r, -1.55 * r, -0.2) * CFrame.Angles(0, 0, math.rad(-12)), RED)
	mk(m, Vector3.new(r * 0.3, r * 0.8, 0.2), cf * CFrame.new(0.25 * r, -1.55 * r, -0.2) * CFrame.Angles(0, 0, math.rad(12)), RED)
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
for _, dx in ipairs({ -13, 13 }) do
	if wreath(Vector3.new(645 + dx, 13, 3628), Vector3.new(0, 0, 40), 1.3, Lobby.SpawnPortal) then nW += 1 end
end
for _, m in ipairs(Lobby.Props:GetChildren()) do
	if m.Name == "Lamp_Post_Lantern" then
		local pv = m:GetBoundingBox().Position
		if pv.Z < 3660 then
			if wreath(Vector3.new(645, 5.2, pv.Z), Vector3.new((pv.X - 645) * 1.2, 0, 0), 0.75, m) then nW += 1 end
		end
	end
end
task.wait()

---------------------------------------------------------------- string lights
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
-- plaza ring lamps: connect neighbours around the plaza
do
	local ring = {}
	for _, m in ipairs(Lobby.Decor.Lamps:GetChildren()) do
		local p = lampTop(m)
		table.insert(ring, { p = p, a = math.atan2(p.Z - 3550, p.X - 645) })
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
					bulb(lights, Vector3.new(x, p.Position.Y - 0.1, p.Position.Z + out * (r.ez / 2 + 0.3)), bi, 0.45)
				end
			end
		end
	end
end
task.wait()

---------------------------------------------------------------- festive accessories on the 2 shop NPCs (welded, massless)
local nAcc = 0
local function weldTo(part, to)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = part, to
	w.Parent = part
end
local function accPart(acc, size, cf, color, shape)
	local p = Instance.new("Part")
	p.Shape = shape or Enum.PartType.Block
	p.Anchored = false
	p.Massless = true
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.CFrame, p.Color = size, cf, color
	p.Parent = acc
	count += 1
	return p
end
for _, name in ipairs({ "Merchant_ItemShop", "Merchant_Cosmetics" }) do
	local npc = Lobby.Shops:FindFirstChild(name)
	local head, torso = npc and npc:FindFirstChild("Head"), npc and npc:FindFirstChild("Torso")
	if head and torso and not npc:FindFirstChild("XmasSantaHat") then
		local hat = Instance.new("Accessory")
		hat.Name = "XmasSantaHat"
		local hc = head.CFrame
		local handle = accPart(hat, Vector3.new(2.25, 0.4, 1.3), hc * CFrame.new(0, 0.68, 0), WHITE)
		handle.Name = "Handle"
		for _, d in ipairs({
			{ Vector3.new(1.9, 0.6, 1.1), hc * CFrame.new(0, 1.15, 0), RED },
			{ Vector3.new(1.3, 0.5, 0.8), hc * CFrame.new(0.15, 1.65, 0), RED },
			{ Vector3.new(0.8, 0.45, 0.55), hc * CFrame.new(0.65, 1.85, 0) * CFrame.Angles(0, 0, math.rad(-25)), RED },
		}) do weldTo(accPart(hat, d[1], d[2], d[3]), handle) end
		weldTo(accPart(hat, Vector3.one * 0.6, hc * CFrame.new(1.1, 1.7, 0), WHITE, Enum.PartType.Ball), handle)
		weldTo(handle, head)
		hat.Parent = npc

		local scarf = Instance.new("Accessory")
		scarf.Name = "XmasScarf"
		local tc = torso.CFrame
		local frontSign = (tc.LookVector.X > 0) and -1 or 1 -- local -Z is LookVector; shops face +X
		local col = name == "Merchant_ItemShop" and RED or C(70, 120, 230)
		local sh = accPart(scarf, Vector3.new(2.15, 0.42, 1.18), tc * CFrame.new(0, 0.95, 0), col)
		sh.Name = "Handle"
		weldTo(accPart(scarf, Vector3.new(0.5, 1.2, 0.2), tc * CFrame.new(0.5, 0.25, frontSign * 0.62), col), sh)
		weldTo(accPart(scarf, Vector3.new(0.52, 0.18, 0.22), tc * CFrame.new(0.5, -0.2, frontSign * 0.63), WHITE), sh)
		weldTo(sh, torso)
		scarf.Parent = npc
		nAcc += 2
	end
end

return ("parts=%d wreaths=%d snowmen=%d accessories=%d bulbsIdx=%d"):format(count, nW, placed, nAcc, bi)
