-- Christmas Update 2026 · step 1: snow-white ground + snow caps (run in Studio Edit, after the backup)
-- Every recoloured part keeps its original colour in the attribute XmasOrigColor (restore.luau reverts it).
-- New snow caps go to Workspace.Map.ChristmasDecor.SnowCaps (Anchored, no collision/touch/query).
local V6 = workspace.Map.Collision.NewMap_V6
local Lobby = V6.Lobby
local Mountains = V6.Mountains

local decor = workspace.Map:FindFirstChild("ChristmasDecor") or Instance.new("Folder")
decor.Name = "ChristmasDecor"
decor.Parent = workspace.Map
local oldCaps = decor:FindFirstChild("SnowCaps")
if oldCaps then oldCaps:Destroy() end
local capsModel = Instance.new("Model")
capsModel.Name = "SnowCaps"
capsModel.Parent = decor

local SNOW = Color3.fromRGB(246, 249, 253)
local SNOW_SHADE = Color3.fromRGB(214, 228, 244)

local function rgb(c) return c.R * 255, c.G * 255, c.B * 255 end
local function lum(c) return 0.3 * c.R + 0.59 * c.G + 0.11 * c.B end
local function isGreen(c) local r, g, b = rgb(c) return g > r + 15 and g > b + 10 end
local function setColor(p, c)
	if p:GetAttribute("XmasOrigColor") == nil then p:SetAttribute("XmasOrigColor", p.Color) end
	p.Color = c
end
local function snowTone(c)
	local t = math.clamp((lum(c) - 0.45) / 0.3, 0, 1)
	return SNOW_SHADE:Lerp(SNOW, t)
end

local function inBox(pos, x0, x1, z0, z1) return pos.X > x0 and pos.X < x1 and pos.Z > z0 and pos.Z < z1 end
local inLobby = function(pos) return inBox(pos, 500, 770, 3380, 3720) end
local inRing = function(pos) return inBox(pos, 380, 905, 3290, 3810) end

local stats = { recolored = 0, caps = 0, drips = 0 }

---------------------------------------------------------------- 1. ground / grass → snow
local TRUNK = { Rust = true, ["Dark red"] = true, ["Reddish brown"] = true, Brown = true, ["Dark orange"] = true }
local wholeModels = {}
for _, n in ipairs({ "South_Lobby", "North_Lobby", "West", "BigRing_Lobby_E", "Behind_Portal" }) do
	local m = Mountains:FindFirstChild(n)
	if m then wholeModels[m] = true end
end
local function underWhole(p)
	for m in pairs(wholeModels) do if p:IsDescendantOf(m) then return true end end
	return false
end

local SPRUCE_D, SPRUCE_L = Color3.fromRGB(58, 96, 108), Color3.fromRGB(92, 136, 146)
for _, root in ipairs({ V6, workspace.Map.Bases }) do
	for i, p in ipairs(root:GetDescendants()) do
		if i % 4000 == 0 then task.wait() end
		if p:IsA("BasePart") and p:GetAttribute("XmasOrigColor") == nil then
			local tree = p.Parent and p.Parent.Name:find("^Tree_") and p:IsDescendantOf(Lobby)
			if tree then
				if not TRUNK[p.BrickColor.Name] then
					if p.Parent.Name == "Tree_Sakura" then
						setColor(p, p.BrickColor.Name == "Carnation pink" and Color3.fromRGB(246, 224, 235) or Color3.fromRGB(226, 196, 216))
					else
						local t = math.clamp((lum(p.Color) - 0.45) / 0.15, 0, 1)
						setColor(p, SPRUCE_D:Lerp(SPRUCE_L, t))
					end
					stats.recolored += 1
				end
			elseif isGreen(p.Color) and (underWhole(p) or (p:IsDescendantOf(V6) and inRing(p.Position)) or p:IsDescendantOf(workspace.Map.Bases)) then
				if p.Parent.Name == "BaseplateChecker" then
					setColor(p, lum(p.Color) > 0.52 and SNOW or Color3.fromRGB(208, 224, 244))
				else
					setColor(p, snowTone(p.Color))
				end
				stats.recolored += 1
			end
		end
	end
end

-- paths / plaza paving / entrance (warm light ground tiles) → packed snow; violet border trim stays
local function warmGround(p)
	local r, g, b = rgb(p.Color)
	return r >= b and lum(p.Color) > 0.55
end
for _, f in ipairs({ Lobby.Paths, Lobby.Plaza.Paving, Lobby.EntrancePath }) do
	for _, p in ipairs(f:GetDescendants()) do
		if p:IsA("BasePart") and p:GetAttribute("XmasOrigColor") == nil and warmGround(p) then
			local t = math.clamp((lum(p.Color) - 0.6) / 0.3, 0, 1)
			setColor(p, Color3.fromRGB(218, 229, 243):Lerp(Color3.fromRGB(240, 245, 251), t))
			stats.recolored += 1
		end
	end
end
task.wait()

---------------------------------------------------------------- 2. snow caps
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude
rp.FilterDescendantsInstances = { decor }

local function mk(size, cf, color, parent, shadow)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.CastShadow = shadow or false
	p.Material = Enum.Material.Plastic
	p.MaterialVariant = "Studs"
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Color = color or SNOW
	p.Size, p.CFrame = size, cf
	p.Parent = parent
	return p
end

-- which local axis points up, and its sign
local function upAxis(p)
	local cf = p.CFrame
	local best, axis, sign = -1, "Y", 1
	for _, a in ipairs({ { "X", cf.RightVector }, { "Y", cf.UpVector }, { "Z", cf.LookVector } }) do
		local d = a[2].Y
		if math.abs(d) > best then best, axis, sign = math.abs(d), a[1], d > 0 and 1 or -1 end
	end
	return axis, sign, best
end

local rng = Random.new(1225)
local function cap(p, opts)
	opts = opts or {}
	local axis, sign, flat = upAxis(p)
	if flat < (opts.minFlat or 0.95) then return end
	local s = p.Size
	local h = axis == "X" and s.X or axis == "Y" and s.Y or s.Z
	local fa, fb = (axis == "X" and s.Y or s.X), (axis == "Z" and s.Y or s.Z)
	if fa * fb < (opts.minArea or 0.5) then return end
	local localUp = (axis == "X" and Vector3.xAxis or axis == "Y" and Vector3.yAxis or Vector3.zAxis) * sign
	local top = p.CFrame:PointToWorldSpace(localUp * h / 2)
	-- exposed? cast down onto the top centre
	local hit = workspace:Raycast(top + Vector3.new(0, 8, 0), Vector3.new(0, -8.2, 0), rp)
	if not hit or hit.Instance ~= p then return end
	local t = opts.thick or math.clamp(math.min(fa, fb) * 0.12, 0.3, 1.1)
	local over = opts.over or 0.25
	local size = axis == "X" and Vector3.new(t, fa + over, fb + over)
		or axis == "Y" and Vector3.new(fa + over, t, fb + over)
		or Vector3.new(fa + over, fb + over, t)
	local cf = p.CFrame * CFrame.new(localUp * (h / 2 + t / 2 - 0.02))
	local c = mk(size, cf, SNOW, opts.parent or capsModel, math.max(fa, fb) > 6)
	stats.caps += 1
	-- drips hanging over an edge
	for _ = 1, (opts.drips or 0) do
		if math.max(fa, fb) < 3 then break end
		local edge = rng:NextInteger(1, 4)
		local u = rng:NextNumber(-0.4, 0.4)
		local dw, dh = rng:NextNumber(0.5, 1.1), rng:NextNumber(0.7, 1.5)
		local hx, hz = (fa + over) / 2, (fb + over) / 2
		local off = edge == 1 and Vector3.new(hx - 0.2, 0, u * fb) or edge == 2 and Vector3.new(-hx + 0.2, 0, u * fb)
			or edge == 3 and Vector3.new(u * fa, 0, hz - 0.2) or Vector3.new(u * fa, 0, -hz + 0.2)
		local wp = c.Position + Vector3.new(off.X, -t / 2 - dh / 2 + 0.25, off.Z)
		mk(Vector3.new(dw, dh, dw), CFrame.new(wp), SNOW, opts.parent or capsModel)
		stats.drips += 1
	end
	return c
end

-- trees: snow on every exposed foliage layer
for _, f in ipairs({ Lobby.Deco, Lobby.Props }) do
	for _, m in ipairs(f:GetChildren()) do
		if m.Name:find("^Tree_") then
			for _, p in ipairs(m:GetDescendants()) do
				if p:IsA("BasePart") and not TRUNK[p.BrickColor.Name] then cap(p, { drips = 1, over = 0.4, minArea = 6 }) end
			end
		end
	end
end
task.wait()
-- shop roofs (tilted striped canopy) + front-edge drips
for _, shop in ipairs({ Lobby.Shops.Shop_ItemShop, Lobby.Shops.Shop_Cosmetics }) do
	for _, p in ipairs(shop:GetChildren()) do
		if p:IsA("BasePart") and p.Name == "RoofStripe" then cap(p, { minFlat = 0.9, thick = 0.45, over = 0.12, drips = 1 }) end
	end
end
-- spawn portal, lamps, crates, barrel, benches, base fences: exposed tops
local function capAll(root, opts)
	for _, p in ipairs(root:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 0.3 and p.Material ~= Enum.Material.Neon
			and p.Material ~= Enum.Material.ForceField and not p:IsA("SpawnLocation") then
			if (p.Position.Y + p.Size.Y / 2) > (opts.minTop or 1.5) then cap(p, opts) end
		end
	end
end
capAll(Lobby.SpawnPortal, { minArea = 4, drips = 1, minTop = 6 })
capAll(Lobby.Decor.Lamps, { minArea = 0.8, minTop = 8 })
for _, m in ipairs(Lobby.Props:GetChildren()) do
	if m.Name == "Lamp_Post_Lantern" then capAll(m, { minArea = 0.8, minTop = 8 })
	elseif m.Name:find("Crate") or m.Name:find("Barrel") or m.Name:find("Bench") then capAll(m, { minArea = 2 }) end
end
capAll(Lobby.Decor.Benches, { minArea = 3 })
task.wait()
for _, b in ipairs(workspace.Map.Bases:GetChildren()) do
	local fence = b:FindFirstChild("Fence", true)
	if fence then
		for _, p in ipairs(fence:GetDescendants()) do
			if p:IsA("BasePart") and p.Transparency < 0.3 and math.max(p.Size.X, p.Size.Z) >= 3 then cap(p, { minArea = 1, thick = 0.3, over = 0.15 }) end
		end
	end
end

---------------------------------------------------------------- 3. lobby sparkle FX → icy white
local fx = V6:FindFirstChild("AmbientFX") and V6.AmbientFX:FindFirstChild("Lobby_Petals")
if fx then
	for _, e in ipairs(fx:GetChildren()) do
		if e:IsA("ParticleEmitter") and e:GetAttribute("XmasOrigColor") == nil then
			e:SetAttribute("XmasOrigColor", e.Color)
			e.Color = ColorSequence.new(Color3.fromRGB(235, 245, 255))
		end
	end
end

return ("recolored=%d caps=%d drips=%d"):format(stats.recolored, stats.caps, stats.drips)
