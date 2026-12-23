--!nonstrict
-- ServerScriptService.FishermanServer (2026-12-13): the Fisherman at the Forest waterfall lake.
-- Talk -> quest "Capture the Spirit Wolf" (data.npcQuests.Fisher, progress counted by
-- NpcQuestServer's capture hook) -> thanks + Fisherman's Shop. The Lumberjack story gives one
-- free Nature Capsule (once) and unlocks it in the shop. Server-authoritative: the client only
-- picks one of the options the server offered; every step is re-checked here.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Folder = ReplicatedStorage:WaitForChild("Fisherman")
local D = require(Folder:WaitForChild("FishermanData"))
local QuestData = require(ReplicatedStorage:WaitForChild("NpcQuests"):WaitForChild("QuestData"))

local Services = ServerScriptService:WaitForChild("Server"):WaitForChild("Services")
local PlayerData = require(Services.PlayerDataService)
local PlayerState = require(Services.PlayerStateService)
local NotifyService = require(Services.NotifyService)
local Guard = require(Services.PlayerMutationGuard)
local NpcMet = require(ServerScriptService:WaitForChild("NpcMet"))
local TravelerShop = require(ServerScriptService:WaitForChild("TravelerShop")) -- shared shop (2026-12-15)
local QuestTargets = require(ServerScriptService:WaitForChild("QuestTargetService")) -- quest pet spawn (2026-12-15)

local Remotes = Folder:WaitForChild("Remotes")
local DialogRemote = Remotes:WaitForChild("Dialog") :: RemoteEvent -- server -> client
local ActionRemote = Remotes:WaitForChild("Action") :: RemoteEvent -- client -> server (option id / "close")

local GOAL = QuestData.Npcs[D.QUEST_ID].quest.goal

local LINES = {
	offer = "My fish keep disappearing... a Spirit Wolf has been eating them all! Could you help me get my revenge and capture it?",
	accepted = "Ha! I knew you had a good heart. It prowls the Forest. Catch that Spirit Wolf and come back to me!",
	active = "Any luck? That Spirit Wolf is still out there in the Forest... I can hear it howling at night.",
	ready = "You caught the Spirit Wolf?! My fish are safe at last! Thank you, friend.",
	thanks = "As thanks, my shop is open to you. Come by whenever you like!",
	menu = "Back again, friend? What can I do for you?",
	-- (2026-12-18) The villain is Bram, the lumberjack in the cabin (ReplicatedStorage.Villains.VillainData.Cabin).
	story = {
		"Bram... ah, then you need to hear about Bram, the lumberjack in the cabin up the hill.",
		"He used to be the forest keeper. Planted a sapling for every tree he cut. We all trusted him.",
		"Then gold got into his head. Now he's cutting down the whole forest, tree after tree. Where his axe passes, nothing grows back.",
		"The streams run dry, the critters flee their homes... even my fish are too scared to bite!",
		"And he never works alone. His pet follows him everywhere and guards the great log walls he builds.",
		"Those walls block the old paths out of the Forest. That's why nobody can reach the rest of the world anymore.",
		"Stop Bram, and the paths will open again. You'll be able to explore so much more of the world!",
		"But his pet can't be caught with any ordinary capsule. Only a Nature Capsule, made from the heart of the forest, can capture it.",
	},
	gift = "So here, take this Nature Capsule. It's on the house! When you need more, you'll find them in my shop.",
	again = "You already have my gift. If you need more Nature Capsules, you'll find them in my shop. Come back anytime!",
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
	for _, key in { QuestData.SAVE_KEY, D.STATE_KEY, D.STOCK_KEY } do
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

-- One dialogue page: text + the option ids the client may answer with.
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
	local told = data[D.STATE_KEY].natureTold == true
	send(player, "menu", text, {
		{ "shop", "Show me your shop." },
		{ "story", "Tell me about Bram." },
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
	NpcMet.Mark(player, data, "Fisher") -- first talk unlocks this biome's interior door (NpcMet)
	local stage = stageOf(data)
	if stage == "offer" then
		send(player, "offer", LINES.offer, { { "accept", "I'll capture it for you." }, { "later", "Not now." } })
	elseif stage == "active" then
		QuestTargets.ForQuest(player, data, D.QUEST_ID, root, "The Spirit Wolf is prowling near the lake again! Look for the glow.")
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
	if state.natureTold == true then
		send(player, "storyEnd", LINES.again, { { "menu", "Got it." } })
		return
	end
	if Guard.IsBusy(player) then
		send(player, "story", LINES.busy, { { "next", "Try again." } }, #LINES.story)
		return
	end
	local stock = data[D.STOCK_KEY]
	stock[D.FREE_CAPSULE] = math.clamp((tonumber(stock[D.FREE_CAPSULE]) or 0) + 1, 0, D.MAX_STOCK)
	state.natureTold, state.toldAt = true, os.time()
	PlayerData.SaveNow(player)
	notify(player, "+1 Nature Capsule! It's now in the Traveler's Shop too.", "success")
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
	elseif id == "accept" and stage == "offer" then
		data[QuestData.SAVE_KEY][D.QUEST_ID] = { state = "active", progress = 0, acceptedAt = os.time() }
		notify(player, "New quest from the Fisherman: catch the Spirit Wolf in the Forest!")
		QuestTargets.ForQuest(player, data, D.QUEST_ID, root, "A Spirit Wolf appeared near the lake! Look for the glow.")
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
		notify(player, "Quest complete! The Traveler's Shop is now open to you.", "success")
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

local prompt = root:FindFirstChild("TalkPrompt") :: ProximityPrompt?
if not prompt then
	local p = Instance.new("ProximityPrompt")
	p.Name = "TalkPrompt"
	p.ActionText = "Talk"
	p.ObjectText = "Fisherman"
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
	hook.Name = "FishermanStudioTest"
	hook.OnInvoke = function(player: Player, what: string, a: string?)
		if what == "talk" then
			open(player)
		elseif what == "choose" then
			lastAction[player] = nil
			onAction(player, a)
		elseif what == "buy" then
			lastAction[player] = nil
			return TravelerShop.Buy(player, a)
		elseif what == "reset" then -- wipe this player's Fisherman progress (QA only)
			local data = dataOf(player)
			if data then
				data[QuestData.SAVE_KEY][D.QUEST_ID] = nil
				data[D.STATE_KEY] = nil -- B7: never wipe the capsule inventory
				local refund = tonumber(a)
				if refund and refund > 0 then
					PlayerState.AddCash(player, refund)
				end
				pushQuests(player)
			end
		elseif what == "state" then
			local data = dataOf(player)
			local s = sessions[player]
			return game:GetService("HttpService"):JSONEncode({
				node = s and s.node,
				quest = data and data[QuestData.SAVE_KEY][D.QUEST_ID],
				fisherman = data and data[D.STATE_KEY],
				stock = data and data[D.STOCK_KEY],
				cash = data and data.cash,
				basic = data and data.capsules,
			})
		end
		return true
	end
	hook.Parent = ServerStorage
end
