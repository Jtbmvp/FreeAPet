--!strict
-- Additive migration from data.npcQuests / npcMet / story flags. plan() is read only.
-- Everything is read from saved flags, never from what the player owns today. Legacy keys are kept.
-- What it did is written to npcQuestsV2.migration = { version, from, at, review? }.
local Registry = require(script.Parent.QuestRegistry)
local State = require(script.Parent.QuestState)
local Migration = {}
Migration.VERSION = 1

-- Approved by the owner on 2026-12-22. It still runs only when the migration flag is on.
Migration.policy = table.freeze({
	approved = true,
	ActiveOld = "Active", -- already accepted: straight to the new objectives
	CompletedOld = "ObjectiveCompleted", -- work done, never claimed: QuestRewards.due pays only what is outstanding
	ClaimedOld = "Claimed", -- stays claimed: no Cash or XP again. A story capsule never received is still owed
	-- Ambiguous: no state. The quest can be started normally, nothing is paid or removed, and the case is recorded.
	keepInteriorAccess = true, -- anyone who can enter today still can
})

-- Records that do not say clearly what the player already received.
local function ambiguity(quests: any, old: any, gift: any, def: any): string?
	if quests ~= nil and type(quests) ~= "table" then return "npcQuests is not a table" end
	if old ~= nil then
		if type(old) ~= "table" then return "quest entry is not a table" end
		if old.state ~= "active" and old.state ~= "done" then return "unknown quest state" end
		if old.state == "active" and old.claimedAt ~= nil then return "claim time on an unclaimed quest" end
		if old.progress ~= nil and type(old.progress) ~= "number" then return "progress is not a number" end
	end
	if gift ~= nil and type(gift) ~= "table" then return "story record is not a table" end
	if gift and gift[def.giftField] ~= nil and type(gift[def.giftField]) ~= "boolean" then return "story capsule flag is not true or false" end
	return nil
end

function Migration.classify(data: any, questId: string): any
	local def = Registry.byId[questId]
	local quests = data.npcQuests
	local old = if type(quests) == "table" then quests[def.legacyKey] else nil
	local gift = data[def.giftKey]
	local met = data.npcMet
	local issue = ambiguity(quests, old, gift, def)
	local case = "NeverAccepted"
	if issue then
		case = "Ambiguous"
	elseif old then
		case = if old.state == "done" then "ClaimedOld" elseif (old.progress or 0) >= 1 then "CompletedOld" else "ActiveOld"
	end
	return {
		case = case, issue = issue,
		storyCapsule = type(gift) == "table" and gift[def.giftField] == true,
		-- Same rule as the live NpcMet.Has.
		interior = (type(met) == "table" and met[def.legacyKey] == true) or old ~= nil
			or (type(gift) == "table" and next(gift) ~= nil),
	}
end

function Migration.plan(data: any, policy: any): any
	local out = {}
	for _, id in Registry.order do
		local c = Migration.classify(data, id)
		out[id] = {
			from = c, state = policy[c.case], interior = c.interior and policy.keepInteriorAccess == true,
			owedCapsule = c.case == "ClaimedOld" and not c.storyCapsule,
		}
	end
	return out
end

function Migration.apply(data: any, policy: any, now: number): boolean
	assert(policy.approved == true, "migration policy is not approved by the owner")
	assert(now == now and now >= 0 and now < math.huge, "invalid time")
	local root = State.root(data)
	if root.migration then return false end -- once per profile
	local review = {}
	for id, row in Migration.plan(data, policy) do
		if row.state and not root.quests[id] then
			root.quests[id] = {
				state = row.state, stage = if row.state == "Active" then 1 else #Registry.byId[id].stages,
				found = {}, attempts = 0, acceptedAt = now, migrated = true,
				owedCapsule = if row.owedCapsule then true else nil,
			}
		end
		if row.interior or row.state == "Claimed" then root.interiors[Registry.byId[id].interior] = true end
		review[id] = row.from.issue
	end
	root.migration = { version = Migration.VERSION, from = "npcQuests", at = now, review = if next(review) then review else nil }
	return true
end

-- What the server calls once per loaded profile. Never throws; on any error the profile is exactly as before.
function Migration.run(data: any, policy: any, now: number): string
	if policy.approved ~= true then return "NotApproved" end
	local before = data[Registry.saveKey]
	if not State.supported(data) then return "UnsupportedSave" end
	if before and before.migration then
		return if type(before.migration) == "table" and before.migration.version == Migration.VERSION then "AlreadyDone" else "UnsupportedSave"
	end
	local work = table.clone(data)
	if before then
		work[Registry.saveKey] = table.clone(before)
		work[Registry.saveKey].quests, work[Registry.saveKey].interiors = table.clone(before.quests), table.clone(before.interiors)
	end
	local ok = pcall(Migration.apply, work, policy, now)
	if not ok then return "Failed" end
	data[Registry.saveKey] = work[Registry.saveKey]
	return "Migrated"
end

-- Door rule for the cutover: until a profile is migrated, whoever can enter today still can.
function Migration.canEnter(data: any, interior: string): boolean
	local def = Registry.byInterior[interior]
	if not def then return false end
	local root = data[Registry.saveKey]
	if root ~= nil and State.supported(data) then
		if root.interiors[interior] == true then return true end
		if root.migration then return false end
	end
	return Migration.classify(data, def.id).interior
end

return table.freeze(Migration)
