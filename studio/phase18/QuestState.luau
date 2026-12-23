--!strict
-- Pure quest state machine over the live profile table. No services, no yields.
-- Persisted: Active -> ObjectiveCompleted -> Claimed. NotAccepted = no entry.
-- ReadyToClaim is derived: ObjectiveCompleted and nothing blocks the reward right now.
local Registry = require(script.Parent.QuestRegistry)
local State = {}

local function finiteTime(now: number)
	assert(type(now) == "number" and now == now and now >= 0 and now < math.huge, "invalid time")
end

-- False for a profile written by a newer server, or damaged. Such a save is left exactly as it is.
function State.supported(data: any): boolean
	local root = data[Registry.saveKey]
	return root == nil or (type(root) == "table" and root.version == 1 and type(root.quests) == "table" and type(root.interiors) == "table")
end

function State.root(data: any): any
	local root = data[Registry.saveKey]
	if root == nil then
		root = { version = 1, quests = {}, interiors = {} }
		data[Registry.saveKey] = root
	end
	assert(State.supported(data), "unsupported quest save")
	return root
end

function State.entry(data: any, questId: string): any
	return if Registry.byId[questId] then State.root(data).quests[questId] else nil
end

function State.status(data: any, questId: string, blocked: boolean?): string
	local e = State.entry(data, questId)
	if not e then return "NotAccepted" end
	if e.state == "ObjectiveCompleted" and not blocked then return "ReadyToClaim" end
	return e.state
end

function State.stage(data: any, questId: string): any
	local e = State.entry(data, questId)
	return if e and e.state == "Active" then Registry.byId[questId].stages[e.stage] else nil
end

function State.accept(data: any, questId: string, now: number): (boolean, string)
	finiteTime(now)
	if not Registry.byId[questId] then return false, "UnknownQuest" end
	local quests = State.root(data).quests
	if quests[questId] then return false, "AlreadyAccepted" end
	quests[questId] = { state = "Active", stage = 1, found = {}, attempts = 0, acceptedAt = now }
	return true, "Accepted"
end

local function advance(questId: string, e: any, now: number)
	e.stage += 1
	e.found = {}
	if e.stage > #Registry.byId[questId].stages then
		e.stage = #Registry.byId[questId].stages
		e.state, e.completedAt = "ObjectiveCompleted", now
	end
end

-- A world interaction the SERVER verified (distance, alive, not battling).
-- Trail points are ordered so the player follows the story instead of sweeping objects.
function State.discover(data: any, questId: string, pointId: string, now: number): (boolean, string)
	finiteTime(now)
	local stage = State.stage(data, questId)
	if not stage then return false, "NotActive" end
	if stage.kind == "encounter" then return false, "WrongStage" end
	local e = State.entry(data, questId)
	local at = table.find(stage.points, pointId)
	if not at then return false, "WrongPoint" end
	if e.found[pointId] then return false, "AlreadyFound" end
	for i = 1, at - 1 do
		if not e.found[stage.points[i]] then return false, "OutOfOrder" end
	end
	e.found[pointId] = true
	if at == #stage.points then
		advance(questId, e, now)
		return true, if e.state == "ObjectiveCompleted" then "ObjectiveCompleted" else "StageCompleted"
	end
	return true, "Found"
end

-- Only QuestEncounters calls this, after matching an issued encounter.
function State.winEncounter(data: any, questId: string, encounterDefId: string, now: number): (boolean, string)
	finiteTime(now)
	local stage = State.stage(data, questId)
	if not stage then return false, "NotActive" end
	if stage.kind ~= "encounter" or stage.encounter ~= encounterDefId then return false, "WrongStage" end
	local e = State.entry(data, questId)
	advance(questId, e, now)
	return true, if e.state == "ObjectiveCompleted" then "ObjectiveCompleted" else "StageCompleted"
end

-- Objects this player already picked up (canteen, relic). Their client stops showing them; other players still see them.
function State.taken(data: any): { [string]: boolean }
	local out = {}
	for _, id in Registry.order do
		local e = State.entry(data, id)
		if not e then continue end
		for i, stage in Registry.byId[id].stages do
			if stage.kind ~= "recover" then continue end
			for _, point in stage.points do
				if e.state ~= "Active" or e.stage > i or (e.stage == i and e.found[point]) then out[id .. "." .. point] = true end
			end
		end
	end
	return out
end

function State.interiorUnlocked(data: any, interior: string): boolean
	return State.root(data).interiors[interior] == true
end

-- What the Quests panel and the on-screen tracker may show. Point ids stay on the server.
function State.view(data: any, questId: string, blocked: boolean?): any
	local def = Registry.byId[questId]
	local status = State.status(data, questId, blocked)
	local view: any = { questId = questId, key = def.legacyKey, name = def.name, npc = def.npc, status = status }
	local stage = State.stage(data, questId)
	if stage then
		view.objective, view.hint = stage.objective, stage.hint
		view.stage, view.stages = State.entry(data, questId).stage, #def.stages
		if stage.kind == "trail" and #stage.points > 1 then
			view.progress, view.goal = 0, #stage.points
			for _ in State.entry(data, questId).found do view.progress += 1 end
		end
	elseif status == "ReadyToClaim" or status == "ObjectiveCompleted" then
		view.objective = `Return to the {def.npc}.`
		view.returnToNpc = true
	end
	return view
end

-- The shape the existing Quests panel already reads (NpcQuestClient state), by legacy key, plus
-- name, objective and reward for the new text.
function State.panel(data: any): any
	local out = {}
	for _, id in Registry.order do
		local def, status = Registry.byId[id], State.status(data, id)
		local e = State.entry(data, id)
		out[def.legacyKey] = {
			stage = if status == "NotAccepted" then "offer" elseif status == "Active" then "active" elseif status == "Claimed" then "done" else "ready",
			progress = if status == "NotAccepted" then 0 elseif status == "Active" then e.stage - 1 else #def.stages,
			goal = #def.stages, found = {},
			name = def.name, objective = State.view(data, id).objective,
			reward = { cash = def.reward.cash, playerXp = def.reward.playerXp, capsule = def.reward.capsule },
		}
	end
	return out
end

-- Quests in progress: ready to hand in first, then in quest order. The client shows the first one
-- the player has not untracked in the Quests panel.
function State.current(data: any): { any }
	local ready, active = {}, {}
	for _, id in Registry.order do
		local v = State.view(data, id)
		if v.returnToNpc then table.insert(ready, v) elseif v.status == "Active" then table.insert(active, v) end
	end
	return table.move(active, 1, #active, #ready + 1, ready)
end

return table.freeze(State)
