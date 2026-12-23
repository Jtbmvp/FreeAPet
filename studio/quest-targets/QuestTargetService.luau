--!nonstrict
-- ServerScriptService.QuestTargetService (ModuleScript, 2026-12-15): the pet an NPC quest asks for.
-- When a player accepts a capture quest (Fisherman: Spirit Wolf, Thirsty Man: Sand Wyrm), one wild pet
-- of that species is placed 30-55 studs from the NPC for that player only: model attribute
-- QuestTarget = UserId, half HP, boosted capture chance (BattleService), only that player may battle or
-- carry it (WorldInteractionService / BattleService), no TTL. It is spawned again only when it vanished
-- without being caught (player left, server restart) and the player talks to the NPC again.
-- Saved in the quest entry: targetSpawns (count), targetSpawnedAt.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local QuestData = require(ReplicatedStorage:WaitForChild("NpcQuests"):WaitForChild("QuestData"))
local Services = ServerScriptService:WaitForChild("Server"):WaitForChild("Services")
local AnimalService = require(Services.AnimalService)
local NotifyService = require(Services.NotifyService)
local PlayerData = require(Services.PlayerDataService)

local M = {}
M.HP_FRACTION = 0.5
local MIN_DIST, MAX_DIST, MAX_RISE = 30, 55, 10

local live: { [string]: any } = {} -- "<userId>:<questId>" -> AnimalRecord
local rng = Random.new()

local function keyOf(player: Player, questId: string): string
	return `{player.UserId}:{questId}`
end

-- The player's quest pet if it still exists and is not caught (Wild or in battle).
function M.Find(player: Player, questId: string): any
	local record = live[keyOf(player, questId)]
	if record and AnimalService.Get(record.id) == record and record.ownerUserId == nil then
		return record
	end
	live[keyOf(player, questId)] = nil
	return nil
end

local function groundParams(): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local map = Workspace:FindFirstChild("Map")
	local collision = map and map:FindFirstChild("Collision")
	params.FilterDescendantsInstances = { collision or map or Workspace, Workspace.Terrain }
	params.RespectCanCollide = true
	params.IgnoreWater = false
	return params
end

-- A walkable spot a short walk from the NPC, on about the same level.
local function findSpot(npcRoot: BasePart): Vector3?
	local params = groundParams()
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = params.FilterDescendantsInstances
	overlap.RespectCanCollide = true
	local base = Workspace:Raycast(npcRoot.Position + Vector3.new(0, 2, 0), Vector3.new(0, -30, 0), params)
	local baseY = if base then base.Position.Y else npcRoot.Position.Y - 3
	for _ = 1, 32 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(MIN_DIST, MAX_DIST)
		local at = npcRoot.Position + Vector3.new(math.cos(angle) * dist, 0, math.sin(angle) * dist)
		local hit = Workspace:Raycast(Vector3.new(at.X, baseY + 40, at.Z), Vector3.new(0, -80, 0), params)
		if hit and hit.Material ~= Enum.Material.Water and hit.Normal.Y > 0.8 and math.abs(hit.Position.Y - baseY) <= MAX_RISE then
			-- room for the pet: nothing solid in a small box above the spot
			if #Workspace:GetPartBoundsInBox(CFrame.new(hit.Position + Vector3.new(0, 4, 0)), Vector3.new(6, 6, 6), overlap) == 0 then
				return hit.Position
			end
		end
	end
	return nil
end

-- Called by the NPC script when the quest is accepted and whenever the player talks to the NPC while
-- the quest is active. Spawns only when the player has no live quest pet. Returns true if it spawned.
function M.ForQuest(player: Player, data: any, questId: string, npcRoot: BasePart, message: string): boolean
	local npc = QuestData.Npcs[questId]
	local entry = data[QuestData.SAVE_KEY][questId]
	local species = npc and npc.quest.species
	if not species or type(entry) ~= "table" or entry.state ~= "active" or (entry.progress or 0) >= npc.quest.goal then
		return false
	end
	if M.Find(player, questId) then
		return false
	end
	local spot = findSpot(npcRoot)
	local record = spot and AnimalService.SpawnQuestTarget(species, spot, player.UserId, M.HP_FRACTION)
	if not record then
		warn(`[QuestTargetService] no spot for {species} near {npcRoot:GetFullName()}`)
		return false
	end
	live[keyOf(player, questId)] = record
	entry.targetSpawns = (tonumber(entry.targetSpawns) or 0) + 1
	entry.targetSpawnedAt = os.time()
	-- only this player is told; the last sentence of `message` ("Look for the glow.") is the small line under it
	NotifyService.WildSpawn(species, player, message:match("[!.] (.+)$"))
	return true
end

-- A player who leaves takes their (uncaught, not battling) quest pets with them.
Players.PlayerRemoving:Connect(function(player)
	local prefix = `{player.UserId}:`
	for key, record in live do
		if key:sub(1, #prefix) == prefix then
			live[key] = nil
			if AnimalService.Get(record.id) == record and record.ownerUserId == nil and record.state == "Wild" then
				AnimalService.Remove(record)
			end
		end
	end
end)

-- Quest done some other way (caught another one of the species): the leftover quest pet leaves.
task.spawn(function()
	while true do
		task.wait(5)
		for key, record in live do
			local userId, questId = key:match("^(%d+):(.+)$")
			local player = Players:GetPlayerByUserId(tonumber(userId) :: number)
			local data = player and PlayerData.Get(player) :: any
			local quests = data and data[QuestData.SAVE_KEY]
			local entry = type(quests) == "table" and quests[questId]
			local npc = QuestData.Npcs[questId]
			if type(entry) == "table" and npc and (entry.state == "done" or (entry.progress or 0) >= npc.quest.goal) then
				if AnimalService.Get(record.id) == record and record.ownerUserId == nil and record.state == "Wild" then
					live[key] = nil
					AnimalService.Remove(record)
				elseif AnimalService.Get(record.id) ~= record or record.ownerUserId ~= nil then
					live[key] = nil
				end
			end
		end
	end
end)

-- Studio-only QA: ServerStorage.QuestTargetStudioTest:Invoke(player, "find" | "despawn", questId)
if game:GetService("RunService"):IsStudio() then
	local hook = Instance.new("BindableFunction")
	hook.Name = "QuestTargetStudioTest"
	hook.OnInvoke = function(player: Player, what: string, questId: string)
		local record = M.Find(player, questId)
		if what == "despawn" and record then
			AnimalService.Remove(record)
			return true
		elseif what == "find" then
			return record and record.model and { id = record.id, pos = record.model:GetPivot().Position, hp = record.hp, state = record.state } or false
		end
		return false
	end
	hook.Parent = game:GetService("ServerStorage")
end

return M
