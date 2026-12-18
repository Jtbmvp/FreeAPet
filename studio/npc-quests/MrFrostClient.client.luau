--!nonstrict
-- StarterPlayerScripts.MrFrostClient (2026-12-18): talking to Mr. Frost, the snow biome villain in the igloo.
-- A short menacing scene in CinematicDialogue (same as the outdoor NPCs). No quest, no reward, nothing saved,
-- so it runs on the client only. The prompt comes from MrFrostServer.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local Cinematic = require(ReplicatedStorage:WaitForChild("CinematicDialogue"))

-- { his line, the player's answer }
local SCENE = {
	{ "Ah... a visitor. Come in, come in. Mind the statues. They're my favourite part of the collection.", "Statues...? Those are pets!" },
	{ "Of course they are. Look at them. No more growing old, no more fear, no more running. Perfect. Forever.", "You're the one freezing the pets!" },
	{ "Guilty. Everyone thinks I'm a harmless little snowman. That's what makes it so easy.", "Let them go!" },
	{ "Let them go? Out there they melt, they get lost, they grow old. In here they stay perfect. I'm keeping them safe.", "The Saber Tooth ran away from you." },
	{ "That one got away... for now. And my own pet? Its breath freezes a heart before it can beat twice.", "I'll catch your pet." },
	{ "Catch it? Ha! No ordinary capsule could hold it. Only a Frost Capsule... and you'll never get one. Run along now, before you join my collection.", "(Leave)" },
}

local busy = false
local dialogue: any = nil

local function play(model: Model)
	if busy or player:GetAttribute("InBattle") then
		return
	end
	busy = true
	local focus = model:FindFirstChild("SnowHead") or model:FindFirstChild("Head")
	dialogue = Cinematic.open({ subject = model, focus = focus, side = "left" })
	for _, page in SCENE do
		if not dialogue or not dialogue:isOpen() or not dialogue:ask(page[1], { page[2] }) then
			break
		end
	end
	if dialogue then
		dialogue:close()
		dialogue = nil
	end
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
