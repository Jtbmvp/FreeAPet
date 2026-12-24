--!nonstrict
-- StarterPlayerScripts.MrFrostClient (2026-12-18): talking to Mr. Frost, the snow biome villain in the igloo.
-- A short menacing scene in CinematicDialogue (same as the outdoor NPCs). No quest, no reward, nothing saved,
-- so it runs on the client only. The prompt comes from MrFrostServer.
-- (2026-12-18) The lines live in ReplicatedStorage.Villains.VillainData.Igloo and the scene ends with the battle
-- challenge like the other villains (VillainScene: "Let's battle!" -> "BATTLE COMING SOON" toast, no battle yet).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local Cinematic = require(ReplicatedStorage:WaitForChild("CinematicDialogue"))
local Scene = require(ReplicatedStorage:WaitForChild("Villains"):WaitForChild("VillainScene"))

local busy = false
local dialogue: any = nil

local function play(model: Model)
	if busy then
		return
	end
	busy = true
	local focus = model:FindFirstChild("SnowHead") or model:FindFirstChild("Head")
	Scene.play("Igloo", model, focus, function(d)
		dialogue = d
	end)
	dialogue = nil
	busy = false
end

player:GetAttributeChangedSignal("InBattle"):Connect(function()
	if player:GetAttribute("InBattle") == true and dialogue then
		dialogue:close()
		dialogue = nil
	end
end)

task.spawn(function()
	local room = Workspace:WaitForChild("Map"):WaitForChild("Interiors"):WaitForChild("IglooInterior")
	local model = room:WaitForChild("QuestNpc") :: Model
	local prompt = model:WaitForChild("HumanoidRootPart"):WaitForChild("TalkPrompt") :: ProximityPrompt
	prompt.Triggered:Connect(function()
		play(model)
	end)

	-- (2026-12-22, B3) The whole pose has ONE owner, this client: the idle that MrFrostServer used to stream at
	-- 20 Hz (same formulas) plus the look-at while talking. Slow menacing sway pivoting on the FLOOR (the root is
	-- at his base, so he never lifts off), a breath that only sinks, now and then a slow head tilt, and every few
	-- seconds he leans in, raises the claw at you and puffs frost from it. HeadRoot carries head + hat.
	local root = model:WaitForChild("HumanoidRootPart") :: BasePart
	local headRoot = model:WaitForChild("HeadRoot") :: BasePart
	local clawRoot = model:WaitForChild("ClawRoot", 10) :: BasePart?
	local puff = clawRoot and clawRoot:FindFirstChild("FrostPuff", true) :: ParticleEmitter?
	local base = root.CFrame -- built on the floor; the server never moves it
	local headOffset = base:ToObjectSpace(headRoot.CFrame)
	local clawOffset = clawRoot and base:ToObjectSpace(clawRoot.CFrame)
	local rng = Random.new()
	local rad = math.rad
	local function smooth(x: number): number
		x = math.clamp(x, 0, 1)
		return x * x * (3 - 2 * x)
	end

	local t0 = os.clock()
	local tilt, turn, tiltGoal, turnGoal = 0, 0, 0, 0
	local holdUntil, nextTilt = 0, t0 + rng:NextNumber(3, 6)
	local nextClaw, puffed = t0 + rng:NextNumber(2, 4), false
	local yaw, pitch, weight = 0, 0, 0
	RunService.RenderStepped:Connect(function(dt)
		if not root.Parent or not headRoot.Parent or (Workspace.CurrentCamera.CFrame.Position - base.Position).Magnitude > 120 then
			return
		end
		local now = os.clock()
		local t = now - t0
		if now >= nextTilt and tiltGoal == 0 then -- lean the head, hold, return
			tiltGoal = rad(rng:NextNumber(13, 18)) * (if rng:NextNumber() < 0.5 then -1 else 1)
			turnGoal = rad(rng:NextNumber(-12, 12))
			holdUntil = now + rng:NextNumber(1.8, 2.6)
		elseif tiltGoal ~= 0 and now >= holdUntil then
			tiltGoal, turnGoal = 0, 0
			nextTilt = now + rng:NextNumber(5, 9)
		end
		local a = 1 - math.exp(-dt * 2.2)
		tilt += (tiltGoal - tilt) * a
		turn += (turnGoal - turn) * a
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
		if clawRoot and clawOffset then
			local grasp = c * math.sin(now * 9) * rad(3) -- twitchy fingers while the claw is up
			clawRoot.CFrame = body * clawOffset * CFrame.Angles(rad(4) * math.sin(t * 0.9) + rad(42) * c + grasp, rad(18) * c, 0)
		end

		-- While talking his head turns to the player's eyes; it blends with the idle tilt, so it never snaps.
		local head = body * headOffset
		local eyes = if dialogue then Cinematic.eyes() else nil
		weight += ((if eyes then 1 else 0) - weight) * (1 - math.exp(-dt * 4))
		if eyes then
			local d = head:PointToObjectSpace(eyes)
			local ty = math.clamp(math.atan2(-d.X, -d.Z), -rad(70), rad(70))
			local tp = math.clamp(math.atan2(d.Y, Vector2.new(d.X, d.Z).Magnitude), -rad(30), rad(25))
			local b = 1 - math.exp(-dt * 5)
			yaw += (ty - yaw) * b
			pitch += (tp - pitch) * b
		end
		headRoot.CFrame = head * CFrame.Angles(0, turn, tilt):Lerp(CFrame.fromEulerAnglesYXZ(pitch, yaw, 0), weight)
	end)
end)
