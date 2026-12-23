--!nonstrict
-- CLIENT. A small gesture for each of the four quest NPCs when they ask, when you accept and when they thank you.
-- Their own scripts keep the pose, the props and the look at the player (Motor6D.C0); this only adds
-- Motor6D.Transform on top and takes it away again. The hand that holds a rod or a canteen never moves.
local RunService = game:GetService("RunService")
local Gestures = { clips = {} }
local JOINTS = { right = "Right Shoulder", left = "Left Shoulder", head = "Neck" }
local sin, v3 = math.sin, Vector3.new
local function nod(t: number, speed: number): number return -13 * math.max(0, sin(t * speed)) end

-- Degrees in the body's own space, added to the pose: x = arm forward and up / head up, y = turn to its left, z = right arm out / left arm in.
Gestures.clips.Fisherman = {
	offer = { seconds = 2.2, pose = function(t) return { left = v3(34 + 7 * sin(t * 5), 0, -26), head = v3(-5, 0, 5 * sin(t * 4)) } end }, -- an open hand: all gone
	accepted = { seconds = 1.9, pose = function(t) return { left = v3(72 + 16 * sin(t * 11), 0, 0), head = v3(6, 0, 0) } end }, -- shakes a fist at the wolf
	thanks = { seconds = 2.6, pose = function(t) return { left = v3(104, 0, -18 + 20 * sin(t * 10)), head = v3(6, 0, 6 * sin(t * 5)) } end }, -- waves
}
Gestures.clips["Thirsty Man"] = {
	offer = { seconds = 2.8, pose = function(t) return { left = v3(52 + 4 * sin(t * 17), 0, 0), head = v3(7, 0, 0) } end }, -- a shaking hand reaches out
	accepted = { seconds = 2, pose = function(t) return { left = v3(24, 0, -10), head = v3(nod(t, 5), 0, 0) } end },
	thanks = { seconds = 2.8, pose = function(t) return { left = v3(118, 0, -14 + 18 * sin(t * 9)), head = v3(8, 0, 5 * sin(t * 4.5)) } end },
}
Gestures.clips["Ice Fisherman"] = {
	offer = { seconds = 2, pose = function(t) return { left = v3(62, -34, 0), head = v3(-4, 0, 6 * sin(t * 6)) } end }, -- shh!
	accepted = { seconds = 2, pose = function(t) return { left = v3(26, 0, -16), head = v3(nod(t, 5), 0, 0) } end },
	thanks = { seconds = 2.6, pose = function(t) return { left = v3(88, 0, -26 + 18 * sin(t * 10)), head = v3(8, 0, 6 * sin(t * 5)) } end },
}
Gestures.clips["Old Man"] = {
	offer = { seconds = 2, pose = function(t) return { right = v3(8, -48, 34 + 14 * sin(t * 8)), head = v3(4, 0, 6 * sin(t * 4)) } end }, -- waves the question away
	accepted = { seconds = 2.1, pose = function(t) return { right = v3(26, -40, 10), head = v3(nod(t, 5), 0, 0) } end },
	thanks = { seconds = 2.6, pose = function(t) return { right = v3(70, -44, 14 * sin(t * 9)), head = v3(8, 0, 7 * sin(t * 4.5)) } end },
}

-- Which gesture belongs to a page the server just sent; before = the page shown until now.
function Gestures.of(node: string, before: string?): string?
	if node == "offer" or node == "accepted" then return node end
	return if node == "menu" and before == "ready" then "thanks" else nil
end

local current: any = nil
local function rest(g: any)
	for _, joint in g.joints do joint.Transform = CFrame.identity end
end
function Gestures.stop()
	if not current then return end
	current.connection:Disconnect()
	rest(current)
	current = nil
end

function Gestures.play(model: Model?, npc: string, kind: string?): boolean
	local clip = kind and Gestures.clips[npc] and Gestures.clips[npc][kind]
	if not clip or not model then return false end
	Gestures.stop()
	local g = { joints = {}, t = 0 }
	for key, name in JOINTS do
		local joint = model:FindFirstChild(name, true)
		if joint and joint:IsA("Motor6D") then g.joints[key] = joint end
	end
	g.connection = RunService.PreSimulation:Connect(function(dt)
		g.t += dt
		if g.t >= clip.seconds then Gestures.stop() return end
		local k = math.clamp(math.min(g.t, clip.seconds - g.t) / 0.4, 0, 1)
		k = k * k * (3 - 2 * k)
		local pose = clip.pose(g.t)
		for key, joint in g.joints do
			local v = (pose[key] or Vector3.zero) * k
			local frame = joint.C0.Rotation -- includes the pose its own script gives it
			joint.Transform = frame:Inverse() * CFrame.fromEulerAnglesYXZ(math.rad(v.X), math.rad(v.Y), math.rad(v.Z)) * frame
		end
	end)
	current = g
	return true
end

return Gestures
