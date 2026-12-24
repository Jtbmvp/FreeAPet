--!nonstrict
-- Studio build script (run once in Edit with execute_luau; idempotent). 2026-12-18.
-- Props for the villain idles (ReplicatedStorage.Villains.VillainIdle / MrFrostServer):
--   Bram: a big axe welded to his Right Arm, resting on his shoulder in REST.Cabin (the stump axe of the lair goes away)
--   Old Mummy: 4 loose bandage strips (Weld "BandageWeld", fluttered by the client) + "VillainDust" emitters
--   Sir Gareth: his Solar Knight sword leaves the hip accessory and is welded to his Right Arm, point down, REST.Castle
--   Mr. Frost: his right claw arm is re-welded to an anchored "ClawRoot" (MrFrostServer moves it) + "FrostPuff" emitter
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Idle = require(ReplicatedStorage.Villains.VillainIdle)
local Interiors = workspace.Map.Interiors

local function prop(parent, props)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, false, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in props do
		p[k] = v
	end
	p.Parent = parent
	return p
end

local function weld(name, part0, part1, c0)
	local w = Instance.new("Weld")
	w.Name, w.Part0, w.Part1, w.C0 = name, part0, part1, c0
	w.Parent = part1
	return w
end

-- the Right Arm's CFrame in torso space for a rest rotation (Motor6D: arm = torso * C0 * C1:Inverse())
local function armInTorso(model, rot)
	local m = model.Torso["Right Shoulder"]
	return Idle.c0(m.C0, rot) * m.C1:Inverse()
end

local function dustEmitter(parent, pos, color)
	local a = Instance.new("Attachment")
	a.Name = "DustAttachment"
	a.Position = pos
	a.Parent = parent
	local e = Instance.new("ParticleEmitter")
	e.Name = "VillainDust"
	e.Rate = 0
	e.Color = ColorSequence.new(color)
	e.LightEmission = 0
	e.Lifetime = NumberRange.new(1.2, 2)
	e.Speed = NumberRange.new(0.6, 1.6)
	e.SpreadAngle = Vector2.new(70, 70)
	e.Acceleration = Vector3.new(0, -1.2, 0)
	e.Drag = 1.5
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0.7) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-40, 40)
	e.Parent = a
	return e
end

local out = {}

-- Bram ---------------------------------------------------------------------------------------------------------
do
	local room = Interiors.CabinInterior
	local npc = room.QuestNpc
	for _, n in { "AxeHandle", "AxeHead", "AxeEdge" } do -- the axe now lives in his hand
		local p = room.VillainLair:FindFirstChild(n)
		if p then
			p:Destroy()
		end
	end
	local old = npc:FindFirstChild("BramAxe")
	if old then
		old:Destroy()
	end
	local axe = Instance.new("Model")
	axe.Name = "BramAxe"
	axe.Parent = npc
	-- v2 (2026-12-19): axe standing head-down on the floor in front of him, the handle's top between his two fists
	-- (REST.Cabin); welded to the Right Arm so the slow lift-and-drop carries it. Floor = 3 studs under the torso.
	local arm = armInTorso(npc, Idle.REST.Cabin.rs)
	local ls = npc.Torso["Left Shoulder"]
	local armL = Idle.c0(ls.C0, Idle.REST.Cabin.ls) * ls.C1:Inverse()
	local mid = ((arm * Vector3.new(0, -0.9, 0)) + (armL * Vector3.new(0, -0.9, 0))) / 2
	local top = mid + Vector3.new(0, 0.3, 0) -- pommel just above the fists
	local len = top.Y + 3 -- down to the floor
	local handleCF = CFrame.new(top - Vector3.new(0, len / 2, 0)) -- vertical, blade to his right (+X)
	local handle = prop(axe, { Name = "Handle", Size = Vector3.new(0.26, len, 0.26), Material = Enum.Material.Wood, Color = Color3.fromRGB(110, 72, 40) })
	weld("AxeWeld", npc["Right Arm"], handle, arm:Inverse() * handleCF)
	local function piece(name, size, mat, color, cf)
		local p = prop(axe, { Name = name, Size = size, Material = mat, Color = color })
		weld("AxeWeld", handle, p, cf)
		return p
	end
	local headY = -len / 2 + 0.4 -- the head's bottom face sits on the floor
	piece("Pommel", Vector3.new(0.36, 0.22, 0.36), Enum.Material.Wood, Color3.fromRGB(80, 50, 30), CFrame.new(0, len / 2 - 0.05, 0))
	piece("Wrap", Vector3.new(0.32, 0.7, 0.32), Enum.Material.Fabric, Color3.fromRGB(60, 40, 30), CFrame.new(0, len / 2 - 0.55, 0))
	local head = piece("Head", Vector3.new(1.2, 0.8, 0.18), Enum.Material.Metal, Color3.fromRGB(70, 70, 76), CFrame.new(0.5, headY, 0))
	piece("Edge", Vector3.new(0.14, 0.86, 0.2), Enum.Material.Metal, Color3.fromRGB(175, 55, 45), CFrame.new(1.12, headY, 0))
	piece("Back", Vector3.new(0.34, 0.42, 0.22), Enum.Material.Metal, Color3.fromRGB(55, 55, 60), CFrame.new(-0.27, headY, 0))
	local thud = dustEmitter(head, Vector3.new(-0.2, -0.4, 0), Color3.fromRGB(150, 120, 90)) -- thud dust on the floor
	thud.SpreadAngle = Vector2.new(80, 10)
	thud.EmissionDirection = Enum.NormalId.Top
	table.insert(out, "Bram axe v2 ok, handle " .. string.format("%.2f", len))
end

-- Old Mummy ----------------------------------------------------------------------------------------------------
do
	local npc = Interiors.PyramidInterior.QuestNpc
	for _, d in npc:GetDescendants() do
		if d.Name == "Bandage" or d.Name == "DustAttachment" then
			d:Destroy()
		end
	end
	local cloth = Color3.fromRGB(205, 192, 160)
	-- arms are horizontal in REST.Pyramid, so arm-local +Z hangs down; strips hang from the arm's lower face
	for _, side in { "Right Arm", "Left Arm" } do
		local arm = npc[side]
		for i, spec in { { -0.6, 1.3, 0.15 }, { 0.2, 0.9, -0.2 } } do
			local len = spec[2]
			local s = prop(npc, { Name = "Bandage", Size = Vector3.new(0.22, 0.04, len), Material = Enum.Material.Fabric, Color = cloth:Lerp(Color3.fromRGB(150, 135, 105), i * 0.25) })
			local w = weld("BandageWeld", arm, s, CFrame.new(spec[3], spec[1], 0.5))
			w.C1 = CFrame.new(0, 0, -len / 2) -- pivot at the strip's top
		end
		dustEmitter(arm, Vector3.new(0, -0.4, 0.2), Color3.fromRGB(196, 170, 120))
	end
	dustEmitter(npc.Head, Vector3.new(0, 0.4, 0), Color3.fromRGB(196, 170, 120))
	table.insert(out, "Mummy bandages + dust ok")
end

-- Sir Gareth ---------------------------------------------------------------------------------------------------
do
	local npc = Interiors.CastleInterior.QuestNpc
	local handle = npc:FindFirstChild("GhostSword")
	if not handle then
		local acc = npc:FindFirstChild("Accessory (Solar Knight SwordAccessory)")
		handle = acc.Handle
		handle.Parent = npc
		handle.Name = "GhostSword"
		acc:Destroy()
	end
	for _, d in handle:GetChildren() do
		if d:IsA("JointInstance") or d:IsA("Attachment") then
			d:Destroy()
		end
	end
	handle.Anchored, handle.CanCollide, handle.CanQuery, handle.CanTouch, handle.Massless = false, false, false, false, true
	-- mesh: blade towards handle-local +Z, tilted 18 deg down; hilt at -Z, grip ~1.4 studs from the centre
	local blade = Vector3.new(0, -math.sin(math.rad(18)), math.cos(math.rad(18)))
	local gripLocal = -blade * 1.45
	local localBasis = CFrame.fromMatrix(Vector3.zero, Vector3.xAxis, blade, Vector3.xAxis:Cross(blade))
	local wanted = CFrame.fromMatrix(Vector3.zero, Vector3.zAxis, -Vector3.yAxis, Vector3.zAxis:Cross(-Vector3.yAxis)) -- flat faces forward, point down
	local rot = wanted * localBasis:Inverse()
	local arm = armInTorso(npc, Idle.REST.Castle.rs)
	local hand = arm * Vector3.new(0, -0.85, 0)
	local swordCF = CFrame.new(hand - rot * gripLocal) * rot
	weld("SwordWeld", npc["Right Arm"], handle, arm:Inverse() * swordCF)
	table.insert(out, "Gareth sword ok")
end

-- Mr. Frost ----------------------------------------------------------------------------------------------------
do
	local npc = Interiors.IglooInterior.QuestNpc
	local root = npc.HumanoidRootPart
	local claw = npc:FindFirstChild("ClawRoot")
	if not claw then
		claw = Instance.new("Part")
		claw.Name = "ClawRoot"
		claw.Size = Vector3.new(0.2, 0.2, 0.2)
		claw.Transparency = 1
		claw.Anchored, claw.CanCollide, claw.CanQuery, claw.CanTouch = true, false, false, false
		claw.CFrame = root.CFrame * CFrame.new(1.0, 4.0, -0.05)
		claw.Parent = npc
		local n = 0
		for _, w in npc:GetDescendants() do
			local p1 = w:IsA("WeldConstraint") and w.Part0 == root and w.Part1
			if p1 and table.find({ "Arm", "Claw", "ClawFrost", "Twig" }, p1.Name) then
				local l = root.CFrame:PointToObjectSpace(p1.Position)
				if l.X > 1.1 and l.Y > 3.4 and l.Y < 4.8 then
					w.Part0 = claw
					n += 1
				end
			end
		end
		local a = Instance.new("Attachment")
		a.Name = "ClawTip"
		a.Position = Vector3.new(1.25, 0.1, -1.55)
		a.Parent = claw
		local e = Instance.new("ParticleEmitter")
		e.Name = "FrostPuff"
		e.Rate = 0
		e.Color = ColorSequence.new(Color3.fromRGB(200, 235, 255))
		e.LightEmission = 0.4
		e.Lifetime = NumberRange.new(0.8, 1.4)
		e.Speed = NumberRange.new(2, 4)
		e.SpreadAngle = Vector2.new(35, 35)
		e.EmissionDirection = Enum.NormalId.Front
		e.Drag = 3
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1.4) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
		e.Rotation = NumberRange.new(0, 360)
		e.Parent = a
		table.insert(out, "Frost claw rewired: " .. n)
	end
end

return table.concat(out, "\n")
