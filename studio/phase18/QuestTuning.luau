--!strict
-- Every quest value, in one place. Official initial configuration from the owner, 2026-12-22 (docs/phase18/APPROVALS.md).
-- Species are final. Levels, Cash and XP stay adjustable for Phase 20. A level above the game's pet maximum
-- stops Phase 18 from loading (QuestEncounters): it is never quietly lowered.
-- A new, unapproved value gets approved = false: outside Studio, LiveAdapter refuses to start while any is false.
-- (Shop prices, odds, quantities and the confirmation threshold: MerchantCatalogues.)
local function freeze(t: any): any
	for _, v in t do if type(v) == "table" then freeze(v) end end
	return table.freeze(t)
end

return freeze({
	encounters = {
		SpiritWolfThief = { speciesId = "SpiritWolf", level = 10, speciesApproved = true, levelApproved = true },
		CanteenThief = { speciesId = "SandWyrm", level = 20, speciesApproved = true, levelApproved = true },
		FrozenTrial = { speciesId = "Valkyra", level = 25, speciesApproved = true, levelApproved = true,
			startingStatuses = { { target = "playerActive", status = "Freeze", turns = 1, approved = true } } },
		RelicGuardian = { speciesId = "PhantomSteed", level = 30, speciesApproved = true, levelApproved = true },
	},
	rewards = { -- capsule = Phase 04 registry id
		MissingCatch = { cash = 2500, playerXp = 250, capsule = "Forest", approved = true },
		LastDrop = { cash = 10000, playerXp = 500, capsule = "Desert", approved = true },
		FrozenTrial = { cash = 25000, playerXp = 1000, capsule = "FrozenTundra", approved = true },
		RoyalRelic = { cash = 75000, playerXp = 2000, capsule = "Royal", approved = true },
	},
})
