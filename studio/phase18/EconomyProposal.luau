--!strict
-- The version 3 prices (approved by the owner on 2026-12-22, replaced the same day by the Phase 20 assignment).
-- NOT USED BY THE GAME: EconomyTests compares them with the current catalogue. To go back: copy these numbers into
-- MerchantCatalogues.PRICES, set CONFIRM_FROM to confirmFrom and raise the version.
local Before = {
	confirmFrom = 300,
	prices = {
		SmallPotion = 40, Potion = 90, Antidote = 50, EnergyPotion = 80, Basic = 50,
		AttackBoost = 180, DefenseBoost = 180, Purify = 160, MegaPotion = 220, MegaEnergyPotion = 220, Revive = 380,
		Quick = 150, Time = 250, Energy = 280, LastChance = 250, Ultra = 300, Combo = 275, Critical = 330,
		Forest = 400, Desert = 400, FrozenTundra = 400, Master = 390, Royal = 400,
	} :: { [string]: number },
}
-- A copy of the catalogue with the old prices; chances and stock are the same.
function Before.apply(catalogue: any): any
	local out = table.clone(catalogue)
	out.version, out.approved, out.confirmFrom, out.catalogues = catalogue.version + 1, false, Before.confirmFrom, {}
	for name, list in catalogue.catalogues do
		local rows = {}
		for i, p in list do
			local row = table.clone(p)
			row.price = assert(Before.prices[p.registryId], "no price for " .. p.registryId)
			row.requiresConfirmation = row.price >= Before.confirmFrom or p.probability <= 0.05
			rows[i] = row
		end
		out.catalogues[name] = rows
	end
	return out
end
return Before
