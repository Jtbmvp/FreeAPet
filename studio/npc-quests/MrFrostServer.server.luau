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
-- (2026-12-18) right claw arm on its own anchored ClawRoot (BuildVillainProps): every few seconds he leans in,
-- raises the claw at you and puffs frost from it
local clawRoot = model:FindFirstChild("ClawRoot") :: BasePart?
local clawOffset = clawRoot and base:ToObjectSpace(clawRoot.CFrame)
local puff = clawRoot and clawRoot:FindFirstChild("FrostPuff", true) :: ParticleEmitter?

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

task.spawn(function()
	local t0 = os.clock()
	local last = t0
	local tilt, yaw, tiltGoal, yawGoal = 0, 0, 0, 0
	local holdUntil, nextTilt = 0, t0 + rng:NextNumber(3, 6)
	local nextClaw, puffed = t0 + rng:NextNumber(2, 4), false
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
		-- claw gesture: up 0.9 s, hold 1.4 s (frost puff), down 1.1 s
		local c = 0
		if now >= nextClaw then
			local p = now - nextClaw
			if p < 0.9 then
				c = smooth(p / 0.9)
			elseif p < 2.3 then
				c = 1
				if not puffed and puff then
					puffed = true
					puff:Emit(28)
				end
			elseif p < 3.4 then
				c = 1 - smooth((p - 2.3) / 1.1)
			else
				nextClaw, puffed = now + rng:NextNumber(5, 9), false
			end
		end
		local body = base
			* CFrame.new(0, (math.sin(t * 1.1) - 1) * 0.02, 0) -- breath: only sinks
			* CFrame.Angles(math.sin(t * 0.37) * rad(1.6) - rad(3.5) * c, 0, math.sin(t * 0.55) * rad(3))
		root.CFrame = body
		headRoot.CFrame = body * headOffset * CFrame.Angles(0, yaw, tilt)
		if clawRoot and clawOffset then
			local grasp = c * math.sin(now * 9) * rad(3) -- twitchy fingers while the claw is up
			clawRoot.CFrame = body * clawOffset * CFrame.Angles(rad(4) * math.sin(t * 0.9) + rad(42) * c + grasp, rad(18) * c, 0)
		end
		task.wait(1 / 20)
	end
end)
