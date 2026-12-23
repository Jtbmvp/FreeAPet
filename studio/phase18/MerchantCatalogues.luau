--!strict
-- The four OFFICIAL catalogues (owner, 2026-12-22; docs/npc/MERCHANT_CATALOGUES.md). Products, order, availability
-- words, chances and quantities are approved. The PRICES are version 4, accepted on 2026-12-22 together with the
-- new income (docs/phase18/ECONOMY_BALANCE.md). Version 3 prices: EconomyProposal.
-- Change them here only, and raise `version` with every change.
-- Server only: chances are not for clients.
local CONFIRM_FROM = 2000 -- anything this dear asks first
local CONFIRM = { Forest = true, Desert = true, FrozenTundra = true, Royal = true, Master = true } -- these always ask, whatever they cost
local AVAILABILITY = table.freeze({ -- chance to appear in one two-hour rotation
	Guaranteed = 1, Frequent = 0.75, Occasional = 0.40, Rare = 0.15, VeryRare = 0.05, ExtremelyRare = 0.01,
})
local C, I = "Capsule", "BattleItem"
-- One price per product, the same in every shop. A biome capsule is the dearest product of its shop.
local PRICES: { [string]: number } = {
	SmallPotion = 40, Antidote = 50, Basic = 50, EnergyPotion = 80, Potion = 90, -- a new player's shelf: seconds of play
	Quick = 750, AttackBoost = 800, DefenseBoost = 800, Purify = 1000, MegaPotion = 1500, MegaEnergyPotion = 1500,
	Time = 2500, Energy = 4000, Revive = 5000, Ultra = 6000, LastChance = 8000, Combo = 12000, Critical = 15000,
	Forest = 15000, Desert = 35000, FrozenTundra = 75000, Master = 120000, Royal = 150000, -- 10 to 20 minutes of settled play
}

-- Row: kind, registry id, availability, min stock, max stock. Row order = shelf and camera order.
local rows: any = {
	Woodland = {
		{ I, "SmallPotion", "Guaranteed", 3, 5 }, { C, "Basic", "Guaranteed", 5, 10 },
		{ I, "Potion", "Frequent", 1, 2 }, { I, "Antidote", "Frequent", 2, 4 },
		{ C, "Quick", "Occasional", 1, 3 }, { C, "Forest", "VeryRare", 1, 1 },
	},
	Oasis = {
		{ I, "Potion", "Guaranteed", 2, 4 }, { I, "EnergyPotion", "Guaranteed", 2, 4 },
		{ I, "AttackBoost", "Frequent", 1, 2 }, { I, "Antidote", "Frequent", 2, 4 },
		{ C, "Time", "Occasional", 1, 3 }, { C, "Energy", "Rare", 1, 2 }, { C, "Desert", "VeryRare", 1, 1 },
	},
	Frostbound = {
		{ I, "Potion", "Guaranteed", 3, 5 }, { I, "EnergyPotion", "Guaranteed", 3, 5 },
		{ I, "MegaPotion", "Occasional", 1, 2 }, { I, "DefenseBoost", "Frequent", 1, 2 },
		{ I, "Purify", "Occasional", 1, 2 }, { C, "Ultra", "Occasional", 1, 4 },
		{ C, "LastChance", "Rare", 1, 3 }, { C, "FrozenTundra", "VeryRare", 1, 1 },
	},
	Royal = {
		{ I, "Potion", "Guaranteed", 3, 5 }, { I, "MegaPotion", "Frequent", 1, 2 },
		{ I, "MegaEnergyPotion", "Frequent", 1, 2 }, { I, "AttackBoost", "Occasional", 1, 2 },
		{ I, "DefenseBoost", "Occasional", 1, 2 }, { I, "Purify", "Occasional", 1, 2 },
		{ I, "Revive", "Rare", 1, 1 }, { C, "Critical", "Rare", 1, 2 }, { C, "Combo", "Rare", 1, 3 },
		{ C, "Master", "ExtremelyRare", 1, 1 }, { C, "Royal", "VeryRare", 1, 1 },
	},
}

local catalogues: any = {}
for id, list in rows do
	local out = {}
	for order, r in list do
		local chance = assert(AVAILABILITY[r[3]], "unknown availability " .. r[3])
		local price = assert(PRICES[r[2]], "no price for " .. r[2])
		out[order] = {
			productId = `{r[1]}.{r[2]}`, kind = r[1], registryId = r[2], availability = r[3], price = price, currency = "Cash",
			probability = chance, minimum = r[4], maximum = r[5], guaranteed = chance >= 1,
			requiresConfirmation = price >= CONFIRM_FROM or (r[1] == C and CONFIRM[r[2]] == true), displayOrder = order, assetReference = r[2],
		}
	end
	catalogues[id] = out
end
return {
	version = 4, confirmFrom = CONFIRM_FROM, availability = AVAILABILITY, catalogues = catalogues,
	productsApproved = true,
	approved = true, -- version 4 prices accepted 2026-12-22. Set to false with any new value: LiveAdapter then refuses to start outside Studio
}
