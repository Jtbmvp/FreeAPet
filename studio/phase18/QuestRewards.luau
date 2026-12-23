--!strict
-- One-time claim. Reward, Claimed marker and interior access are written with no yield
-- in between, so they always share one profile snapshot: a save has all of them or none.
local Registry = require(script.Parent.QuestRegistry)
local State = require(script.Parent.QuestState)
local Stock = require(script.Parent.Stock)
local Rewards = {}

-- deps: isReady, isBusy, inBattle, nearNpc(player, questId), get, addCash, now,
--       commitXp(player, amount): grants player XP and requests the confirmed save. Called last.
--       save(player): requests a save, when there is no XP to commit.

local function gifted(data: any, def: any): boolean
	local gift = data[def.giftKey]
	return type(gift) == "table" and gift[def.giftField] == true
end

-- What is still owed, read from the saved flags and never from what the player owns today.
-- capsule: not if the old story already gave it. Cash and XP: not if the old quest was paid, whenever that
-- was (before the migration, or because the old scripts ran again after it). Exception: a record the
-- migration could not read proves nothing, so that quest is played and paid normally.
function Rewards.due(data: any, questId: string): any
	local def, entry = Registry.byId[questId], State.entry(data, questId)
	local old = type(data.npcQuests) == "table" and data.npcQuests[def.legacyKey]
	local migration = State.root(data).migration
	local unclear = migration and migration.review and migration.review[questId] ~= nil
	local paid = entry ~= nil and not unclear and type(old) == "table" and old.state == "done"
	return {
		cash = if paid then 0 else def.reward.cash, playerXp = if paid then 0 else def.reward.playerXp,
		capsule = if gifted(data, def) then nil else def.reward.capsule,
	}
end
function Rewards.blocked(data: any, questId: string): string?
	local def = Registry.byId[questId]
	if Stock.count(data, "Capsule", def.reward.capsule) >= Stock.maxStack then return "CapsuleStackFull" end
	return nil
end

function Rewards.claim(deps: any, player: any, questId: unknown): any
	local def = if type(questId) == "string" then Registry.byId[questId] else nil
	if not def then return { ok = false, code = "UnknownQuest" } end
	local id = questId :: string
	if not deps.isReady(player) then return { ok = false, code = "ProfileNotReady" } end
	if deps.inBattle(player) then return { ok = false, code = "InBattle" } end
	if not deps.nearNpc(player, id) then return { ok = false, code = "TooFar" } end
	if deps.isBusy(player) then return { ok = false, code = "Busy" } end
	local data = deps.get(player)
	local entry = State.entry(data, id)
	if entry and entry.state == "Claimed" then return { ok = false, code = "AlreadyClaimed" } end
	if not entry or entry.state ~= "ObjectiveCompleted" then return { ok = false, code = "NotCompleted" } end
	local gift = data[def.giftKey]
	local due = Rewards.due(data, id)
	local alreadyGifted = due.capsule == nil
	if not alreadyGifted then
		local block = Rewards.blocked(data, id)
		if block then return { ok = false, code = block } end -- stays completed, nothing is lost
	end

	local root = State.root(data)
	local cash, xp, access = data.cash, data.playerTotalXp, root.interiors[def.interior]
	local undoCapsule: (() -> ())? = nil
	local credited = due.cash -- what arrived, with the player's Cash boosts
	local ok, problem = pcall(function()
		entry.state, entry.claimedAt = "Claimed", deps.now()
		root.interiors[def.interior] = true
		if not alreadyGifted then
			undoCapsule = Stock.add(data, "Capsule", def.reward.capsule)
			-- Also closes the legacy story-gift path while both scripts coexist.
			if type(data[def.giftKey]) ~= "table" then data[def.giftKey] = {} end
			data[def.giftKey][def.giftField] = true
		end
		if due.cash > 0 then credited = (deps.earnCash or deps.addCash)(player, due.cash) or due.cash end
		assert(data.cash == cash + credited, "cash not credited")
		if due.playerXp > 0 then assert(deps.commitXp(player, due.playerXp), "xp not granted") else deps.save(player) end
	end)
	if not ok then
		entry.state, entry.claimedAt = "ObjectiveCompleted", nil
		root.interiors[def.interior] = access
		if undoCapsule then undoCapsule() data[def.giftKey] = gift end
		if type(gift) == "table" and not alreadyGifted then gift[def.giftField] = nil end
		if data.cash ~= cash then deps.addCash(player, cash - data.cash) end
		data.playerTotalXp = xp
		return { ok = false, code = "Failed", problem = tostring(problem) }
	end
	return {
		ok = true, code = "Claimed", questId = id, cash = credited,
		playerXp = (data.playerTotalXp or 0) - (xp or 0), -- what arrived: nothing at the top level
		capsule = due.capsule, interior = def.interior,
	}
end

-- Old quest claimed, but its story (which gave the capsule) never heard: the quest stays Claimed and the
-- capsule is handed over once, at the end of the story, as the old scripts did.
function Rewards.collectOwed(deps: any, player: any, questId: string): string
	if not deps.isReady(player) then return "ProfileNotReady" end
	local data, def = deps.get(player), Registry.byId[questId]
	local entry = State.entry(data, questId)
	if not entry or entry.state ~= "Claimed" or entry.owedCapsule ~= true then return "Nothing" end
	if gifted(data, def) then
		entry.owedCapsule = nil
		return "Nothing"
	end
	if deps.isBusy(player) then return "Busy" end
	local block = Rewards.blocked(data, questId)
	if block then return block end
	Stock.add(data, "Capsule", def.reward.capsule)
	if type(data[def.giftKey]) ~= "table" then data[def.giftKey] = {} end
	data[def.giftKey][def.giftField], entry.owedCapsule = true, nil
	pcall(deps.save, player)
	return "Granted"
end

return table.freeze(Rewards)
