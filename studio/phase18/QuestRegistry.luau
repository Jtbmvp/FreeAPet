--!strict
-- Phase 18 quest definitions. Data only: adding a biome adds a row, never a service.
-- approved=false marks values the project owner has not signed off; QuestRegistry.pending()
-- lists them and LiveAdapter refuses to start outside Studio while any remain.
local Tuning = require(script.Parent.QuestTuning)

export type Stage = {
	id: string, kind: "trail" | "encounter" | "recover",
	objective: string, hint: string?, points: { string }?, encounter: string?, clues: { [string]: string }?,
}

local R: any = {
	version = 1,
	saveKey = "npcQuestsV2", -- additive profile key; legacy data.npcQuests is never written
	order = {}, byId = {}, byLegacy = {}, byInterior = {}, encounters = {},
}

local function encounter(def: any)
	assert(not R.encounters[def.id], "duplicate encounter")
	for key, value in Tuning.encounters[def.id] do def[key] = value end
	def.allowCapture = def.allowCapture == true
	def.allowBag = def.allowBag ~= false
	def.allowRetry = def.allowRetry ~= false
	def.startingStatuses = def.startingStatuses or table.freeze({})
	R.encounters[def.id] = table.freeze(def)
end

local function quest(def: any)
	assert(not R.byId[def.id] and #def.stages > 0, "invalid quest")
	def.reward = Tuning.rewards[def.id]
	for _, stage in def.stages do
		if stage.points then table.freeze(stage.points) end
		if stage.clues then table.freeze(stage.clues) end
		assert(stage.kind ~= "encounter" or R.encounters[stage.encounter], "unknown encounter")
		assert(stage.kind == "encounter" or (stage.points and #stage.points > 0), "stage needs points")
		table.freeze(stage)
	end
	table.freeze(def.stages)
	R.byId[def.id] = table.freeze(def)
	R.byLegacy[def.legacyKey] = def
	R.byInterior[def.interior] = def
	table.insert(R.order, def.id)
end

-- Species, levels, starting statuses and rewards: QuestTuning.
encounter({ id = "SpiritWolfThief" })
encounter({ id = "CanteenThief" })
encounter({
	id = "FrozenTrial",
	allowBag = false, bagLockedText = "Items are not allowed during the Frozen Trial.",
	stationary = true, label = "FROZEN TRIAL", promptText = "BEGIN",
})
encounter({ id = "RelicGuardian" })

-- giftKey/giftField = the old story-gift flag for the same capsule.
-- The same object can be a clue first and be picked up later (Canteen, Relic).
-- clues[pointId] = what the player reads when they find it.
quest({
	id = "MissingCatch", name = "The Missing Catch", legacyKey = "Fisher", npc = "Fisherman",
	biome = "Forest", interior = "Cabin", giftKey = "fisherman", giftField = "natureTold",
	stages = {
		{ id = "Defeat", kind = "encounter", encounter = "SpiritWolfThief",
			objective = "Defeat the Spirit Wolf stealing the catch.", hint = "Search near the lake." },
	},
})
quest({
	id = "LastDrop", name = "The Last Drop", legacyKey = "Thirsty", npc = "Thirsty Man",
	biome = "Desert", interior = "Pyramid", giftKey = "thirstyMan", giftField = "desertTold",
	stages = {
		{ id = "Trail", kind = "trail", points = { "AbandonedCloth", "Footprints", "Canteen" },
			objective = "Find the missing canteen.", hint = "Follow the trail he left in the sand.",
			clues = {
				AbandonedCloth = "A torn piece of cloth. The wind hasn't buried it yet.",
				Footprints = "Footprints in the sand. Someone was running.",
				Canteen = "The missing canteen! But something is moving under the sand...",
			} },
		{ id = "Defeat", kind = "encounter", encounter = "CanteenThief",
			objective = "Defeat the creature guarding the canteen.", hint = "The trail ends here." },
		{ id = "Recover", kind = "recover", points = { "Canteen" }, objective = "Pick up the canteen." },
	},
})
quest({
	id = "FrozenTrial", name = "The Frozen Trial", legacyKey = "IceFisher", npc = "Ice Fisherman",
	biome = "Ice", interior = "Igloo", giftKey = "iceFisherman", giftField = "frostTold",
	stages = {
		{ id = "Trial", kind = "encounter", encounter = "FrozenTrial",
			objective = "Overcome the Frozen Trial.", hint = "Valkyra waits near the frozen lake." },
	},
})
quest({
	id = "RoyalRelic", name = "The Royal Relic", legacyKey = "OldMan", npc = "Old Man",
	biome = "Kingdom", interior = "Castle", giftKey = "oldMan", giftField = "royalTold",
	stages = {
		{ id = "Locate", kind = "trail", points = { "Relic" },
			objective = "Find where the royal relic was lost.", hint = "Look in the old chapel, where the great bell fell.",
			clues = { Relic = "The royal relic! But its guardian is still watching..." } },
		{ id = "Defeat", kind = "encounter", encounter = "RelicGuardian", objective = "Defeat the relic's guardian." },
		{ id = "Recover", kind = "recover", points = { "Relic" }, objective = "Recover the royal relic." },
	},
})

function R.pending(): { string }
	local out = {}
	for _, id in R.order do
		if not R.byId[id].reward.approved then table.insert(out, id .. ".reward") end
	end
	for id, e in R.encounters do
		if not e.speciesApproved then table.insert(out, id .. ".species") end
		if not e.levelApproved then table.insert(out, id .. ".level") end
		for _, s in e.startingStatuses do
			if not s.approved then table.insert(out, id .. "." .. s.status) end
		end
	end
	table.sort(out)
	return out
end

table.freeze(R.order) table.freeze(R.byId) table.freeze(R.byLegacy)
table.freeze(R.byInterior) table.freeze(R.encounters)
return table.freeze(R)
