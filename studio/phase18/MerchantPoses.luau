--!nonstrict
-- CLIENT. Brings the four merchants to life: a stance of their own with small habits, a head that follows the
-- player, a greeting when the player walks up or starts a visit, and a thank-you. Posed in code on the R6 joints,
-- no uploaded animations. Only Motor6D.Transform is written, on this screen; the joints themselves never change.
--   start()                          finds the merchants, also when they stream in later; calling it again does nothing
--   play(model, mood, kind) -> stop  a gesture on top: "greet" or "thanks". It never gives items: it runs after the server said yes
-- One copy lives in ReplicatedStorage (used by MerchantIdle and by the shop scene), so two never fight over a joint.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Poses = { clips = {}, idles = {}, rigs = {}, started = false }

-- The same places and moods as MerchantRegistry; a MerchantId attribute on the model wins.
Poses.MERCHANTS = {
	GnomBert = { near = Vector3.new(1434, 24, 3543), mood = "Cheerful" },
	Zahir = { near = Vector3.new(1351, -11, 4571), mood = "Confident" },
	Mori = { near = Vector3.new(568, 48, 4390), mood = "Practical" },
	Sebastian = { near = Vector3.new(-233, 74, 3503), mood = "Formal" },
}
Poses.SEE = 28 -- studs: the head follows the nearest player
Poses.GREET, Poses.LEAVE, Poses.AGAIN = 14, 24, 45 -- greets at 14 studs, once more after leaving (24) and 45 seconds
Poses.FAR = 150 -- from the camera: nothing moves beyond this
local YAW, UP, DOWN, BEHIND = math.rad(70), math.rad(30), math.rad(-32), math.rad(125)

local JOINTS = { root = "RootJoint", head = "Neck", right = "Right Shoulder", left = "Left Shoulder", rightLeg = "Right Hip", leftLeg = "Left Hip" }
local sin, abs, pi = math.sin, math.abs, math.pi
local v3 = Vector3.new

-- A pose, in degrees seen from the merchant. Arms and head are (x, y, z):
--   x: arm forward and up / head up;  y: turn to its left;  z: right arm out / left arm in
--   bow = lean forward from the hips, roll = lean to its left, hop = studs off the ground, rightLeg / leftLeg = leg forward
local FIELDS = { right = Vector3.zero, left = Vector3.zero, head = Vector3.zero, bow = 0, roll = 0, hop = 0, rightLeg = 0, leftLeg = 0 }

-- GESTURES: seconds and pose(t)
Poses.clips.Cheerful = { -- GnomBert: a bouncing wave, both arms up when you buy
	greet = { seconds = 2.3, pose = function(t) return { right = v3(0, 0, 150 + 20 * sin(t * 13)), left = v3(10, -20, -28), head = v3(4, 0, 9 * sin(t * 6.5)), roll = 5 * sin(t * 6.5), hop = abs(sin(t * 6.5)) * 0.3 } end },
	thanks = { seconds = 2.1, pose = function(t) return { right = v3(0, 0, 158 + 14 * sin(t * 16)), left = v3(0, 0, -158 + 14 * sin(t * 16)), head = v3(8, 0, 10 * sin(t * 8)), hop = abs(sin(t * 8)) * 0.45 } end },
}
Poses.clips.Confident = { -- Zahir: arms opened wide, then a hand on the heart and a slow bow
	greet = { seconds = 2.4, pose = function(t)
		if t < 1.25 then return { right = v3(48, 0, 58), left = v3(48, 0, -58), head = v3(8, 0, 0), bow = -5 } end
		return { right = v3(62, 52, 0), left = v3(25, 0, -48), head = v3(-10, 0, 0), bow = 13 }
	end },
	thanks = { seconds = 2.3, pose = function() return { right = v3(62, 52, 0), left = v3(10, 0, -22), head = v3(-14, 0, 0), bow = 12 } end },
}
Poses.clips.Practical = { -- Mori: a hand raised out of the cold and a nod; a short raised hand when you buy
	greet = { seconds = 2.2, pose = function(t) return { right = v3(128, 0, 22 + (if t < 1.2 then 12 * sin(t * 11) else 0)), left = v3(38, -42, 0), head = v3(-16 * math.max(0, sin((t - 1.1) * pi / 0.7)), 0, 0), bow = 3 } end },
	thanks = { seconds = 1.8, pose = function(t) return { right = v3(105, 0, 12), left = v3(20, -20, 0), head = v3(-18 * math.max(0, sin((t - 0.4) * pi / 0.6)), 0, 0) } end },
}
Poses.clips.Formal = { -- Sebastian: a butler's bow, arm across the waist, the other behind the back
	greet = { seconds = 2.3, pose = function(t)
		if t < 0.6 then return { right = v3(70, 0, 48), left = v3(-28, 0, 0), head = v3(4, 0, 0) } end -- the arm sweeps in from the side
		return { bow = 24, right = v3(42, 64, 0), left = v3(-34, 0, 0), head = v3(-8, 0, 0) }
	end },
	thanks = { seconds = 2.4, pose = function() return { bow = 32, right = v3(42, 66, 0), left = v3(-38, 0, 0), head = v3(-12, 0, 0) } end },
}

-- STANCES: rest(t) all the time; now and then one of the habits. habit = seconds, pose(t).
Poses.idles.Cheerful = { every = { 5, 9 }, -- GnomBert: rocks on his feet, hands on his belly
	rest = function(t) return { right = v3(26 + 2 * sin(t * 2.4), 36, 0), left = v3(26 + 2 * sin(t * 2.4), -36, 0), roll = 3.5 * sin(t * 1.7), head = v3(2 * sin(t * 2.4), 0, 5 * sin(t * 1.7 + 0.6)) } end,
	habits = {
		{ seconds = 1.7, pose = function(t) return { right = v3(150, 0, 14), left = v3(20, -30, 0), head = v3(8, 0, 6), hop = abs(sin(t * pi / 0.55)) * 0.35 } end }, -- happy hops
		{ seconds = 2.2, pose = function(t) return { right = v3(68, 34 + 7 * sin(t * 15), 0), left = v3(68, -34 + 7 * sin(t * 15), 0), head = v3(-6, 0, 4 * sin(t * 5)), bow = 6 } end }, -- rubs his hands
		{ seconds = 2.4, pose = function(t) return { right = v3(165, 32, 8 + 5 * sin(t * 13)), left = v3(20, -30, 0), head = v3(0, 0, -11), roll = -3 } end }, -- scratches under his hat
	},
}
Poses.idles.Confident = { every = { 6, 11 }, -- Zahir: arms folded, slow and sure
	rest = function(t) return { right = v3(66 + 1.5 * sin(t * 1.3), 50, 0), left = v3(58 + 1.5 * sin(t * 1.3), -50, 0), roll = 1.8 * sin(t * 0.7), bow = 1.2 * sin(t * 1.3), head = v3(3 + 1.5 * sin(t * 1.3), 0, 2 * sin(t * 0.7)) } end,
	habits = {
		{ seconds = 2.8, pose = function(t) return { right = v3(98, 48 + 4 * sin(t * 6), 0), left = v3(52, -52, 0), head = v3(5, 0, -5), roll = 2 } end }, -- strokes his beard, thinking
		{ seconds = 2.6, pose = function(t) return { right = v3(55, -12, 46 + 6 * sin(t * 2.4)), left = v3(14, -22, -30), head = v3(2, -14, 0), roll = -3 } end }, -- shows his goods
		{ seconds = 2.8, pose = function(t) return { right = v3(140, 38, 0), left = v3(8, -20, -30), head = v3(2, 26 * sin(t * 2.2), 0), bow = 5 } end }, -- shades his eyes and scans the desert
	},
}
Poses.idles.Practical = { every = { 4, 8 }, -- Mori: hugs himself against the cold and shivers a little
	rest = function(t)
		local shiver = 0.9 * sin(t * 31) * math.max(0, sin(t * 0.9))
		return { right = v3(46, 46 + shiver, 0), left = v3(54, -46 + shiver, 0), bow = 4 + 1.4 * sin(t * 1.6), roll = 1.2 * sin(t * 0.8), head = v3(-3 + 1.5 * sin(t * 1.6), 0, shiver) }
	end,
	habits = {
		{ seconds = 2.6, pose = function(t) return { right = v3(104, 36 + 6 * sin(t * 19), 0), left = v3(104, -36 + 6 * sin(t * 19), 0), head = v3(-10, 0, 0), bow = 7 } end }, -- blows on the hands and rubs them
		{ seconds = 2.2, pose = function(t) local s = sin(t * 8) return { right = v3(46, 46, 0), left = v3(54, -46, 0), rightLeg = 24 * math.max(0, s), leftLeg = 24 * math.max(0, -s), roll = -3 * s, hop = 0.05 * abs(s), bow = 4 } end }, -- stamps the feet warm
		{ seconds = 2, pose = function() return { right = v3(48, 0, 26), left = v3(54, -46, 0), head = v3(16, 14, 0), bow = -3 } end }, -- checks the sky
	},
}
Poses.idles.Formal = { every = { 6, 11 }, -- Sebastian: upright, one arm behind the back
	rest = function(t) return { right = v3(40 + 0.8 * sin(t * 1.2), 62, 0), left = v3(-26, 14, 0), bow = 0.8 * sin(t * 1.2), head = v3(2 + 0.8 * sin(t * 1.2), 0, 0) } end,
	habits = {
		{ seconds = 2, pose = function(t) return { right = v3(98, 50 + 5 * sin(t * 9), 0), left = v3(-26, 14, 0), head = v3(9, 0, 0) } end }, -- straightens his collar
		{ seconds = 2.6, pose = function() return { right = v3(40, 62, 0), left = v3(74, -40, 0), head = v3(-20, 10, 0), bow = 3 } end }, -- looks at a pocket watch
		{ seconds = 2.2, pose = function(t) return { right = v3(46, 40 + 16 * sin(t * 12), 0), left = v3(52, -50, 0), head = v3(-14, 8, 0), bow = 4 } end }, -- brushes dust off his sleeve
	},
}

local function mix(a: any, b: any, k: number): any
	local out = {}
	for name, none in FIELDS do
		local x = a[name] or none
		out[name] = x + ((b[name] or none) - x) * k
	end
	return out
end
Poses.mix = mix

local function fade(t: number, seconds: number, edge: number): number
	local k = math.clamp(math.min(t, seconds - t) / edge, 0, 1)
	return k * k * (3 - 2 * k)
end

local function turn(v: Vector3): CFrame
	return CFrame.fromEulerAnglesYXZ(math.rad(v.X), math.rad(v.Y), math.rad(v.Z))
end

-- Body-space movement of every joint. look = where the head points; steady = 1 keeps the head level while the body leans.
function Poses.solve(pose: any, look: CFrame?, steady: number?): { [string]: CFrame }
	local lean = CFrame.Angles(-math.rad(pose.bow or 0), 0, 0) * CFrame.Angles(0, 0, math.rad(pose.roll or 0))
	local back = lean:Inverse()
	return { -- the body turns around the hips and the legs stay upright under it
		root = CFrame.new(lean.UpVector - Vector3.yAxis + Vector3.new(0, pose.hop or 0, 0)) * lean,
		rightLeg = back * CFrame.Angles(math.rad(pose.rightLeg or 0), 0, 0),
		leftLeg = back * CFrame.Angles(math.rad(pose.leftLeg or 0), 0, 0),
		right = turn(pose.right or Vector3.zero),
		left = turn(pose.left or Vector3.zero),
		head = CFrame.identity:Lerp(back, steady or 0) * (look or CFrame.identity) * turn(pose.head or Vector3.zero),
	}
end

-- Yaw and pitch from the merchant to a point; straight ahead when it is behind the merchant.
function Poses.aim(offset: Vector3): (number, number)
	local yaw = math.atan2(-offset.X, -offset.Z)
	if abs(yaw) > BEHIND then return 0, 0 end
	return math.clamp(yaw, -YAW, YAW), math.clamp(math.atan2(offset.Y, Vector2.new(offset.X, offset.Z).Magnitude), DOWN, UP)
end

local function adopt(model: Model?, mood: string, id: string?): any
	if not model or not Poses.idles[mood] then return nil end
	local known = Poses.rigs[model]
	if known then return known end
	local joints: { [string]: Motor6D } = {}
	for key, name in JOINTS do
		local joint = model:FindFirstChild(name, true)
		if joint and joint:IsA("Motor6D") then joints[key] = joint end
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	for key in JOINTS do if not joints[key] then return nil end end -- not streamed in completely
	if not root then return nil end
	local random = Random.new()
	local rig = { model = model, id = id, mood = mood, joints = joints, root = root, random = random, t = random:NextNumber(0, 20), state = {},
		yaw = 0, pitch = 0, away = true, greeted = -math.huge, wait = random:NextNumber(2, 5), last = 0 }
	Poses.rigs[model] = rig
	return rig
end

local function headOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return if humanoid and humanoid.Health > 0 then character:FindFirstChild("Head") :: BasePart? else nil
end

local function gesture(rig: any, kind: string)
	local g = rig.gesture
	if g and g.kind == kind and g.t < g.clip.seconds * 0.5 then return g end -- already doing it
	g = { clip = Poses.clips[rig.mood][kind], kind = kind, t = 0 }
	rig.gesture, rig.habit = g, nil
	if kind == "greet" then rig.greeted = os.clock() end
	return g
end

local function step(rig: any, dt: number, calm: boolean)
	local me = Players.LocalPlayer
	local eyes = rig.root.CFrame * Vector3.new(0, 1.5, 0)
	local mine = me and headOf(me)
	local distance = if mine then (mine.Position - eyes).Magnitude else math.huge
	local talking = me ~= nil and me:GetAttribute("InDialog") == true and distance < Poses.LEAVE

	if distance > Poses.LEAVE then
		rig.away = true
	elseif distance < Poses.GREET and rig.away then
		rig.away = false
		if not talking and me:GetAttribute("InBattle") ~= true and os.clock() - rig.greeted > Poses.AGAIN then gesture(rig, "greet") end
	end

	-- stance, habit, gesture
	local idle = Poses.idles[rig.mood]
	rig.t += dt
	local pose = idle.rest(rig.t)
	if rig.habit then
		local h = rig.habit
		h.t += dt
		if h.t >= h.clip.seconds then
			rig.habit, rig.wait = nil, rig.random:NextNumber(idle.every[1], idle.every[2])
		else
			pose = mix(pose, h.clip.pose(h.t), fade(h.t, h.clip.seconds, 0.45))
		end
	elseif not rig.gesture and not calm then
		rig.wait -= dt
		if rig.wait <= 0 then
			local n = rig.random:NextInteger(1, #idle.habits - 1)
			if n >= rig.last then n += 1 end -- never the same one twice in a row
			rig.last = n
			rig.habit = { clip = idle.habits[n], t = 0 }
		end
	end
	local g, k = rig.gesture, 0
	if g then
		g.t += dt
		if g.t >= g.clip.seconds then
			rig.gesture = nil
		else
			k = fade(g.t, g.clip.seconds, 0.35)
			pose = mix(pose, g.clip.pose(g.t), k)
		end
	end
	if calm then pose.hop = 0 end
	rig.state = mix(rig.state, pose, 1 - math.exp(-20 * dt)) -- nothing ever jumps

	-- the head: the camera while greeting or thanking in a visit, the player who talks, or else the nearest one
	local target: Vector3? = nil
	if talking then
		target = if rig.gesture then Workspace.CurrentCamera.CFrame.Position else (mine :: BasePart).Position
	else
		local best = Poses.SEE
		for _, player in Players:GetPlayers() do
			local head = headOf(player)
			local d = head and (head.Position - eyes).Magnitude
			if d and d < best then best, target = d, head.Position end
		end
	end
	local yaw, pitch = 0, 0
	if target then yaw, pitch = Poses.aim(rig.root.CFrame:VectorToObjectSpace(target - eyes)) end
	local a = 1 - math.exp(-6 * dt)
	rig.yaw += (yaw - rig.yaw) * a
	rig.pitch += (pitch - rig.pitch) * a
	local free = 1 - 0.6 * k -- a bow takes the head with it
	local look = CFrame.fromEulerAnglesYXZ(rig.pitch * free, rig.yaw * free, 0)

	for key, movement in Poses.solve(rig.state, look, 1 - k) do
		local joint = rig.joints[key]
		local frame = joint.C0.Rotation -- joints have turned axes; the poses above do not
		joint.Transform = frame:Inverse() * movement * frame
	end
end

local running: RBXScriptConnection? = nil
local function run()
	if running then return end
	running = RunService.PreSimulation:Connect(function(dt)
		local camera = Workspace.CurrentCamera.CFrame.Position
		local calm = GuiService.ReducedMotionEnabled
		for model, rig in Poses.rigs do
			if not model:IsDescendantOf(Workspace) or not rig.root.Parent or not rig.joints.head.Parent then
				Poses.rigs[model] = nil -- streamed out or rebuilt; the search finds it again
			elseif (rig.root.Position - camera).Magnitude < Poses.FAR then
				step(rig, math.min(dt, 0.1), calm)
			end
		end
	end)
end

function Poses.find(id: string): Model?
	local def = Poses.MERCHANTS[id]
	local best, distance = nil, 10
	for _, model in Workspace:GetChildren() do
		local root = model:IsA("Model") and model:FindFirstChild("HumanoidRootPart")
		if root and not Players:GetPlayerFromCharacter(model) then
			local named = model:GetAttribute("MerchantId")
			if named == id then return model end
			local d = (root.Position - def.near).Magnitude
			if named == nil and d < distance then best, distance = model, d end
		end
	end
	return best
end

function Poses.start()
	if Poses.started or not RunService:IsRunning() then return end
	Poses.started = true
	run()
	task.spawn(function()
		while Poses.started do
			local have = {}
			for _, rig in Poses.rigs do if rig.id then have[rig.id] = true end end
			for id, def in Poses.MERCHANTS do
				if not have[id] then
					local rig = adopt(Poses.find(id), def.mood, id)
					if rig then rig.id = id end
				end
			end
			task.wait(1)
		end
	end)
end

function Poses.stop()
	Poses.started = false
	if running then running:Disconnect() running = nil end
	for _, rig in Poses.rigs do for _, joint in rig.joints do joint.Transform = CFrame.identity end end
	table.clear(Poses.rigs)
end

function Poses.play(model: Model?, mood: string, kind: string): () -> ()
	local rig = Poses.clips[mood] and Poses.clips[mood][kind] and adopt(model, mood)
	if not rig then return function() end end
	run()
	local g = gesture(rig, kind)
	return function()
		if rig.gesture == g then g.t = math.max(g.t, g.clip.seconds - 0.3) end -- ends softly
	end
end

-- What this merchant is doing: "greet", "thanks" or nil. For tests.
function Poses.doing(model: Model?): string?
	local rig = model and Poses.rigs[model]
	return if rig and rig.gesture then rig.gesture.kind else nil
end

return Poses
