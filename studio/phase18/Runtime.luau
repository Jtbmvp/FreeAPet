--!nonstrict
-- Server start-up for Phase 18: remotes, prompts, tracker updates. Nothing calls this yet, and with
-- Phase18Flags as shipped it returns nil without touching the game.
-- Runtime.start(options?) -> handle | nil. options: combat (the battle adapter, used everywhere); Studio only: flags, services (fixtures), presentation (boolean), notify
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Runtime = { POINT_TAG = "Phase18QuestPoint", POINT_DISTANCE = 14, FOLDER = "Phase18", PANEL = "Phase18QuestPanel", ACCESS = "InteriorAccess_" }

-- Quest NPC models. Their old prompt is taken out of the world while the new quests are on.
local MODELS = { Fisherman = "Gui", ["Thirsty Man"] = "Thirsty Man", ["Ice Fisherman"] = "FisherMan", ["Old Man"] = "OldMan" }
-- Where they stand. Used when a model lost its name (it happened on 2026-12-22): an NPC without a prompt is a dead end.
local NEAR = { Fisherman = Vector3.new(1231, 22, 3610), ["Thirsty Man"] = Vector3.new(1359, -13, 4484), ["Ice Fisherman"] = Vector3.new(663, 48, 4421), ["Old Man"] = Vector3.new(-254, 73, 3516) }
-- Attributes their own scripts read to look recovered. Those scripts set them for the old quests only.
local BETTER = { LastDrop = "ThirstyHealed", FrozenTrial = "IceFisherHelped", RoyalRelic = "OldManHelped" }
local OPENED = { Cabin = "The Cabin", Pyramid = "The Pyramid", Igloo = "The Igloo", Castle = "The Castle" }
local ACTION = { trail = "Inspect", recover = "Pick up", encounter = "Challenge" }
local NOTICE = {
	EncounterUnavailable = "This battle isn't ready yet.", EncounterFailed = "The battle could not start. Try again.",
	Retry = "You can try again.", OutOfOrder = "Something else comes first.",
}

-- By attribute, then by name, then whoever stands there.
local function npcModel(id: string, name: string?, spot: Vector3): Model?
	local best, distance = nil, 12
	for _, model in Workspace:GetChildren() do
		if not model:IsA("Model") or Players:GetPlayerFromCharacter(model) then continue end
		if model:GetAttribute("MerchantId") == id and model:FindFirstChild("HumanoidRootPart") then return model end
		local root = model:FindFirstChildOfClass("Humanoid") and model:FindFirstChild("HumanoidRootPart")
		local d = root and (root.Position - spot).Magnitude
		if d and d < distance then best, distance = model, d end
	end
	local named = name and Workspace:FindFirstChild(name)
	return if named and named:IsA("Model") and named:FindFirstChild("HumanoidRootPart") then named else best
end

-- The published game takes the battle adapter and nothing else: no flag, fixture or notice can be overridden there.
function Runtime.allowed(options: any?, studio: boolean): any
	local given = options or {}
	return if studio then given else { combat = given.combat }
end

function Runtime.start(options: any?): any
	local opt = Runtime.allowed(options, RunService:IsStudio())
	local flags = setmetatable(table.clone(opt.flags or {}), { __index = require(script.Parent.Phase18Flags) })
	if not flags.runtime then return nil end
	assert(not ReplicatedStorage:FindFirstChild(Runtime.FOLDER), "Phase 18 is already running")
	assert(not flags.doors or flags.quests, "doors need the new quests, or nobody could open them")

	local Registry = require(script.Parent.QuestRegistry)
	local Merchants = require(script.Parent.MerchantRegistry)
	local State = require(script.Parent.QuestState)
	local Objectives = require(script.Parent.QuestObjectives)
	local Migration = require(script.Parent.QuestMigration)
	local Stock = require(script.Parent.Stock)
	local services = opt.services
	local PlayerData = if services then services.PlayerData else require(ServerScriptService.Server.Services.PlayerDataService)
	local notify = opt.notify or function(player, text, kind)
		require(ServerScriptService.Server.Services.NotifyService).Send(player, { text = text, kind = kind, icon = "info" })
	end

	-- Quest fights run in the real battle system. A test may pass its own adapter.
	local combat = opt.combat or (if flags.encounters then require(script.Parent.CombatAdapter).new() else nil)
	if flags.quests and not (flags.encounters and combat and combat.available()) then
		-- Never offer real players a quest that cannot be finished.
		assert(RunService:IsStudio(), "quests need working battles: Combat.QuestBattle, Battle.enabled and the encounters flag")
		warn("[Phase18] quest fights are not available: the quests cannot be finished")
	end
	local made: { Instance }, connections = {}, {}
	local roots: { [string]: BasePart }, points = {}, {}
	local running = true
	local ready: { [Player]: boolean } = {} -- profile loaded and migration done
	local adapter

	local folder = Instance.new("Folder")
	folder.Name = Runtime.FOLDER
	local request, push = Instance.new("RemoteFunction"), Instance.new("RemoteEvent")
	request.Name, push.Name = "Request", "Push"
	request.Parent, push.Parent = folder, folder
	folder:SetAttribute("Shops", flags.shops == true) -- the old TravelerShop stops selling while this is on
	table.insert(made, folder)

	local function near(player: Player, part: BasePart?, distance: number): boolean
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		return part ~= nil and part.Parent ~= nil and humanoid ~= nil and humanoid.Health > 0 and root ~= nil
			and (root.Position - part.Position).Magnitude <= distance
	end
	local function pointPart(questId: string, pointId: string): BasePart?
		return points[questId .. "." .. pointId]
	end

	local function capsuleCard(id: string): any
		local def = Stock.definition("Capsule", id)
		return { name = def.name, icon = def.icon }
	end

	-- The objects this player may use now: object -> prompt text.
	local function targetsOf(data: any): { [string]: string }
		local targets = {}
		for _, t in Objectives.targets(data) do
			-- By id, not by reference: a part that is streamed out arrives as nil.
			if pointPart(t.questId, t.pointId) then
				targets[t.questId .. "." .. t.pointId] = if t.kind == "encounter" then Registry.encounters[t.pointId].promptText or ACTION.encounter else ACTION[t.kind]
			end
		end
		return targets
	end

	-- After the reward the NPC looks better, for this player: he drinks, his bucket is full, he is rested.
	local function comfort(player: Player)
		if not flags.quests or not ready[player] or not PlayerData.IsReady(player) then return end
		for questId, attribute in BETTER do
			if player:GetAttribute(attribute) ~= true and State.status(PlayerData.Get(player), questId) == "Claimed" then player:SetAttribute(attribute, true) end
		end
	end

	-- Tracker text plus those objects. Sent on change only.
	local function refresh(player: Player)
		if not flags.quests or not ready[player] or not PlayerData.IsReady(player) then return end
		local data = PlayerData.Get(player)
		if State.supported(data) then -- otherwise no quests are shown, but the doors below keep the old rule
			push:FireClient(player, "Tracker", { quests = State.current(data), targets = targetsOf(data), taken = State.taken(data) })
			if combat and combat.show then -- the opponent waits at its place, for this player only
				local creatures = {}
				for _, t in Objectives.targets(data) do
					if t.kind == "encounter" and pointPart(t.questId, t.pointId) then creatures[t.questId .. "." .. t.pointId] = Registry.encounters[t.pointId] end
				end
				combat.show(player, creatures)
			end
		end
		comfort(player)
		-- Interior doors: the patched door scripts read this instead of NpcMet_<key>.
		if flags.doors then
			for _, id in Registry.order do
				local def = Registry.byId[id]
				player:SetAttribute(Runtime.ACCESS .. def.legacyKey, Migration.canEnter(data, def.interior))
			end
		end
		local panelPush = ServerStorage:FindFirstChild("NpcQuestPush") -- existing bindable of NpcQuestServer
		if panelPush then panelPush:Fire(player) end
	end

	local function questEvent(player: Player, name: string, questId: string, result: any)
		local def = Registry.byId[questId]
		if name == "Accepted" then -- on a card: notifications are hidden while the player is talking
			push:FireClient(player, "Card", { kind = "Accepted", title = "NEW QUEST", quest = def.name, text = def.stages[1].objective })
		elseif name == "Found" or name == "StageCompleted" then
			for _, stage in def.stages do
				local clue = stage.clues and result and stage.clues[result.pointId]
				if clue then notify(player, clue, "info") end
			end
		elseif name == "ObjectiveCompleted" then
			notify(player, `{def.name}: return to the {def.npc}.`, "success")
		elseif name == "Claimed" then
			push:FireClient(player, "Card", { kind = "Claimed", title = "QUEST COMPLETE!", quest = def.name, cash = result.cash, xp = result.playerXp,
				capsule = result.capsule and capsuleCard(result.capsule), unlocked = if flags.doors then OPENED[def.interior] else nil })
		elseif name == "CapsuleGranted" then
			push:FireClient(player, "Card", { kind = "Claimed", title = "KEPT FOR YOU", quest = def.name, capsule = capsuleCard(def.reward.capsule) })
		elseif NOTICE[name] then
			notify(player, NOTICE[name], "info")
		end
		refresh(player)
	end

	adapter = require(script.Parent.LiveAdapter).build({
		lines = require(script.Parent.QuestLines),
		reachable = function(player, npcId, distance) return near(player, roots[npcId], distance) end,
		nearNpc = function(player, questId) return near(player, roots[Registry.byId[questId].npc], 22) end,
		nearPoint = function(player, questId, pointId) return near(player, pointPart(questId, pointId), Runtime.POINT_DISTANCE) end,
		questEvent = questEvent,
		sessionDetail = function(player, npcId)
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local npc = roots[npcId]
			return string.format("distance %.1f, health %d, in battle %s", if root and npc then (root.Position - npc.Position).Magnitude else -1,
				if humanoid then humanoid.Health else -1, tostring(player:GetAttribute("InBattle") == true))
		end,
		sessionClosed = function(player, session, reason)
			push:FireClient(player, "Closed", { sessionId = session.id, reason = reason })
			if session.kind == "Shop" and reason ~= "ClosedByPlayer" and reason ~= "Left" then
				-- Never a shop that just vanishes: say why, and leave a line in the server log.
				if player.Parent and player:GetAttribute("InBattle") ~= true then
					notify(player, if reason == "Expired" then "The shop closed because you were away." else "The shop closed: you moved away from it.", "info")
				end
				local log = adapter.sessions.log
				local e = log[#log]
				print(string.format("[Phase18] %s closed: %s after %.1f s, %.1f s since the last request, %s", e.npc, reason, e.open, e.idle, e.detail))
			end
		end,
		purchaseAccepted = function(player, result) push:FireClient(player, "Purchased", result) end,
		purchaseSaved = function(player, requestId) push:FireClient(player, "PurchaseSaved", { requestId = requestId }) end,
	}, { encounters = flags.encounters, combat = combat, canBrowse = function() return flags.presentation or opt.presentation == true end }, services)

	-- The starter window covers the whole screen until a first pet is chosen, and nothing may open under it.
	-- Same rule as BattleService. A profile without this record is an older one: let it through.
	local function hasStarter(player: Player): boolean
		local starters = PlayerData.IsReady(player) and PlayerData.Get(player).starters
		if type(starters) == "table" and type(starters.choices) == "table" and #starters.choices == 0 then
			notify(player, "Choose your first pet first.", "info")
			return false
		end
		return true
	end
	local function prompt(root: BasePart, name: string, action: string, object: string, triggered: (Player) -> ())
		local p = Instance.new("ProximityPrompt")
		p.Name, p.ActionText, p.ObjectText = name, action, object
		p.KeyboardKeyCode, p.GamepadKeyCode = Enum.KeyCode.E, Enum.KeyCode.ButtonX
		p.MaxActivationDistance, p.RequiresLineOfSight = 10, false
		p.UIOffset = Vector2.new(0, 40)
		p.Triggered:Connect(function(player) if hasStarter(player) then triggered(player) end end) -- every handler re-checks distance, battle and profile on the server
		p.Parent = root
		table.insert(made, p)
		return p
	end
	local function talkPrompt(npcId: string, model: Model?, open: (Player) -> any)
		local root = model and model:FindFirstChild("HumanoidRootPart")
		if not root then
			warn("[Phase18] no model for " .. npcId)
			return
		end
		roots[npcId] = root
		prompt(root, "Phase18Talk", "Talk", npcId, function(player)
			local page = open(player)
			if page then push:FireClient(player, "Page", { page = page, model = model }) end
		end)
	end

	-- Out of the world, not just disabled: a modified client can still fire a disabled prompt.
	local restore: { [Instance]: Instance } = {}
	local function retire(root: BasePart)
		local function take(child: Instance)
			if running and child.Name == "TalkPrompt" and child.Parent == root then
				restore[child] = root
				child.Parent = nil
			end
		end
		table.insert(connections, root.ChildAdded:Connect(function(child) task.defer(take, child) end)) -- old script starting later
		for _, child in root:GetChildren() do take(child) end
	end
	if flags.quests then
		-- The patched NpcQuestServer sends this to the existing Quests panel in place of the old quests.
		local panel = Instance.new("BindableFunction")
		panel.Name = Runtime.PANEL
		panel.OnInvoke = function(player)
			return if ready[player] and PlayerData.IsReady(player) and State.supported(PlayerData.Get(player)) then State.panel(PlayerData.Get(player)) else nil
		end
		panel.Parent = ServerStorage
		table.insert(made, panel)
		for _, id in Registry.order do
			local npc = Registry.byId[id].npc
			local model = npcModel(npc, MODELS[npc], NEAR[npc])
			talkPrompt(npc, model, function(player) return adapter.talk:open(player, id) end)
			if roots[npc] then retire(roots[npc]) end
		end
		local valid = {}
		for _, p in Objectives.allPoints() do valid[p.questId .. "." .. p.pointId] = p end
		local function addPoint(part: Instance)
			local key = `{part:GetAttribute("QuestId")}.{part:GetAttribute("PointId")}`
			local p = valid[key]
			if not p or not part:IsA("BasePart") or points[key] then
				warn(`[Phase18] ignored quest point {part:GetFullName()} ({key})`)
				return
			end
			points[key] = part
			local def = Registry.encounters[p.pointId]
			prompt(part, "Phase18Point", def and def.promptText or ACTION[p.kind], Registry.byId[p.questId].name, function(player)
				local ok, code = adapter.objectives:interact(player, p.questId, p.pointId)
				if not ok and NOTICE[code] then notify(player, NOTICE[code], "info") end
			end)
			for _, player in Players:GetPlayers() do refresh(player) end
		end
		table.insert(connections, CollectionService:GetInstanceAddedSignal(Runtime.POINT_TAG):Connect(addPoint))
		for _, part in CollectionService:GetTagged(Runtime.POINT_TAG) do addPoint(part) end
		table.insert(made, require(script.Parent.QuestPlacements).build(Objectives.allPoints())) -- the final props
		task.wait() -- the tag signal may be deferred
		for key in valid do if not points[key] then warn("[Phase18] no object in the world for " .. key) end end
	end
	local timers: { TextLabel } = {}
	if flags.shops then
		-- Claude 1's shop signs: Shop_<Biome>.RestockSign ... Timer
		for _, shop in Workspace:GetChildren() do
			local sign = shop:IsA("Model") and shop.Name:find("^Shop_") and shop:FindFirstChild("RestockSign")
			local timer = sign and sign:FindFirstChild("Timer", true)
			if timer and timer:IsA("TextLabel") then
				CollectionService:AddTag(timer, "Phase18Restock")
				table.insert(timers, timer)
			end
		end
		for _, id in Merchants.order do
			talkPrompt(id, npcModel(id, nil, Merchants.byId[id].near), function(player) return adapter.merchants:open(player, id) end)
		end
	end

	request.OnServerInvoke = function(player, action, body)
		local ok, result = pcall(adapter.gateway.handle, adapter.gateway, player, action, body)
		if ok then
			-- A joining client asks once: the push sent while it was loading may never have reached it.
			if action == "Tracker" and result.ok then 
				result.targets, result.taken = targetsOf(PlayerData.Get(player)), State.taken(PlayerData.Get(player))
			end
			return result
		end
		warn("[Phase18] request failed: " .. tostring(result))
		return { ok = false, code = "Error" }
	end

	local function loaded(player: Player)
		if not running or ready[player] then return end
		if flags.migration then
			local data = PlayerData.Get(player)
			local code = Migration.run(data, Migration.policy, math.floor(Workspace:GetServerTimeNow()))
			local review = code == "Migrated" and data[Registry.saveKey].migration.review
			for id, issue in review or {} do warn(`[Phase18] migration review: user {player.UserId}, {id}: {issue}`) end
			if code == "Failed" or code == "UnsupportedSave" then warn(`[Phase18] migration {code}: user {player.UserId}`) end
		end
		ready[player] = true
		for _, attribute in BETTER do -- the old scripts write it once more when the profile arrives
			table.insert(connections, player:GetAttributeChangedSignal(attribute):Connect(function() comfort(player) end))
		end
		-- The load hooks run just BEFORE the profile counts as ready: send tracker, prompts and doors after that.
		task.spawn(function()
			while running and ready[player] and player.Parent and not PlayerData.IsReady(player) do task.wait(0.1) end
			if running and ready[player] then refresh(player) end
		end)
	end
	PlayerData.OnLoaded(loaded)
	for _, player in Players:GetPlayers() do -- loaded before Phase 18 started: their hook will not run again
		if PlayerData.IsReady(player) then loaded(player) end
	end
	table.insert(connections, Players.PlayerRemoving:Connect(function(player) ready[player] = nil end))

	-- Signs and open shops count down to this; clients never decide stock.
	folder:SetAttribute("NextRestockAt", adapter.shop:restock().nextRestockAt)
	task.spawn(function()
		while running do
			local nextAt = adapter.shop:restock().nextRestockAt
			if folder:GetAttribute("NextRestockAt") ~= nextAt then folder:SetAttribute("NextRestockAt", nextAt) end
			task.wait(math.clamp(nextAt - Workspace:GetServerTimeNow(), 0.25, 30))
		end
	end)
	folder.Parent = ReplicatedStorage

	return {
		adapter = adapter, refresh = refresh, folder = folder, roots = roots, points = points,
		stop = function()
			running = false
			for _, c in connections do c:Disconnect() end
			if combat and combat.stop then combat.stop() end
			for _, inst in made do inst:Destroy() end
			for p, root in restore do p.Parent = root end
			for _, t in timers do CollectionService:RemoveTag(t, "Phase18Restock") end
			for _, player in Players:GetPlayers() do
				for _, id in Registry.order do player:SetAttribute(Runtime.ACCESS .. Registry.byId[id].legacyKey, nil) end
			end
		end,
	}
end

return Runtime
