--!strict
-- Issues quest encounter specs and consumes their authoritative results exactly once.
-- It never fights: Codex's BattleService receives the spec and reports back.
-- Outcome names are the terminal names of Server.Combat.Sessions.
local Registry = require(script.Parent.QuestRegistry)
local State = require(script.Parent.QuestState)

local MAX_LEVEL = require(game:GetService("ReplicatedStorage").Shared.Config).Progression.pet.maxLevel
local OUTCOMES = { Victory = true, Defeat = true, Surrender = true, Escape = true, Captured = true, Cancelled = true }
for id, def in Registry.encounters do
	assert(def.level >= 1 and def.level <= MAX_LEVEL, `quest level out of range: {id} is {def.level}, pets stop at {MAX_LEVEL}`)
end
local Encounters = {}
Encounters.__index = Encounters

export type Deps = { now: () -> number, newId: () -> string }

function Encounters.new(deps: Deps): any
	return setmetatable({ deps = deps, byId = {}, byOwner = {} }, Encounters) :: any
end

function Encounters.active(self: any, userId: number): any
	return self.byOwner[userId]
end

function Encounters.open(self: any, userId: number, data: any, questId: string): (any, string)
	if self.byOwner[userId] then return nil, "AlreadyOpen" end
	local stage = State.stage(data, questId)
	if not stage then return nil, "NotActive" end
	if stage.kind ~= "encounter" then return nil, "WrongStage" end
	local def = Registry.encounters[stage.encounter]
	local entry = State.entry(data, questId)
	if entry.attempts > 0 and not def.allowRetry then return nil, "RetryNotAllowed" end
	local id = self.deps.newId()
	assert(type(id) == "string" and #id > 0 and not self.byId[id], "encounter id collision")
	entry.attempts += 1
	local spec = table.freeze({
		contract = 1, encounterId = id, definitionId = def.id, questId = questId, ownerUserId = userId,
		speciesId = def.speciesId, level = def.level, startingStatuses = def.startingStatuses,
		allowCapture = def.allowCapture, allowBag = def.allowBag, bagLockedText = def.bagLockedText,
		allowRetry = def.allowRetry, stationary = def.stationary == true, label = def.label,
		promptText = def.promptText, openedAt = self.deps.now(),
	})
	self.byId[id], self.byOwner[userId] = spec, spec
	return spec, "Opened"
end

local function drop(self: any, spec: any)
	self.byId[spec.encounterId] = nil
	if self.byOwner[spec.ownerUserId] == spec then self.byOwner[spec.ownerUserId] = nil end
end

-- data is the OWNER's profile. A mismatching report changes nothing and keeps the
-- real encounter open, so a stray event cannot cancel or complete someone's quest.
function Encounters.resolve(self: any, data: any, result: any): (boolean, string)
	if type(result) ~= "table" or not OUTCOMES[result.outcome] then return false, "InvalidResult" end
	local spec = self.byId[result.encounterId]
	if not spec then return false, "UnknownEncounter" end
	if result.ownerUserId ~= spec.ownerUserId then return false, "WrongOwner" end
	if result.questId ~= spec.questId then return false, "WrongQuest" end
	if result.speciesId ~= spec.speciesId then return false, "WrongSpecies" end
	drop(self, spec)
	if result.outcome == "Victory" then
		return State.winEncounter(data, spec.questId, spec.definitionId, self.deps.now())
	elseif result.outcome == "Captured" then
		return false, "CaptureNotAllowed" -- never progresses; the battle side must have refused it
	end
	return false, if spec.allowRetry then "Retry" else "Failed"
end

-- Leaving, server shutdown or a target that vanished. Quest stays Active and retryable.
function Encounters.cancel(self: any, userId: number): boolean
	local spec = self.byOwner[userId]
	if spec then drop(self, spec) end
	return spec ~= nil
end

function Encounters.cancelStale(self: any, userId: number, age: number): boolean
	local spec = self.byOwner[userId]
	return spec ~= nil and self.deps.now() - spec.openedAt >= age and self:cancel(userId)
end

return table.freeze(Encounters)
