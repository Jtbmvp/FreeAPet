--!nonstrict
-- NpcQuestServer (MIDAS, 2026-11-29): the four interior NPCs (igloo, castle,
-- cabin, pyramid). Talk -> dialogue -> short quest -> exclusive pet, once.
-- Server-authoritative: the client only asks; every step is checked here.
-- Reuses the game's own services (PlayerDataService/ProfileStore save,
-- AnimalService + HomeService to give the pet, NotifyService toasts) and
-- never touches the DataStore itself. Quest state: data.npcQuests[npcId] =
--   { state = "active" | "done", progress = n, found = { ["1"] = true }, petUid = id }
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Folder = ReplicatedStorage:WaitForChild("NpcQuests")
local QuestData = require(Folder:WaitForChild("QuestData"))
QuestData.Register() -- exclusive species, before any profile is prepared

local Services = ServerScriptService:WaitForChild("Server"):WaitForChild("Services")
local Config = require(ReplicatedStorage.Shared.Config)
local BattleMath = require(ReplicatedStorage.Shared.BattleMath)
local PlayerData = require(Services.PlayerDataService)
local AnimalService = require(Services.AnimalService)
local HomeService = require(Services.HomeService)
local ProgressionService = require(Services.ProgressionService)
local NotifyService = require(Services.NotifyService)
local Guard = require(Services.PlayerMutationGuard)

local Remotes = Folder:WaitForChild("Remotes")
local DialogRemote = Remotes:WaitForChild("Dialog") :: RemoteEvent -- server -> client
local ActionRemote = Remotes:WaitForChild("Action") :: RemoteEvent -- client -> server
local StateRemote = Remotes:WaitForChild("State") :: RemoteEvent -- server -> client

local IDLE_ANIMATION = "rbxassetid://507766388" -- Roblox R15 idle
local GUARD_OWNER = "npcQuest"

type Session = { npcId: string, stage: string, at: number }
local sessions: { [Player]: Session } = {}
local lastAction: { [Player]: number } = {}
local npcRoots: { [string]: BasePart } = {}
local items: { [string]: { [string]: BasePart } } = {} -- itemSet -> index -> hit part

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function near(player: Player, part: BasePart?, distance: number): boolean
	local root = rootOf(player)
	return root ~= nil and part ~= nil and (root.Position - part.Position).Magnitude <= distance
end

local function questsOf(player: Player): { [string]: any }?
	local data = PlayerData.Get(player) :: any
	if not data or not PlayerData.IsReady(player) then
		return nil
	end
	local quests = data[QuestData.SAVE_KEY]
	if type(quests) ~= "table" then
		quests = {}
		data[QuestData.SAVE_KEY] = quests
	end
	return quests
end

local function stageOf(npc: any, entry: any): string
	if not entry then
		return "offer"
	elseif entry.state == "done" then
		return "done"
	elseif (entry.progress or 0) >= npc.quest.goal then
		return "ready"
	end
	return "active"
end

local function pushState(player: Player)
	local quests = questsOf(player)
	if not quests then
		return
	end
	local view = {}
	for _, id in QuestData.Order do
		local npc = QuestData.Npcs[id]
		local entry = quests[id]
		local found = {}
		if entry and type(entry.found) == "table" then
			for key in entry.found do
				table.insert(found, key)
			end
		end
		view[id] = {
			stage = stageOf(npc, entry),
			progress = if entry then math.min(entry.progress or 0, npc.quest.goal) else 0,
			goal = npc.quest.goal,
			found = found,
		}
	end
	StateRemote:FireClient(player, view)
end

local function notify(player: Player, text: string, kind: string?)
	NotifyService.Send(player, { text = text, kind = kind or "info", icon = "info" } :: any)
end

local function addProgress(player: Player, npcId: string, amount: number)
	local quests = questsOf(player)
	local npc = QuestData.Npcs[npcId]
	local entry = quests and quests[npcId]
	if not entry or entry.state ~= "active" then
		return
	end
	local before = entry.progress or 0
	if before >= npc.quest.goal then
		return
	end
	entry.progress = math.min(npc.quest.goal, before + amount)
	if entry.progress >= npc.quest.goal then
		notify(player, `{npc.quest.label}: {entry.progress}/{npc.quest.goal}! Go back to {npc.name}.`, "success")
	else
		notify(player, `{npc.quest.label}: {entry.progress}/{npc.quest.goal}`)
	end
	pushState(player)
end

local function openDialog(player: Player, npcId: string)
	local npc = QuestData.Npcs[npcId]
	local quests = questsOf(player)
	if not npc or not quests or player:GetAttribute("InBattle") then
		return
	end
	if not near(player, npcRoots[npcId], QuestData.TALK_DISTANCE) then
		return
	end
	local stage = stageOf(npc, quests[npcId])
	sessions[player] = { npcId = npcId, stage = stage, at = os.clock() }
	local pages = if stage == "offer"
		then npc.lines.offer
		elseif stage == "active" then { npc.lines.active }
		elseif stage == "ready" then { npc.lines.ready }
		else { npc.lines.done }
	DialogRemote:FireClient(player, {
		kind = "open",
		npcId = npcId,
		stage = stage,
		name = npc.name,
		title = npc.title,
		pages = pages,
		petId = npc.petId,
		progress = if quests[npcId] then quests[npcId].progress or 0 else 0,
		goal = npc.quest.goal,
		label = npc.quest.label,
	})
end

local function grantPet(player: Player, npc: any, entry: any): boolean
	local data = PlayerData.Get(player) :: any
	if not data or Guard.IsBusy(player) or not Guard.Acquire(player, GUARD_OWNER) then
		return false
	end
	local speciesId = npc.petId
	local uid = HttpService:GenerateGUID(false)
	local saved = {
		speciesId = speciesId,
		size = 1,
		slot = 0,
		location = "Inventory",
		level = 1,
		xp = 0,
		hp = BattleMath.Stats(speciesId, 1).hp,
		origin = {
			ownerUserId = player.UserId,
			ownerName = player.DisplayName,
			capturedAt = os.time(),
			place = npc.origin,
		},
	}
	local record = AnimalService.Restore(uid, saved :: any, player.UserId)
	if not record then
		Guard.Release(player, GUARD_OWNER)
		warn(`[NpcQuest] species {speciesId} is not registered`)
		return false
	end
	-- Pet + quest marker go into the same profile snapshot. Receive writes the
	-- save entry (free base pad, else inventory) and marks the Index.
	entry.state, entry.petUid, entry.claimedAt = "done", uid, os.time()
	entry.found = nil
	HomeService.Receive(player, record)
	if not data.animals[uid] then
		data.animals[uid] = saved
	end
	local confirming = PlayerData.SaveConfirmed(player, function(snapshot: any)
		local q = snapshot[QuestData.SAVE_KEY]
		return type(q) == "table" and q[npc.id] ~= nil and q[npc.id].state == "done"
	end, function()
		Guard.Release(player, GUARD_OWNER)
	end)
	if not confirming then
		Guard.Release(player, GUARD_OWNER)
	else
		task.delay(65, function() -- SaveConfirmed gives up after 60 s; never keep the lock
			Guard.Release(player, GUARD_OWNER)
		end)
	end
	return true
end

local function onAction(player: Player, npcId: unknown, action: unknown)
	if typeof(npcId) ~= "string" or typeof(action) ~= "string" or #npcId > 16 or #action > 16 then
		return
	end
	local session = sessions[player]
	if action == "close" then
		if session and session.npcId == npcId then
			sessions[player] = nil
		end
		return
	end
	local now = os.clock()
	if now - (lastAction[player] or -math.huge) < 0.4 then
		return
	end
	lastAction[player] = now
	local npc = QuestData.Npcs[npcId]
	local quests = questsOf(player)
	if not npc or not quests or not session or session.npcId ~= npcId or now - session.at > 300 then
		return
	end
	if player:GetAttribute("InBattle") or not near(player, npcRoots[npcId], QuestData.TALK_DISTANCE) then
		return
	end
	local entry = quests[npcId]
	local stage = stageOf(npc, entry)
	if action == "accept" and stage == "offer" then
		quests[npcId] = { state = "active", progress = 0, found = {}, acceptedAt = os.time() }
		sessions[player] = nil
		DialogRemote:FireClient(player, { kind = "accepted", npcId = npcId })
		notify(player, `New quest from {npc.name}: {npc.quest.label} 0/{npc.quest.goal}`)
		pushState(player)
	elseif action == "claim" and stage == "ready" then
		if grantPet(player, npc, entry) then
			sessions[player] = nil
			local pet = QuestData.Pets[npc.petId]
			DialogRemote:FireClient(player, {
				kind = "reward",
				npcId = npcId,
				name = npc.name,
				title = npc.title,
				text = npc.lines.reward,
				petId = npc.petId,
				petName = pet.displayName,
			})
			notify(player, `You got an exclusive pet: {pet.displayName}!`, "success")
			pushState(player)
		else
			DialogRemote:FireClient(player, { kind = "busy", npcId = npcId })
		end
	end
end

-- Items: one ProximityPrompt each; the server owns who found what.
local function onItem(player: Player, itemSet: string, index: string, hit: BasePart)
	local quests = questsOf(player)
	if not quests or player:GetAttribute("InBattle") or not near(player, hit, QuestData.ITEM_DISTANCE) then
		return
	end
	for npcId, npc in QuestData.Npcs do
		if npc.quest.kind == "collect" and npc.quest.itemSet == itemSet then
			local entry = quests[npcId]
			if entry and entry.state == "active" then
				entry.found = if type(entry.found) == "table" then entry.found else {}
				if not entry.found[index] then
					entry.found[index] = true
					addProgress(player, npcId, 1)
				end
			end
		end
	end
end

-- Captures: wrap the existing outcome entry point (called by BattleService and
-- CarryService only after the pet is confirmed in the save). Pass-through.
local originalOutcome = ProgressionService.Outcome
ProgressionService.Outcome = function(player: Player, kind: string, level: number, participants, token: string, ...)
	local ok = originalOutcome(player, kind, level, participants, token, ...)
	if ok and kind == "capture" then
		task.defer(function()
			local record = AnimalService.Get(token)
			local species = record and Config.Species[record.speciesId]
			if not species then
				return
			end
			for npcId, npc in QuestData.Npcs do
				if npc.quest.kind == "capture" and species.biome == npc.quest.biome then
					addProgress(player, npcId, 1)
				end
			end
		end)
	end
	return ok
end

local function setupNpc(npcId: string, model: Model)
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		warn(`[NpcQuest] {npcId} NPC has no HumanoidRootPart`)
		return
	end
	npcRoots[npcId] = root
	local prompt = root:FindFirstChild("TalkPrompt") :: ProximityPrompt?
	if not prompt then
		local p = Instance.new("ProximityPrompt")
		p.Name = "TalkPrompt"
		p.ActionText = "Talk"
		p.ObjectText = QuestData.Npcs[npcId].name
		p.KeyboardKeyCode = Enum.KeyCode.E
		p.HoldDuration = 0
		p.MaxActivationDistance = 10
		p.RequiresLineOfSight = false
		p.Parent = root
		prompt = p
	end
	(prompt :: ProximityPrompt).Triggered:Connect(function(player)
		openDialog(player, npcId)
	end)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
		animator.Parent = humanoid
		local animation = Instance.new("Animation")
		animation.AnimationId = IDLE_ANIMATION
		local ok, track = pcall(function()
			return (animator :: Animator):LoadAnimation(animation)
		end)
		if ok and track then
			track.Looped = true
			track.Priority = Enum.AnimationPriority.Idle
			track:Play(0.3, 1, model:GetAttribute("IdleSpeed") or 0.9)
		end
	end
end

local function setupItems()
	local root = Workspace:WaitForChild("NpcQuestItems", 30)
	if not root then
		warn("[NpcQuest] Workspace.NpcQuestItems is missing")
		return
	end
	for _, set in root:GetChildren() do
		items[set.Name] = {}
		for _, item in set:GetChildren() do
			local hit = item:FindFirstChild("Hit")
			local index = item:GetAttribute("ItemIndex")
			local prompt = hit and hit:FindFirstChildOfClass("ProximityPrompt")
			if hit and hit:IsA("BasePart") and prompt and index ~= nil then
				local key = tostring(index)
				items[set.Name][key] = hit
				prompt.Triggered:Connect(function(player)
					onItem(player, set.Name, key, hit)
				end)
			end
		end
	end
end

for _, npcId in QuestData.Order do
	local npc = QuestData.Npcs[npcId]
	task.spawn(function()
		local interiors = Workspace:WaitForChild("Map"):WaitForChild("Interiors", 30)
		local room = interiors and interiors:WaitForChild(npc.interior, 30)
		local model = room and room:WaitForChild("QuestNpc", 30)
		if model then
			setupNpc(npcId, model :: Model)
		else
			warn(`[NpcQuest] {npc.interior}.QuestNpc is missing`)
		end
	end)
end
task.spawn(setupItems)

ActionRemote.OnServerEvent:Connect(onAction)

local function watch(player: Player)
	local function ready()
		if player:GetAttribute("DataLoaded") == true then
			pushState(player)
		end
	end
	player:GetAttributeChangedSignal("DataLoaded"):Connect(ready)
	-- The client asks again once its UI is up (it may load after the first push).
	ready()
end
Remotes:WaitForChild("Ready").OnServerEvent:Connect(function(player)
	pushState(player)
end)
Players.PlayerAdded:Connect(watch)
for _, player in Players:GetPlayers() do
	task.spawn(watch, player)
end
Players.PlayerRemoving:Connect(function(player)
	sessions[player], lastAction[player] = nil, nil
end)

-- Studio-only QA hook: stands in for a ProximityPrompt trigger (same checks).
if game:GetService("RunService"):IsStudio() then
	local hook = Instance.new("BindableFunction")
	hook.Name = "NpcQuestStudioTest"
	hook.OnInvoke = function(player: Player, what: string, a: string, b: string?)
		if what == "talk" then
			openDialog(player, a)
		elseif what == "item" and b and items[a] and items[a][b] then
			onItem(player, a, b, items[a][b])
		elseif what == "debug" then
			local s = sessions[player]
			local q = questsOf(player)
			return `session={s and s.npcId} stage={s and s.stage} age={s and os.clock() - s.at} last={lastAction[player]} now={os.clock()} quest={q and q[a] and q[a].state} near={near(player, npcRoots[a], QuestData.TALK_DISTANCE)}`
		end
		return true
	end
	hook.Parent = game:GetService("ServerStorage")
end
