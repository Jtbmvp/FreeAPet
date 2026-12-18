--!nonstrict
-- StarterPlayerScripts.MrFrostClient (2026-12-18): talking to Mr. Frost, the snow biome villain in the igloo.
-- A short menacing scene in CinematicDialogue (same as the outdoor NPCs). No quest, no reward, nothing saved,
-- so it runs on the client only. The prompt comes from MrFrostServer.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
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
end)
