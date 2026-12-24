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

	-- (2026-12-18) While talking his head (HeadRoot carries head + hat) turns to the player's eyes, locally;
	-- the rest of the time MrFrostServer's idle drives it. Blends in and out so it never snaps.
	local root = model:WaitForChild("HumanoidRootPart") :: BasePart
	local headRoot = model:WaitForChild("HeadRoot") :: BasePart
	local headPos = root.CFrame:PointToObjectSpace(headRoot.Position)
	local yaw, pitch, weight = 0, 0, 0
	RunService.RenderStepped:Connect(function(dt)
		local eyes = if dialogue then Cinematic.eyes() else nil
		weight += ((if eyes then 1 else 0) - weight) * (1 - math.exp(-dt * 4))
		if weight < 0.02 and not eyes then
			weight = 0
			return
		end
		local pivot = root.CFrame * headPos
		if eyes then
			local d = root.CFrame:VectorToObjectSpace(eyes - pivot)
			local ty = math.clamp(math.atan2(-d.X, -d.Z), -math.rad(70), math.rad(70))
			local tp = math.clamp(math.atan2(d.Y, Vector2.new(d.X, d.Z).Magnitude), -math.rad(30), math.rad(25))
			local a = 1 - math.exp(-dt * 5)
			yaw += (ty - yaw) * a
			pitch += (tp - pitch) * a
		end
		headRoot.CFrame = CFrame.new(pivot) * root.CFrame.Rotation * CFrame.fromEulerAnglesYXZ(pitch * weight, yaw * weight, 0)
	end)
end)
