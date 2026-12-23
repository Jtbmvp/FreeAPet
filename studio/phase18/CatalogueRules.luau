--!strict
-- The owner's mandatory catalogue rules, checked at start-up. Values stay in MerchantCatalogues.
local Merchants = require(script.Parent.MerchantRegistry)
local Rules = {}
Rules.MATCHING = table.freeze({ Forest = "Forest", Desert = "Desert", Ice = "FrozenTundra", Kingdom = "Royal" })
Rules.RESERVED = table.freeze({ CelestialKingdom = true, Underworld = true }) -- future biomes
Rules.RARE = 0.15 -- "Rare": a matching Biome Capsule may not be more common than this
Rules.MAX_STOCK = 99 -- guaranteed never means unlimited (draft ceiling)

function Rules.check(config: any): { string }
	local out = {}
	local function bad(text: string) table.insert(out, text) end
	local biomeCapsule = {}
	for _, id in Rules.MATCHING do biomeCapsule[id] = true end
	for _, merchantId in Merchants.order do
		local m = Merchants.byId[merchantId]
		local own = Rules.MATCHING[m.biome]
		local list = config.catalogues[m.catalogueId]
		if not list then bad(merchantId .. ": no catalogue") continue end
		local guaranteed, match = false, nil
		for _, p in list do
			guaranteed = guaranteed or p.guaranteed
			if p.maximum > Rules.MAX_STOCK then bad(`{merchantId}: {p.productId} stock is not limited`) end
			if p.currency ~= "Cash" then bad(`{merchantId}: {p.productId} must cost Cash`) end
			if p.kind ~= "Capsule" then continue end
			if p.registryId == own then match = p end
			if Rules.RESERVED[p.registryId] then bad(`{merchantId}: {p.registryId} is reserved for a future biome`) end
			if biomeCapsule[p.registryId] and p.registryId ~= own then bad(`{merchantId}: {p.registryId} belongs to another biome`) end
		end
		if not guaranteed then bad(merchantId .. ": nothing is guaranteed") end
		if not match then bad(`{merchantId}: missing {own}`) continue end
		if match.guaranteed or match.probability > Rules.RARE then bad(`{merchantId}: {own} must be rare`) end
		for _, p in list do
			if p ~= match and p.price >= match.price then bad(`{merchantId}: {p.productId} costs as much as {own}`) end
		end
	end
	return out
end

return table.freeze(Rules)
