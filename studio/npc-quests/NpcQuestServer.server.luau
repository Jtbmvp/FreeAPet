--!nonstrict
-- NpcQuestServer (MIDAS, 2026-11-29): the four interior NPCs (igloo, castle,
-- cabin, pyramid). Talk -> dialogue -> short quest -> Cash + Pet Capsules, once.
-- Server-authoritative: the client only asks; every step is checked here.
-- Reuses the game's own services (PlayerDataService/ProfileStore save,
-- PlayerStateService.AddCash + data.capsules for the reward, NotifyService toasts) and
-- never touches the DataStore itself. Quest state: data.npcQuests[npcId] =
--   { state = "active" | "done", progress = n, found = { ["1"] = true }, claimedAt = unix }
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Folder = ReplicatedStorage:WaitForChild("NpcQuests")
local QuestData = require(Folder:WaitForChild("QuestData"))

local Services = ServerScriptService:WaitForChild("Server"):WaitForChild("Services")
local Config = require(ReplicatedStorage.Shared.Config)
local PlayerData = require(Services.PlayerDataService)
local AnimalService = require(Services.AnimalService)
local PlayerState = require(Services.PlayerStateService)
local ProgressionService = require(Services.ProgressionService)
local NotifyService = require(Services.NotifyService)
local Guard = require(Services.PlayerMutationGuard)

local Remotes = Folder:WaitForChild("Remotes")
local DialogRemote = Remotes:WaitForChild("Dialog") :: RemoteEvent -- server -> client
local ActionRemote = Remotes:WaitForChild("Action") :: RemoteEvent -- client -> server
local StateRemote = Remotes:WaitForChild("State") :: RemoteEvent -- server -> client

local IDLE_ANIMATION = "rbxassetid://507766388" -- Roblox R15 idle
local IDLE_ANIMATION_R6 = "rbxassetid://180435571" -- Roblox R6 idle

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

-- Phase 18: while the new quests run, their Runtime keeps this BindableFunction here. It returns the
-- panel view (same shape), or nil while the profile loads. The old quests are then neither shown nor advanced.
local function newQuests(): BindableFunction?
	return game:GetService("ServerStorage"):FindFirstChild("Phase18QuestPanel") :: BindableFunction?
end

local function pushState(player: Player)
	local source = newQuests()
	if source then
		local view = source:Invoke(player)
		if view then
			StateRemote:FireClient(player, view)
		end
		return
	end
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
	if newQuests() then
		return
	end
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
		rewardText = QuestData.DescribeReward(npc.reward),
		progress = if quests[npcId] then quests[npcId].progress or 0 else 0,
		goal = npc.quest.goal,
		label = npc.quest.label,
	})
end

-- Cash + Pet Capsules, once. The quest marker goes into the same profile
-- snapshot as the reward, then the profile is saved straight away.
local function grantReward(player: Player, npc: any, entry: any): boolean
	local data = PlayerData.Get(player) :: any
	if not data or Guard.IsBusy(player) then
		return false
	end
	local reward = npc.reward
	entry.state, entry.claimedAt = "done", os.time()
	entry.found = nil
	PlayerState.EarnCash(player, reward.cash)
	data.capsules = math.clamp((data.capsules or 0) + reward.capsules, 0, 2147483647)
	PlayerData.SaveNow(player)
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
		if grantReward(player, npc, entry) then
			sessions[player] = nil
			DialogRemote:FireClient(player, {
				kind = "reward",
				npcId = npcId,
				name = npc.name,
				title = npc.title,
				text = npc.lines.reward,
				cash = npc.reward.cash,
				capsules = npc.reward.capsules,
			})
			notify(player, `Quest reward from {npc.name}: {QuestData.DescribeReward(npc.reward)}!`, "success")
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

-- Captures (BattleService and CarryService report them only after the pet is confirmed in the save).
local function onCaptured(player: Player, speciesId: string)
	local species = Config.Species[speciesId]
	if not species then
		return
	end
	for npcId, npc in QuestData.Npcs do
		local q = npc.quest
		if q.kind == "capture" and (q.biome == nil or species.biome == q.biome) and (q.species == nil or speciesId == q.species) then
			addProgress(player, npcId, 1)
		end
	end
end

local function onOutcome(player: Player, kind: string, token: string)
	if kind ~= "capture" then
		return
	end
	task.defer(function()
		local record = AnimalService.Get(token)
		if record and record.speciesId then
			onCaptured(player, record.speciesId)
		end
	end)
end

-- (2026-12-22, B8) Uses ProgressionService.OnOutcome(hook) when that service offers it. Until then, the old
-- pass-through wrapper keeps captures counting; it goes away by itself, never both at once.
if type((ProgressionService :: any).OnOutcome) == "function" then
	(ProgressionService :: any).OnOutcome(onOutcome)
else
	local originalOutcome = ProgressionService.Outcome
	ProgressionService.Outcome = function(player: Player, kind: string, level: number, participants, token: string, ...)
		local ok = originalOutcome(player, kind, level, participants, token, ...)
		if ok then
			onOutcome(player, kind, token)
		end
		return ok
	end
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
		animation.AnimationId = if humanoid.RigType == Enum.HumanoidRigType.R6 then IDLE_ANIMATION_R6 else IDLE_ANIMATION
		local ok, track = pcall(function()
			return (animator :: Animator):LoadAnimation(animation)
		end)
		if ok and track then
			track.Looped = true
			track.Priority = Enum.AnimationPriority.Idle
			track:Play(0.3, 1, model:GetAttribute("IdleSpeed") or 0.9)
		end
	elseif model:GetAttribute("IdleSway") then
		-- Non-rig NPC (snowman): anchored root, parts welded; gentle bob + sway.
		-- Optional anchored RodRoot (rod welded to it) follows the body and bobs; optional Bobber floats.
		local base = root.CFrame
		local amount = model:GetAttribute("IdleSway") :: number
		local rod = model:FindFirstChild("RodRoot") :: BasePart?
		local rodOffset = rod and base:ToObjectSpace(rod.CFrame)
		local bobber = model:FindFirstChild("Bobber") :: BasePart?
		local bobberBase = bobber and bobber.CFrame
		task.spawn(function()
			local t0 = os.clock()
			while root.Parent do
				local t = os.clock() - t0
				local body = base
					* CFrame.new(0, math.sin(t * 1.4) * 0.06 * amount, 0)
					* CFrame.Angles(0, 0, math.sin(t * 0.8) * math.rad(2) * amount)
				root.CFrame = body
				if rod and rodOffset then
					rod.CFrame = body * rodOffset * CFrame.Angles(math.sin(t * 2.1) * math.rad(3) * amount, 0, 0)
				end
				if bobber and bobberBase then
					bobber.CFrame = bobberBase * CFrame.new(0, math.sin(t * 2.6) * 0.05 * amount, 0)
				end
				task.wait(1 / 20)
			end
		end)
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
	if not npc.interior then
		continue -- outdoor NPC (Fisher): its own script owns prompt, dialogue and reward
	end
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

-- Server-only: other quest owners (FishermanServer) change data.npcQuests and ask for a push.
local ServerStorage = game:GetService("ServerStorage")
local push = ServerStorage:FindFirstChild("NpcQuestPush") or Instance.new("BindableEvent")
push.Name = "NpcQuestPush"
push.Parent = ServerStorage;
(push :: BindableEvent).Event:Connect(function(player: Player)
	if typeof(player) == "Instance" and player:IsA("Player") then
		pushState(player)
	end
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
		elseif what == "capture" then
			onCaptured(player, a) -- same matching as a real capture (a = species id)
		elseif what == "debug" then
			local s = sessions[player]
			local q = questsOf(player)
			return `session={s and s.npcId} stage={s and s.stage} age={s and os.clock() - s.at} last={lastAction[player]} now={os.clock()} quest={q and q[a] and q[a].state} near={near(player, npcRoots[a], QuestData.TALK_DISTANCE)}`
		end
		return true
	end
	hook.Parent = game:GetService("ServerStorage")
end
