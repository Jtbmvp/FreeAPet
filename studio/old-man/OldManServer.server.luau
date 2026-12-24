--!nonstrict
-- ServerScriptService.OldManServer (2026-12-18): the Old Man of the Forgotten Kingdom village.
-- First talk marks him as met (unlocks the Castle door, ServerScriptService.NpcMet).
-- Talk -> quest "Catch the Phantom Steed" (data.npcQuests.OldMan, counted by NpcQuestServer's
-- capture hook) -> he can sleep at last + Cash and Pet Capsules (every other capsule is already in the shop).
-- The Sir Gareth story gives one free Royal Capsule (once) and unlocks it in the Traveler's Shop.
-- Server-authoritative: the client only picks one of the options the server offered.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Folder = ReplicatedStorage:WaitForChild("OldMan")
local D = require(Folder:WaitForChild("OldManData"))
local QuestData = require(ReplicatedStorage:WaitForChild("NpcQuests"):WaitForChild("QuestData"))
local TravelerShop = require(ServerScriptService:WaitForChild("TravelerShop"))
local QuestTargets = require(ServerScriptService:WaitForChild("QuestTargetService")) -- quest pet spawn
local NpcMet = require(ServerScriptService:WaitForChild("NpcMet"))

local Services = ServerScriptService:WaitForChild("Server"):WaitForChild("Services")
local PlayerData = require(Services.PlayerDataService)
local PlayerState = require(Services.PlayerStateService)
local NotifyService = require(Services.NotifyService)
local Guard = require(Services.PlayerMutationGuard)

local Remotes = Folder:WaitForChild("Remotes")
local DialogRemote = Remotes:WaitForChild("Dialog") :: RemoteEvent -- server -> client
local ActionRemote = Remotes:WaitForChild("Action") :: RemoteEvent -- client -> server (option id / "close")

local GOAL = QuestData.Npcs[D.QUEST_ID].quest.goal

local LINES = {
	offer = "Eh? What are you staring at? Never seen an old man hold up a wall before? This house would fall right over without me, you know.",
	what = "Tired? I haven't slept in weeks! Every night a Phantom Steed gallops down this street, neighing like a thunderstorm and knocking over every cart in the village.",
	accepted = "You'd catch it? Ha! Brave or foolish, I can't tell which. It haunts the village here in the Forgotten Kingdom. Catch that Phantom Steed and let an old man sleep!",
	active = "Still no luck? It galloped right past my window again last night. It's fast, so don't blink.",
	ready = "You caught the Phantom Steed?! Hah! Tonight I'll sleep like a baby... a very old, very wrinkly baby.",
	thanks = "Here, some coins and Pet Capsules from my old savings. Don't spend it all on sweets! And ask me about Sir Gareth sometime...",
	menu = "Oh, it's you again. The village is quiet now, thanks to you. What do you want?",
	-- (2026-12-18) The villain is Sir Gareth, the ghost knight in the castle (ReplicatedStorage.Villains.VillainData.Castle).
	story = {
		"Ah... Sir Gareth. Hmph. Then you'd better hear about Sir Gareth, the ghost knight up in the castle. Lean on the wall, this takes a while.",
		"Gareth was the king's own knight. Swore to guard his throne with his life. Then he decided he'd rather sit on it.",
		"Nobody would bow to a traitor... so with his dying breath he cursed the crown, and made everyone forget the king instead.",
		"By morning, nobody remembered the king's name. Not his face, not his voice. That's why they call it the Forgotten Kingdom.",
		"Now Gareth haunts the castle and guards an empty throne, all for himself. His curse grows stronger every night.",
		"And his pet... it feeds on memories. Every time it passes, the village forgets a little more. Why do you think I lean on this wall all day? So I don't forget where I live!",
		"But I remember the king. I was his stable master for forty years. That Phantom Steed you caught? It was his horse, still galloping through the streets, looking for him.",
		"Gareth's pet can't be held by any ordinary capsule. Only a Royal Capsule, forged from the gold of the old crown, is strong enough to keep it.",
	},
	gift = "So here. The last Royal Capsule, hidden under my mattress all these years. Don't tell anyone! When you need more, you'll find them in the shop.",
	again = "You already have my gift. If you need more Royal Capsules, you'll find them in the shop. Now let an old man rest.",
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
	local told = data[D.STATE_KEY].royalTold == true
	send(player, "menu", text, {
		{ "shop", "Show me the shop." },
		{ "story", "Tell me about Sir Gareth." },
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
	NpcMet.Mark(player, data, D.QUEST_ID) -- first talk unlocks the Castle door
	local stage = stageOf(data)
	if stage == "offer" then
		send(player, "offer", LINES.offer, { { "what", "Why do you look so tired?" }, { "accept", "Can I help you?" }, { "later", "Sorry, I have to go." } })
	elseif stage == "active" then
		QuestTargets.ForQuest(player, data, D.QUEST_ID, root, "The Phantom Steed is galloping through the village again! Look for the glow.")
		send(player, "active", LINES.active, { { "bye", "I'm on it." } })
	elseif stage == "ready" then
		send(player, "ready", LINES.ready, { { "claim", "Sleep well!" } })
	else
		sendMenu(player, data, LINES.menu)
	end
end

-- Last story page. The free capsule and the shop unlock go into the profile together, once.
local function storyEnd(player: Player, data: any)
	local state = data[D.STATE_KEY]
	if state.royalTold == true then
		send(player, "storyEnd", LINES.again, { { "menu", "Got it." } })
		return
	end
	if Guard.IsBusy(player) then
		send(player, "story", LINES.busy, { { "next", "Try again." } }, #LINES.story)
		return
	end
	TravelerShop.Give(data, D.FREE_CAPSULE, 1)
	state.royalTold, state.toldAt = true, os.time()
	PlayerData.SaveNow(player)
	notify(player, "+1 Royal Capsule! It's now in the Traveler's Shop too.", "success")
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
		send(player, "what", LINES.what, { { "accept", "I'll catch it for you." }, { "later", "Sorry, I have to go." } })
	elseif id == "accept" and stage == "offer" then
		data[QuestData.SAVE_KEY][D.QUEST_ID] = { state = "active", progress = 0, acceptedAt = os.time() }
		notify(player, "New quest from the Old Man: catch the Phantom Steed in the Forgotten Kingdom!")
		QuestTargets.ForQuest(player, data, D.QUEST_ID, root, "A Phantom Steed is galloping nearby! Look for the glow.")
		pushQuests(player)
		send(player, "accepted", LINES.accepted, { { "bye", "Leave it to me." } })
	elseif id == "claim" and stage == "ready" then
		if Guard.IsBusy(player) then
			send(player, "ready", LINES.busy, { { "claim", "Try again." } })
			return
		end
		local entry = data[QuestData.SAVE_KEY][D.QUEST_ID]
		entry.state, entry.claimedAt = "done", os.time()
		local earned = PlayerState.EarnCash(player, D.REWARD.cash)
		data.capsules = math.clamp((data.capsules or 0) + D.REWARD.capsules, 0, 2147483647)
		PlayerData.SaveNow(player)
		player:SetAttribute(D.HELPED_ATTR, true)
		notify(player, `Quest complete! +${require(game:GetService("ReplicatedStorage").Shared.Format).Commas(earned)} and {D.REWARD.capsules} Pet Capsules.`, "success")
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

-- Rested flag for the client (sleepy / awake), once the profile is loaded.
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
	p.ObjectText = "Old Man"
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
	local HttpService = game:GetService("HttpService")
	local hook = Instance.new("BindableFunction")
	hook.Name = "OldManStudioTest"
	hook.OnInvoke = function(player: Player, what: string, a: string?)
		if what == "talk" then
			open(player)
		elseif what == "choose" then
			lastAction[player] = nil
			onAction(player, a)
		elseif what == "reset" then -- wipe this player's Old Man progress, met flag included (QA only)
			local data = dataOf(player)
			if data then
				data[QuestData.SAVE_KEY][D.QUEST_ID] = nil
				data[D.STATE_KEY] = nil
				if type(data[NpcMet.SAVE_KEY]) == "table" then
					data[NpcMet.SAVE_KEY][D.QUEST_ID] = nil
				end
				NpcMet.Sync(player, data)
				player:SetAttribute(D.HELPED_ATTR, false)
				pushQuests(player)
			end
		elseif what == "restore" and type(a) == "string" then -- put back a "state" snapshot (QA only)
			local data = dataOf(player)
			local snap = HttpService:JSONDecode(a)
			if data and type(snap) == "table" then
				data[QuestData.SAVE_KEY][D.QUEST_ID] = snap.quest
				data[D.STATE_KEY] = if type(snap.oldMan) == "table" then snap.oldMan else {}
				data[NpcMet.SAVE_KEY] = if type(snap.met) == "table" then snap.met else nil
				if type(snap.stock) == "table" then
					data.capsuleStock = snap.stock
				end
				if type(snap.cash) == "number" then
					data.cash = snap.cash
				end
				if type(snap.capsules) == "number" then
					data.capsules = snap.capsules
				end
				NpcMet.Sync(player, data)
				player:SetAttribute(D.HELPED_ATTR, stageOf(data) == "done")
				pushQuests(player)
				PlayerData.SaveNow(player)
			end
		elseif what == "state" then
			local data = dataOf(player)
			local s = sessions[player]
			return HttpService:JSONEncode({
				node = s and s.node,
				quest = data and data[QuestData.SAVE_KEY][D.QUEST_ID],
				oldMan = data and data[D.STATE_KEY],
				met = data and data[NpcMet.SAVE_KEY],
				stock = data and data.capsuleStock,
				cash = data and data.cash,
				capsules = data and data.capsules,
			})
		end
		return true
	end
	hook.Parent = ServerStorage
end
