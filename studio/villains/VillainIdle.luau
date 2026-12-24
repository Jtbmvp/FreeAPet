--!nonstrict
-- ReplicatedStorage.Villains.VillainIdle (2026-12-18): procedural idles of the R6 villains, run on every client by
-- VillainClient (smooth, no network, no animation assets):
--   Bram (Cabin)        both fists on his axe (head on the floor), slow breath, head turns, slow lift-and-thud
--   Old Mummy (Pyramid) arms outstretched, slow sway, fluttering bandages, head tilts and lurches that shake off dust
--   Sir Gareth (Castle) floats and bobs, sword held point-down in front, slowly raises it at you, ghostly flicker
-- Only local writes: Motor6D.C0, the bandage welds and LocalTransparencyModifier. The neck gets an idle offset that
-- VillainClient adds to its look-at; it fades out while you talk to him so the eye contact stays clean, and the
-- gestures shrink while talking. REST poses are shared with BuildVillainProps (the axe / sword welds are made for them).
local M = {}
local rad, sin, pi = math.rad, math.sin, math.pi
local rng = Random.new()

M.REST = {
	Cabin = { rs = Vector3.new(45, 0, -40), ls = Vector3.new(45, 0, 40) }, -- both fists on the axe handle in front
	Pyramid = { rs = Vector3.new(84, 0, 6), ls = Vector3.new(84, 0, -6) },
	Castle = { rs = Vector3.new(68, 0, -14), ls = Vector3.new(68, 0, 14) },
}

local function R(v: Vector3): CFrame
	return CFrame.fromEulerAnglesXYZ(rad(v.X), rad(v.Y), rad(v.Z))
end

-- C0 that turns the joint by rot (degrees, in the parent part's space) about its own pivot, plus an offset
function M.c0(base: CFrame, rot: Vector3, offset: Vector3?): CFrame
	return CFrame.new(base.Position + (offset or Vector3.zero)) * R(rot) * base.Rotation
end

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- 0 -> 1 over [a, b], hold, 1 -> 0 over [c, d]
local function env(p: number, a: number, b: number, c: number, d: number): number
	if p <= a or p >= d then
		return 0
	elseif p < b then
		return smooth((p - a) / (b - a))
	elseif p <= c then
		return 1
	end
	return 1 - smooth((p - c) / (d - c))
end

local GESTURES = {
	Cabin = { gap = { 4, 8 }, list = { { "lift", 5, 2.8 }, { "look", 4, 3.8 } } },
	Pyramid = { gap = { 4, 8 }, list = { { "tilt", 5, 3.2 }, { "lurch", 3, 2.4 } } },
	Castle = { gap = { 6, 11 }, list = { { "raise", 6, 6.6 }, { "turn", 3, 4 } } },
}

function M.rig(id: string, model: Model)
	local torso = model:FindFirstChild("Torso")
	local hrp = model:FindFirstChild("HumanoidRootPart")
	if not (torso and hrp and M.REST[id]) then
		return nil
	end
	local j = {
		root = hrp:FindFirstChild("RootJoint"),
		rs = torso:FindFirstChild("Right Shoulder"),
		ls = torso:FindFirstChild("Left Shoulder"),
		rh = torso:FindFirstChild("Right Hip"),
		lh = torso:FindFirstChild("Left Hip"),
	}
	for _, m in j do
		if not m:IsA("Motor6D") then
			return nil
		end
	end
	local rig = { id = id, j = j, base = {}, t0 = os.clock() - rng:NextNumber(0, 20), talk = 0, g = nil, gt = 0, gd = 0 }
	for k, m in j do
		rig.base[k] = m.C0
	end
	rig.nextG = os.clock() + rng:NextNumber(2, 5)
	rig.strips = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Weld") and d.Name == "BandageWeld" then
			table.insert(rig.strips, { weld = d, base = d.C0, phase = rng:NextNumber(0, 2 * pi) })
		end
	end
	rig.dust = {}
	for _, d in model:GetDescendants() do
		if d:IsA("ParticleEmitter") and d.Name == "VillainDust" then
			table.insert(rig.dust, d)
		end
	end
	if id == "Castle" then
		rig.parts = {}
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d ~= hrp then
				table.insert(rig.parts, d)
			end
		end
		rig.glitchUntil, rig.nextGlitch = 0, os.clock() + 1
	end
	return rig
end

local function schedule(rig, now: number)
	if rig.g and now - rig.gt >= rig.gd then
		rig.g = nil
		local gap = GESTURES[rig.id].gap
		rig.nextG = now + rng:NextNumber(gap[1], gap[2])
	end
	if not rig.g and now >= rig.nextG then
		local list, total = GESTURES[rig.id].list, 0
		for _, g in list do
			total += g[2]
		end
		local r = rng:NextNumber(0, total)
		for _, g in list do
			r -= g[2]
			if r <= 0 then
				rig.g, rig.gt, rig.gd = g[1], now, g[3]
				rig.side = if rng:NextNumber() < 0.5 then -1 else 1
				rig.started = true
				break
			end
		end
	end
end

local function dust(rig, n: number)
	for _, e in rig.dust do
		e:Emit(n)
	end
end

-- Bram (v2, 2026-12-19): stands still, both fists on the handle of his axe, which rests head-down on the floor in
-- front of him (BuildVillainProps welds it to the Right Arm for REST.Cabin). Slow menacing breath; now and then a slow
-- head turn, or he slowly lifts the axe and lets it drop back onto the floor with a thud of dust. No fast moves.
local function cabin(rig, t: number, p: number, k: number)
	local rest = M.REST.Cabin
	local b = sin(t * 1.3) -- slow breath, ~5 s
	local lean, lift, yaw = -2 - 1.2 * b, 0, 0
	if rig.g == "lift" then -- up 1.3 s, hold 0.4 s, drop in 0.18 s, settle
		lift = if p < 1.7 then env(p, 0, 1.3, 1.7, 99) * 22 else env(p, 0, 0, 1.7, 1.88) * 22
		if p >= 1.88 and not rig.thud then
			rig.thud = true
			dust(rig, 12)
		end
		lean -= env(p, 1.8, 1.95, 2.1, 2.8) * 2 -- small forward nod on the impact
	elseif rig.g == "look" then -- slow head turn to one side and back
		yaw = env(p, 0, 1.2, 2.4, 3.8) * 25 * rig.side
	end
	if rig.g ~= "lift" then
		rig.thud = false
	end
	local j, base = rig.j, rig.base
	j.root.C0 = M.c0(base.root, Vector3.new(lean, 0, 0))
	j.rh.C0 = M.c0(base.rh, Vector3.new(-lean, 0, 0))
	j.lh.C0 = M.c0(base.lh, Vector3.new(-lean, 0, 0))
	local shrug = Vector3.new(0, 0.03 * b, 0)
	local arms = Vector3.new(lift * k - lean, 0, 0) -- arms counter the lean so the axe stays put on the floor
	j.rs.C0 = M.c0(base.rs, rest.rs + arms, shrug)
	j.ls.C0 = M.c0(base.ls, rest.ls + arms, shrug)
	return Vector3.new(-3 + 2 * b, yaw * k, 0)
end

-- Old Mummy: arms out, slow sway; bandage strips flutter; head tilts / lurches shake dust off
local function pyramid(rig, t: number, p: number, k: number)
	local rest = M.REST.Pyramid
	local sway = sin(t * 0.8)
	local lean, roll, reach, pitch, headRoll, yaw = -7, 5 * sway, 0, 0, 0, 0
	if rig.g == "tilt" then
		local e = env(p, 0, 0.9, 2.2, 3.2)
		headRoll, pitch, yaw = 26 * e * rig.side, -6 * e, 10 * e * rig.side
	elseif rig.g == "lurch" then
		local e = env(p, 0, 0.7, 1.2, 2.4)
		reach, lean = 14 * e, lean - 6 * e
	end
	if rig.started then
		rig.started = false
		dust(rig, if rig.g == "tilt" then 14 else 8)
	end
	local j, base = rig.j, rig.base
	j.root.C0 = M.c0(base.root, Vector3.new(lean, 0, roll))
	j.rh.C0 = M.c0(base.rh, Vector3.new(-lean, 0, -roll))
	j.lh.C0 = M.c0(base.lh, Vector3.new(-lean, 0, -roll))
	j.rs.C0 = M.c0(base.rs, rest.rs + Vector3.new(6 * sin(t * 1.25) + reach * k, 0, 3 * sin(t * 0.8 + 1)))
	j.ls.C0 = M.c0(base.ls, rest.ls + Vector3.new(6 * sin(t * 1.25 + 2.2) + reach * k, 0, -3 * sin(t * 0.8 + 1)))
	for _, s in rig.strips do
		s.weld.C0 = s.base * CFrame.Angles(rad(20 * sin(t * 3.1 + s.phase)), 0, rad(12 * sin(t * 2.3 + s.phase * 1.7)))
	end
	return Vector3.new(pitch, yaw, headRoll * k - roll * 0.5)
end

-- Sir Gareth: ghost knight. Floats, legs dangling, sword point-down in front (BuildVillainProps, REST.Castle);
-- slowly raises it to point at you; translucent flicker
local function castle(rig, t: number, p: number, k: number, now: number)
	local rest = M.REST.Castle
	local bob = sin(t * 1.05)
	local up = 0.55 + 0.28 * bob
	local lean, rsx, lsr, yaw = -3 + 1.5 * sin(t * 0.6), 0, 0, 0
	if rig.g == "raise" then
		local e = env(p, 0, 2.6, 4.2, 6.6)
		rsx, lsr, lean = 100 * e, e, lean + 4 * e
	elseif rig.g == "turn" then -- slow, eerie head turn and back
		yaw = env(p, 0, 1.4, 2.4, 4) * 28 * rig.side
	end
	local j, base = rig.j, rig.base
	j.root.C0 = M.c0(base.root, Vector3.new(lean, 0, 2 * sin(t * 0.45)), Vector3.new(0, up, 0))
	j.rh.C0 = M.c0(base.rh, Vector3.new(-10 + 5 * sin(t * 1.05 + 0.6), 0, 3))
	j.lh.C0 = M.c0(base.lh, Vector3.new(-10 + 5 * sin(t * 1.05 + 2.4), 0, -3))
	j.rs.C0 = M.c0(base.rs, rest.rs + Vector3.new(rsx * k, 0, 0))
	local lsRest = rest.ls:Lerp(Vector3.new(12, 0, -4), lsr * k)
	j.ls.C0 = M.c0(base.ls, lsRest + Vector3.new(2 * sin(t * 1.05), 0, 0))
	-- flicker: soft breathing translucency, now and then a short glitch
	if now >= rig.nextGlitch then
		rig.glitchUntil = now + rng:NextNumber(0.06, 0.16)
		rig.nextGlitch = now + rng:NextNumber(0.8, 3.5)
	end
	local a = if now < rig.glitchUntil then 0.6 else 0.14 + 0.09 * sin(t * 2.7)
	a *= 1 - 0.5 * rig.talk
	for _, part in rig.parts do
		part.LocalTransparencyModifier = a
	end
	return Vector3.new(-4 + 3 * sin(t * 0.7), yaw * k, 0)
end

-- One frame. talking: is the player talking to him right now. Returns the neck offset (pitch, yaw, roll degrees).
function M.step(rig, now: number, dt: number, talking: boolean): Vector3
	rig.talk += ((if talking then 1 else 0) - rig.talk) * (1 - math.exp(-dt * 4))
	schedule(rig, now)
	local k = 1 - 0.65 * rig.talk
	local t, p = now - rig.t0, now - rig.gt
	local neck
	if rig.id == "Cabin" then
		neck = cabin(rig, t, p, k)
	elseif rig.id == "Pyramid" then
		neck = pyramid(rig, t, p, k)
	else
		neck = castle(rig, t, p, k, now)
	end
	return neck * (1 - rig.talk)
end

return M
