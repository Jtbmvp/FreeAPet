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

local Remotes = Folder:WaitForChild("Remotes")
local DialogRemote = Remotes:WaitForChild("Dialog") :: RemoteEvent -- server -> client
local ActionRemote = Remotes:WaitForChild("Action") :: RemoteEvent -- client -> server (option id / "close")
local BuyRemote = Remotes:WaitForChild("Buy") :: RemoteFunction -- client -> server (capsule id)

local GOAL = QuestData.Npcs[D.QUEST_ID].quest.goal

local LINES = {
	offer = "My fish keep disappearing... a Spirit Wolf has been eating them all! Could you help me get my revenge and capture it?",
	accepted = "Ha! I knew you had a good heart. It prowls the Forest. Catch that Spirit Wolf and come back to me!",
	active = "Any luck? That Spirit Wolf is still out there in the Forest... I can hear it howling at night.",
	ready = "You caught the Spirit Wolf?! My fish are safe at last! Thank you, friend.",
	thanks = "As thanks, my shop is open to you. Come by whenever you like!",
	menu = "Back again, friend? What can I do for you?",
	-- The villain is Grimsaw, NOT Bram (Bram is the friendly lumberjack in the cabin).
	story = {
		"Ah... then you need to hear about Grimsaw. Not Bram from the cabin, mind you. Bram looks after these woods.",
		"Grimsaw is a lumberjack who came from beyond the hills, with an iron saw and a heart as cold as it.",
		"He's cutting down the whole forest, tree after tree. Where he passes, nothing grows back.",
		"The streams run dry, the critters flee their homes... even my fish are too scared to bite!",
		"And he never works alone. His pet follows him everywhere and guards the great log walls he builds.",
		"Those walls block the old paths out of the Forest. That's why nobody can reach the rest of the world anymore.",
		"Defeat Grimsaw, and the paths will open again. You'll be able to explore so much more of the world!",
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

local function shopView(data: any)
	local items = {}
	for _, item in D.Shop do
		table.insert(items, {
			id = item.id,
			name = item.name,
			price = item.price,
			blurb = item.blurb,
			owned = tonumber(data[D.STOCK_KEY][item.id]) or 0,
			locked = item.needsStory and data[D.STATE_KEY].natureTold ~= true,
		})
	end
	return { cash = data.cash or 0, basic = data.capsules or 0, items = items }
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
		{ "story", if told then "Tell me about Grimsaw again." else "Tell me about the Nature Capsule." },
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
	local stage = stageOf(data)
	if stage == "offer" then
		send(player, "offer", LINES.offer, { { "accept", "I'll capture it for you." }, { "later", "Not now." } })
	elseif stage == "active" then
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
	notify(player, "+1 Nature Capsule! It's now in the Fisherman's Shop too.", "success")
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
		notify(player, "Quest complete! The Fisherman's Shop is now open to you.", "success")
		pushQuests(player)
		sendMenu(player, data, LINES.thanks)
	elseif stage ~= "done" then
		close(player) -- shop / story only after the quest
	elseif id == "shop" then
		sessions[player] = { node = "shop", options = {}, at = now, step = 0 }
		DialogRemote:FireClient(player, { kind = "shop", view = shopView(data) })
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

local function onBuy(player: Player, itemId: unknown)
	if typeof(itemId) ~= "string" or #itemId > 32 then
		return { ok = false, msg = "Invalid item." }
	end
	local now = os.clock()
	if now - (lastAction[player] or -math.huge) < 0.25 then
		return { ok = false, msg = "Slow down!" }
	end
	lastAction[player] = now
	local data = dataOf(player)
	local item = D.ShopById[itemId]
	local session = sessions[player]
	if not data or not item then
		return { ok = false, msg = "Invalid item." }
	end
	if stageOf(data) ~= "done" or not session or session.node ~= "shop" or now - session.at > 900 then
		return { ok = false, msg = "Talk to the Fisherman first." }
	end
	if player:GetAttribute("InBattle") or not near(player, D.SHOP_DISTANCE) then
		return { ok = false, msg = "Too far from the Fisherman." }
	end
	if item.needsStory and data[D.STATE_KEY].natureTold ~= true then
		return { ok = false, msg = "Talk to the Fisherman about it first.", view = shopView(data) }
	end
	local stock = data[D.STOCK_KEY]
	local owned = tonumber(stock[item.id]) or 0
	if owned >= D.MAX_STOCK then
		return { ok = false, msg = "You can't carry more of these.", view = shopView(data) }
	end
	if Guard.IsBusy(player) then
		return { ok = false, msg = "Your save is busy, try again in a second." }
	end
	if not PlayerState.TrySpend(player, item.price) then
		return { ok = false, msg = "Not enough Cash.", view = shopView(data) }
	end
	stock[item.id] = owned + 1
	return { ok = true, msg = `+1 {item.name}!`, view = shopView(data) }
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
BuyRemote.OnServerInvoke = onBuy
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
			return onBuy(player, a)
		elseif what == "reset" then -- wipe this player's Fisherman progress (QA only)
			local data = dataOf(player)
			if data then
				data[QuestData.SAVE_KEY][D.QUEST_ID] = nil
				data[D.STATE_KEY], data[D.STOCK_KEY] = nil, nil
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
