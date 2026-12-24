--!nonstrict
-- ServerScriptService.IceFishermanServer (2026-12-18): the Ice Fisherman on the frozen lake (Ice Island).
-- Talk -> quest "Catch the Saber Tooth" (data.npcQuests.IceFisher, counted by NpcQuestServer's
-- capture hook) -> his bucket fills with fish + Last Chance Capsule in the shared Traveler's Shop.
-- The Mr. Frost story gives one free Frost Capsule (once) and unlocks it in the shop.
-- Server-authoritative: the client only picks one of the options the server offered.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Folder = ReplicatedStorage:WaitForChild("IceFisherman")
local D = require(Folder:WaitForChild("IceFisherData"))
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
	offer = "Shh! Not so loud, you'll scare the fish... Ha! As if there were any fish left. Forty winters I've fished this hole, and look at it now.",
	what = "A Saber Tooth! It prowls the frozen lake, cracks the ice with its weight and steals every fish I pull out. See those bones on the ice? That was my supper.",
	accepted = "You'd do that for an old fisherman? It hunts around this frozen lake on the Ice Island. Capture that Saber Tooth, and my fish will be safe again!",
	active = "The Saber Tooth is still out there... I heard it scratching at the ice last night. Careful, friend, those fangs are no joke.",
	ready = "You caught the Saber Tooth?! Listen... no more scratching under the ice. The fish are biting again!",
	thanks = "Look at my bucket filling up! I'll never forget this, friend. And ask me about Mr. Frost sometime...",
	menu = "Back again, friend? The fish are biting, thanks to you. What can I do for you?",
	-- The villain is Mr. Frost, the snowman in the Igloo (owner decision 2026-12-18; replaced Isolde Hailstrom).
	story = {
		"Mr. Frost... then you must hear about Mr. Frost. Yes, the snowman in the igloo. Don't let that grin fool you.",
		"He showed up one winter, smiling and waving his little twig arms. Everyone on the Ice Island thought he was the sweetest thing they'd ever seen.",
		"But Mr. Frost loves the way ice keeps things perfect. Nothing melts, nothing grows old, nothing ever changes.",
		"So he started a collection inside that igloo. Not of snowballs... of pets, frozen solid as ice statues. He says he's keeping them perfect forever.",
		"Every pet he freezes leaves the island emptier. That Saber Tooth didn't come to my lake out of spite. It came down starving, running from him.",
		"And he never hunts alone. His pet breathes a cold so deep it can freeze a waterfall in mid-air. Those who went into that igloo to stop him came back as statues... or not at all.",
		"Stop Mr. Frost, and the statues will thaw. The pets will come home, and this lake will be full of life again.",
		"But his pet can't be caught with any ordinary capsule. Only a Frost Capsule, forged in the cold of this very lake, can hold it.",
	},
	gift = "So here, take this Frost Capsule. It's yours, for saving my lake! When you need more, you'll find them in the shop.",
	again = "You already have my gift. If you need more Frost Capsules, you'll find them in the shop. Keep warm out there, friend!",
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
	local told = data[D.STATE_KEY].frostTold == true
	send(player, "menu", text, {
		{ "shop", "Show me the shop." },
		{ "story", "Tell me about Mr. Frost." },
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
	NpcMet.Mark(player, data, "IceFisher") -- first talk unlocks this biome's interior door (NpcMet)
	local stage = stageOf(data)
	if stage == "offer" then
		send(player, "offer", LINES.offer, { { "what", "What happened to your fish?" }, { "accept", "I'll help you." }, { "later", "Sorry, I have to go." } })
	elseif stage == "active" then
		QuestTargets.ForQuest(player, data, D.QUEST_ID, root, "The Saber Tooth is prowling near the frozen lake again! Look for the glow.")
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
	if state.frostTold == true then
		send(player, "storyEnd", LINES.again, { { "menu", "Got it." } })
		return
	end
	if Guard.IsBusy(player) then
		send(player, "story", LINES.busy, { { "next", "Try again." } }, #LINES.story)
		return
	end
	TravelerShop.Give(data, D.FREE_CAPSULE, 1)
	state.frostTold, state.toldAt = true, os.time()
	PlayerData.SaveNow(player)
	notify(player, "+1 Frost Capsule! It's now in the Traveler's Shop too.", "success")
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
		notify(player, "New quest from the Ice Fisherman: catch the Saber Tooth on the Ice Island!")
		QuestTargets.ForQuest(player, data, D.QUEST_ID, root, "A Saber Tooth is prowling nearby! Look for the glow.")
		pushQuests(player)
		send(player, "accepted", LINES.accepted, { { "bye", "Leave it to me." } })
	elseif id == "claim" and stage == "ready" then
		if Guard.IsBusy(player) then
			send(player, "ready", LINES.busy, { { "claim", "Try again." } })
			return
		end
		local entry = data[QuestData.SAVE_KEY][D.QUEST_ID]
		entry.state, entry.claimedAt = "done", os.time()
		PlayerData.SaveNow(player)
		player:SetAttribute(D.HELPED_ATTR, true)
		notify(player, "Quest complete! The Last Chance Capsule is now in the Traveler's Shop.", "success")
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

-- Bucket flag for the client (empty / full of fish), once the profile is loaded.
local function syncHelped(player: Player)
	for _ = 1, 120 do
		local data = dataOf(player)
		if data then
			player:SetAttribute(D.HELPED_ATTR, stageOf(data) == "done")
			return
		end
		if not player.Parent then
			return
		end
		task.wait(0.5)
	end
end
Players.PlayerAdded:Connect(syncHelped)
for _, p in Players:GetPlayers() do
	task.spawn(syncHelped, p)
end

local prompt = root:FindFirstChild("TalkPrompt") :: ProximityPrompt?
if not prompt then
	local p = Instance.new("ProximityPrompt")
	p.Name = "TalkPrompt"
	p.ActionText = "Talk"
	p.ObjectText = "Ice Fisherman"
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
-- B4: close an open dialogue when the player walks off, teleports, dies or enters battle.
task.spawn(function()
	while true do
		task.wait(0.5)
		for player in table.clone(sessions) do
			if player:GetAttribute("InBattle") or not near(player, D.TALK_DISTANCE + 6) then
				close(player)
			end
		end
	end
end)
Players.PlayerRemoving:Connect(function(player)
	sessions[player], lastAction[player] = nil, nil
end)

-- Studio-only QA hook: stands in for the ProximityPrompt and the client's picks (same checks).
if game:GetService("RunService"):IsStudio() then
	local hook = Instance.new("BindableFunction")
	hook.Name = "IceFisherStudioTest"
	hook.OnInvoke = function(player: Player, what: string, a: string?)
		if what == "talk" then
			open(player)
		elseif what == "choose" then
			lastAction[player] = nil
			onAction(player, a)
		elseif what == "reset" then -- wipe this player's Ice Fisherman progress (QA only)
			local data = dataOf(player)
			if data then
				data[QuestData.SAVE_KEY][D.QUEST_ID] = nil
				data[D.STATE_KEY] = nil
				player:SetAttribute(D.HELPED_ATTR, false)
				pushQuests(player)
			end
		elseif what == "restore" and type(a) == "string" then -- put back a "state" snapshot (QA only)
			local data = dataOf(player)
			local snap = game:GetService("HttpService"):JSONDecode(a)
			if data and type(snap) == "table" then
				data[QuestData.SAVE_KEY][D.QUEST_ID] = snap.quest
				data[D.STATE_KEY] = if type(snap.iceFisher) == "table" then snap.iceFisher else {}
				if type(snap.stock) == "table" then
					data.capsuleStock = snap.stock
				end
				if type(snap.cash) == "number" then
					data.cash = snap.cash
				end
				player:SetAttribute(D.HELPED_ATTR, stageOf(data) == "done")
				pushQuests(player)
				PlayerData.SaveNow(player)
			end
		elseif what == "state" then
			local data = dataOf(player)
			local s = sessions[player]
			return game:GetService("HttpService"):JSONEncode({
				node = s and s.node,
				quest = data and data[QuestData.SAVE_KEY][D.QUEST_ID],
				iceFisher = data and data[D.STATE_KEY],
				stock = data and data.capsuleStock,
				cash = data and data.cash,
			})
		end
		return true
	end
	hook.Parent = ServerStorage
end
