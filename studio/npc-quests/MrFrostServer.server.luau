--!nonstrict
-- ServerScriptService.MrFrostServer (2026-12-18): Mr. Frost, the snow biome villain in the igloo
-- (Map.Interiors.IglooInterior.QuestNpc, built by BuildMrFrost). No quest, no reward, no boss fight:
-- this only adds the "Talk" prompt (the menacing dialogue is client-side, MrFrostClient) and his idle.
-- Idle: slow menacing sway pivoting on the FLOOR (the root is at his base, so he never lifts off), a breath
-- that only sinks, and now and then a slow head tilt (HeadRoot carries head + hat).
local Workspace = game:GetService("Workspace")

local room = Workspace:WaitForChild("Map"):WaitForChild("Interiors"):WaitForChild("IglooInterior")
local model = room:WaitForChild("QuestNpc")
local root = model:WaitForChild("HumanoidRootPart") :: BasePart
local headRoot = model:WaitForChild("HeadRoot") :: BasePart

local prompt = root:FindFirstChild("TalkPrompt") :: ProximityPrompt?
if not prompt then
	local p = Instance.new("ProximityPrompt")
	p.Name = "TalkPrompt"
	p.ActionText = "Talk"
	p.ObjectText = "Mr. Frost"
	p.KeyboardKeyCode = Enum.KeyCode.E
	p.HoldDuration = 0
	p.MaxActivationDistance = 10
	p.RequiresLineOfSight = false
	p.UIOffset = Vector2.new(0, 60)
	p.Parent = root
end

local base = root.CFrame -- built on the floor; never derived from the swayed pose
local headOffset = base:ToObjectSpace(headRoot.CFrame)
local rng = Random.new()
local rad = math.rad

task.spawn(function()
	local t0 = os.clock()
	local last = t0
	local tilt, yaw, tiltGoal, yawGoal = 0, 0, 0, 0
	local holdUntil, nextTilt = 0, t0 + rng:NextNumber(3, 6)
	while root.Parent and headRoot.Parent do
		local now = os.clock()
		local dt = now - last
		last = now
		local t = now - t0
		if now >= nextTilt and tiltGoal == 0 then -- lean the head, hold, return
			tiltGoal = rad(rng:NextNumber(13, 18)) * (if rng:NextNumber() < 0.5 then -1 else 1)
			yawGoal = rad(rng:NextNumber(-12, 12))
			holdUntil = now + rng:NextNumber(1.8, 2.6)
		elseif tiltGoal ~= 0 and now >= holdUntil then
			tiltGoal, yawGoal = 0, 0
			nextTilt = now + rng:NextNumber(5, 9)
		end
		local a = 1 - math.exp(-dt * 2.2)
		tilt += (tiltGoal - tilt) * a
		yaw += (yawGoal - yaw) * a
		local body = base
			* CFrame.new(0, (math.sin(t * 1.1) - 1) * 0.02, 0) -- breath: only sinks
			* CFrame.Angles(math.sin(t * 0.37) * rad(1.2), 0, math.sin(t * 0.55) * rad(2.2))
		root.CFrame = body
		headRoot.CFrame = body * headOffset * CFrame.Angles(0, yaw, tilt)
		task.wait(1 / 20)
	end
end)
