--!strict
-- What a player can do in the world right now, and what happens when they do it.
-- Clues and recoverable objects go through RequestGateway.found; fights go through CombatBridge.
-- deps: isReady, inBattle, get, nearPoint(player, questId, pointId), changed(player, questId, code)
local Registry = require(script.Parent.QuestRegistry)
local State = require(script.Parent.QuestState)
local Objectives = {}
Objectives.__index = Objectives
Objectives.STALE = 60 -- seconds; a fight that never became a battle and never reported is dropped on the next try

function Objectives.new(deps: any, found: (any, string, string) -> (boolean, string), encounters: any, bridge: any): any
	return setmetatable({ deps = deps, found = found, encounters = encounters, bridge = bridge }, Objectives) :: any
end

-- Every world point the quests need, once each. The point id of a fight is its encounter id.
function Objectives.allPoints(): { any }
	local out, seen = {}, {}
	for _, id in Registry.order do
		for _, stage in Registry.byId[id].stages do
			for _, point in stage.points or { stage.encounter } do
				if not seen[id .. "." .. point] then
					seen[id .. "." .. point] = true
					table.insert(out, { questId = id, pointId = point, kind = stage.kind })
				end
			end
		end
	end
	return out
end

-- At most one point per active quest: the next one. Later clues are never sent ahead.
function Objectives.targets(data: any): { any }
	local out = {}
	for _, id in Registry.order do
		local stage = State.stage(data, id)
		if not stage then continue end
		local e = State.entry(data, id)
		for _, point in stage.points or { stage.encounter } do
			if not e.found[point] then
				table.insert(out, { questId = id, pointId = point, kind = stage.kind })
				break
			end
		end
	end
	return out
end

local function fight(self: any, player: any, data: any, questId: string): (boolean, string)
	if not self.bridge.available() then return false, "EncounterUnavailable" end
	-- interact() already checked that the player is not in battle.
	self.encounters:cancelStale(player.UserId, Objectives.STALE)
	local spec, code = self.encounters:open(player.UserId, data, questId)
	if not spec then return false, code end
	local started = self.bridge.start(player, spec, function(result)
		local now = self.deps.get(player)
		if not now then
			self.encounters:cancel(spec.ownerUserId)
			return
		end
		local won, outcome = self.encounters:resolve(now, result)
		if outcome == "InvalidResult" and self.encounters:active(spec.ownerUserId) == spec then
			-- Unknown outcome: never a win, and never a lockout. (Reports about another fight are ignored.)
			warn(`[Phase18] unusable result for {spec.definitionId}: {outcome}`)
			self.encounters:cancel(spec.ownerUserId)
			outcome = "Retry"
		end
		if won or outcome == "Retry" or outcome == "Failed" or outcome == "CaptureNotAllowed" then
			self.deps.changed(player, questId, outcome)
		end
	end)
	if not started and self.encounters:active(player.UserId) == spec then
		self.encounters:cancel(player.UserId)
		State.entry(data, questId).attempts -= 1 -- it never began
		return false, "EncounterFailed"
	end
	return true, "EncounterStarted"
end

-- The object's server-side prompt fired. Everything is checked again.
function Objectives.interact(self: any, player: any, questId: string, pointId: string): (boolean, string)
	local deps = self.deps
	if not Registry.byId[questId] then return false, "UnknownQuest" end
	if not deps.isReady(player) then return false, "ProfileNotReady" end
	local data = deps.get(player)
	local stage = State.stage(data, questId)
	if not stage then return false, "NotActive" end
	if stage.kind ~= "encounter" then return self.found(player, questId, pointId) end
	if pointId ~= stage.encounter then return false, "WrongPoint" end
	if deps.inBattle(player) then return false, "InBattle" end
	if not deps.nearPoint(player, questId, pointId) then return false, "TooFar" end
	return fight(self, player, data, questId)
end

return Objectives
