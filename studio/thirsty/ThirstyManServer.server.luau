--!nonstrict
-- ServerScriptService.ThirstyManServer (2026-12-15): the Thirsty Man in the Desert.
-- Talk -> quest "Capture the Sand Wyrm" (data.npcQuests.Thirsty, counted by NpcQuestServer's
-- capture hook) -> he drinks again + Timer Capsule in the shared Traveler's Shop. The Vera
-- Dunecrest story gives one free Desert Capsule (once) and unlocks it in the shop.
-- Server-authoritative: the client only picks one of the options the server offered.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Folder = ReplicatedStorage:WaitForChild("ThirstyMan")
local D = require(Folder:WaitForChild("ThirstyData"))
local QuestData = require(ReplicatedStorage:WaitForChild("NpcQuests"):WaitForChild("QuestData"))
local TravelerShop = require(ServerScriptService:WaitForChild("TravelerShop"))
local QuestTargets = require(ServerScriptService:WaitForChild("QuestTargetService")) -- quest pet spawn

local Services = ServerScriptService:WaitForChild("Server"):WaitForChild("Services")
local PlayerData = require(Services.PlayerDataService)
local NotifyService = require(Services.NotifyService)
local Guard = require(Services.PlayerMutationGuard)
local NpcMet = require(ServerScriptService:WaitForChild("NpcMet"))

local Remotes = Folder:WaitForChild("Remotes")
local DialogRemote = Remotes:WaitForChild("Dialog") :: RemoteEvent -- server -> client
local ActionRemote = Remotes:WaitForChild("Action") :: RemoteEvent -- client -> server (option id / "close")

local GOAL = QuestData.Npcs[D.QUEST_ID].quest.goal

local LINES = {
	offer = "W-water... do you have water? No? Then... maybe you can help me another way...",
	what = "A Sand Wyrm... it burrowed under the oasis and drank every spring dry. The dunes are cracking... I've been crawling for days.",
	accepted = "Bless you... It hides under the hot dunes of the Desert. Capture that Sand Wyrm, and the water will flow again...",
	active = "Still... so thirsty... The Sand Wyrm is out there in the Desert, drinking what little water is left...",
	ready = "You caught the Sand Wyrm?! Listen... the springs are bubbling again! I can drink at last!",
	thanks = "Ahh, I feel alive again! As thanks, I've added my Timer and Desert Capsules to the Traveler's Shop.",
	menu = "Back again, friend? Thanks to you, I've got water to spare. What can I do for you?",
	-- The villain is Vera Dunecrest, NOT Dr. Amira (Amira is the friendly archaeologist in the Pyramid).
	story = {
		"The Desert Capsule... then you must hear about Vera Dunecrest. And no, not Dr. Amira! Amira studies the tombs and protects them.",
		"Vera is a treasure hunter from across the sea, with a golden shovel and a heart as dry as these dunes.",
		"She broke into the Pyramid and is stealing its artifacts one by one: masks, scarabs, the pharaoh's old relics.",
		"Every relic she drags out of the tomb makes the desert hotter. The last oases dry up, and the sand creeps further every day.",
		"That's why the Sand Wyrm got so thirsty. The desert is dying, and Vera doesn't care, as long as she gets rich.",
		"And she never works alone. Her pet guards the tomb's deepest chambers. Nobody who went in after her came back.",
		"Stop Vera, and the artifacts can go home. The desert will heal, and the Pyramid will keep its secrets safe.",
		"But her pet can't be caught with any ordinary capsule. Only a Desert Capsule, made from the sands of this desert, can capture it.",
	},
	gift = "So here, take this Desert Capsule. It's yours, for saving my life! When you need more, you'll find them in the shop.",
	again = "You already have my gift. If you need more Desert Capsules, you'll find them in the shop. Stay hydrated, friend!",
	busy = "One moment... (your save is busy, try again in a second)",
}

type Session = { node: string, options: { [string]: boolean }, at: number, step: number }
local sessions: { [Player]: Session } = {}
local lastAction: { [Player]: number } = {}

local npc = Workspace:WaitForChild(D.MODEL)
local root = npc:WaitForChild("HumanoidRootPart") :: BasePart
local push = ServerStorage:WaitForChild("NpcQuestPush", 60) :: BindableEvent?

local function near(player: Player, distance: number): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	return humanoid ~= nil and humanoid.Health > 0 and hrp ~= nil and (hrp.Position - root.Position).Magnitude <= distance
end

local function dataOf(player: Player): any
	local data = PlayerData.Get(player) :: any
	if not data or not PlayerData.IsReady(player) then
		return nil
	end
	for _, key in { QuestData.SAVE_KEY, D.STATE_KEY, "capsuleStock" } do
		if type(data[key]) ~= "table" then
			data[key] = {}
		end
	end
	return data
end

local function stageOf(data: any): string
	local entry = data[QuestData.SAVE_KEY][D.QUEST_ID]
	if type(entry) ~= "table" then
		return "offer"
	elseif entry.state == "done" then
		return "done"
	elseif (entry.progress or 0) >= GOAL then
		return "ready"
	end
	return "active"
end

local function notify(player: Player, text: string, kind: string?)
	NotifyService.Send(player, { text = text, kind = kind or "info", icon = "info" } :: any)
end

local function pushQuests(player: Player)
	if push then
		push:Fire(player)
	end
end

local function send(player: Player, node: string, text: string, options: { { string } }, step: number?)
	local allowed, list = {}, {}
	for _, o in options do
		allowed[o[1]] = true
		table.insert(list, { id = o[1], label = o[2] })
	end
	sessions[player] = { node = node, options = allowed, at = os.clock(), step = step or 0 }
	DialogRemote:FireClient(player, { kind = "node", text = text, options = list })
end

local function sendMenu(player: Player, data: any, text: string)
	local told = data[D.STATE_KEY].desertTold == true
	send(player, "menu", text, {
		{ "shop", "Show me the shop." },
		{ "story", if told then "Tell me about Vera Dunecrest again." else "Tell me about the Desert Capsule." },
		{ "bye", "Goodbye." },
	})
end

local function close(player: Player)
	sessions[player] = nil
	DialogRemote:FireClient(player, { kind = "close" })
end

local function open(player: Player)
	local data = dataOf(player)
	if not data or player:GetAttribute("InBattle") or not near(player, D.TALK_DISTANCE) then
		return
	end
	NpcMet.Mark(player, data, "Thirsty") -- first talk unlocks this biome's interior door (NpcMet)
	local stage = stageOf(data)
	if stage == "offer" then
		send(player, "offer", LINES.offer, { { "what", "What happened to you?" }, { "accept", "I'll help you." }, { "later", "Sorry, I have to go." } })
	elseif stage == "active" then
		QuestTargets.ForQuest(player, data, D.QUEST_ID, root, "The Sand Wyrm surfaced near the Thirsty Man again! Look for the glow.")
		send(player, "active", LINES.active, { { "bye", "I'm on it." } })
	elseif stage == "ready" then
		send(player, "ready", LINES.ready, { { "claim", "You're welcome!" } })
	else
		sendMenu(player, data, LINES.menu)
	end
end

-- Last story page. The free capsule and the shop unlock go into the profile together, once.
local function storyEnd(player: Player, data: any)
	local state = data[D.STATE_KEY]
	if state.desertTold == true then
		send(player, "storyEnd", LINES.again, { { "menu", "Got it." } })
		return
	end
	if Guard.IsBusy(player) then
		send(player, "story", LINES.busy, { { "next", "Try again." } }, #LINES.story)
		return
	end
	TravelerShop.Give(data, D.FREE_CAPSULE, 1)
	state.desertTold, state.toldAt = true, os.time()
	PlayerData.SaveNow(player)
	notify(player, "+1 Desert Capsule! It's now in the Traveler's Shop too.", "success")
	send(player, "storyEnd", LINES.gift, { { "menu", "Thank you!" } })
end

local function onAction(player: Player, id: unknown)
	if typeof(id) ~= "string" or #id > 16 then
		return
	end
	if id == "close" then
		sessions[player] = nil
		return
	end
	local now = os.clock()
	if now - (lastAction[player] or -math.huge) < 0.25 then
		return
	end
	lastAction[player] = now
	local session = sessions[player]
	local data = dataOf(player)
	if not session or not data or not session.options[id] or now - session.at > 300 then
		return
	end
	if player:GetAttribute("InBattle") or not near(player, D.TALK_DISTANCE) then
		close(player)
		return
	end
	local stage = stageOf(data)
	if id == "bye" or id == "later" then
		close(player)
	elseif id == "what" and stage == "offer" then
		send(player, "what", LINES.what, { { "accept", "I'll help you." }, { "later", "Sorry, I have to go." } })
	elseif id == "accept" and stage == "offer" then
		data[QuestData.SAVE_KEY][D.QUEST_ID] = { state = "active", progress = 0, acceptedAt = os.time() }
		notify(player, "New quest from the Thirsty Man: catch the Sand Wyrm in the Desert!")
		QuestTargets.ForQuest(player, data, D.QUEST_ID, root, "A Sand Wyrm surfaced nearby! Look for the glow.")
		pushQuests(player)
		send(player, "accepted", LINES.accepted, { { "bye", "Hang in there." } })
	elseif id == "claim" and stage == "ready" then
		if Guard.IsBusy(player) then
			send(player, "ready", LINES.busy, { { "claim", "Try again." } })
			return
		end
		local entry = data[QuestData.SAVE_KEY][D.QUEST_ID]
		entry.state, entry.claimedAt = "done", os.time()
		PlayerData.SaveNow(player)
		player:SetAttribute(D.HEALED_ATTR, true)
		notify(player, "Quest complete! The Timer Capsule is now in the Traveler's Shop.", "success")
		pushQuests(player)
		sendMenu(player, data, LINES.thanks)
	elseif stage ~= "done" then
		close(player) -- shop / story only after the quest
	elseif id == "shop" then
		close(player)
		TravelerShop.Open(player, root)
	elseif id == "story" or id == "next" then
		local step = if id == "story" then 1 else session.step + 1
		if step <= #LINES.story then
			send(player, "story", LINES.story[step], { { "next", "Continue." } }, step)
		else
			storyEnd(player, data)
		end
	elseif id == "menu" then
		sendMenu(player, data, LINES.menu)
	end
end

-- Pose flag for the client (dying / healthy), once the profile is loaded.
local function syncHealed(player: Player)
	for _ = 1, 120 do
		local data = dataOf(player)
		if data then
			player:SetAttribute(D.HEALED_ATTR, stageOf(data) == "done")
			return
		end
		if not player.Parent then
			return
		end
		task.wait(0.5)
	end
end
Players.PlayerAdded:Connect(syncHealed)
for _, p in Players:GetPlayers() do
	task.spawn(syncHealed, p)
end

local prompt = root:FindFirstChild("TalkPrompt") :: ProximityPrompt?
if not prompt then
	local p = Instance.new("ProximityPrompt")
	p.Name = "TalkPrompt"
	p.ActionText = "Talk"
	p.ObjectText = "Thirsty Man"
	p.KeyboardKeyCode = Enum.KeyCode.E
	p.HoldDuration = 0
	p.MaxActivationDistance = 10
	p.RequiresLineOfSight = false
	p.UIOffset = Vector2.new(0, 40)
	p.Parent = root
	prompt = p
end
(prompt :: ProximityPrompt).Triggered:Connect(open)
ActionRemote.OnServerEvent:Connect(onAction)
Players.PlayerRemoving:Connect(function(player)
	sessions[player], lastAction[player] = nil, nil
end)

-- Studio-only QA hook: stands in for the ProximityPrompt and the client's picks (same checks).
if game:GetService("RunService"):IsStudio() then
	local hook = Instance.new("BindableFunction")
	hook.Name = "ThirstyStudioTest"
	hook.OnInvoke = function(player: Player, what: string, a: string?)
		if what == "talk" then
			open(player)
		elseif what == "choose" then
			lastAction[player] = nil
			onAction(player, a)
		elseif what == "reset" then -- wipe this player's Thirsty Man progress (QA only)
			local data = dataOf(player)
			if data then
				data[QuestData.SAVE_KEY][D.QUEST_ID] = nil
				data[D.STATE_KEY] = nil
				player:SetAttribute(D.HEALED_ATTR, false)
				pushQuests(player)
			end
		elseif what == "state" then
			local data = dataOf(player)
			local s = sessions[player]
			return game:GetService("HttpService"):JSONEncode({
				node = s and s.node,
				quest = data and data[QuestData.SAVE_KEY][D.QUEST_ID],
				thirsty = data and data[D.STATE_KEY],
				stock = data and data.capsuleStock,
				cash = data and data.cash,
			})
		end
		return true
	end
	hook.Parent = ServerStorage
end
