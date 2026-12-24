--!strict
-- The four merchants. Client-safe: no probabilities here (see MerchantCatalogues, server only).
-- Current map positions are the official shop locations. Three of the four models are all named "123o". Runtime uses a MerchantId attribute when a model
-- has one, else the unnamed model standing at `near` (positions read on 2026-12-22).
local M: any = { version = 1, order = {}, byId = {} }

local function add(def: any)
	def.interactionDistance = 14
	def.dialogueApproved = true -- owner, 2026-12-22
	M.byId[def.id] = table.freeze(def)
	table.insert(M.order, def.id)
end

add({ id = "GnomBert", near = Vector3.new(1434, 24, 3543), displayName = "GnomBert", biome = "Forest", shopName = "Woodland Supplies", catalogueId = "Woodland",
	intro = "Well, well! Another adventurer! Come take a look at GnomBert's finest supplies.",
	thanks = "Hehehe! A fine choice indeed!", mood = "Cheerful" })
add({ id = "Zahir", near = Vector3.new(1351, -11, 4571), displayName = "Zahir", biome = "Desert", shopName = "Oasis Bazaar", catalogueId = "Oasis",
	intro = "Every traveler needs supplies. Every treasure has its price.",
	thanks = "A wise investment, traveler.", mood = "Confident" })
add({ id = "Mori", near = Vector3.new(568, 48, 4390), displayName = "Mori", biome = "Ice", shopName = "Frostbound Trading", catalogueId = "Frostbound",
	intro = "The cold doesn't forgive mistakes. Make sure you're prepared.",
	thanks = "Good choice. Stay safe out there.", mood = "Practical" })
add({ id = "Sebastian", near = Vector3.new(-233, 74, 3503), displayName = "Sebastian", biome = "Kingdom", shopName = "Royal Treasury", catalogueId = "Royal",
	intro = "Welcome to the Royal Treasury. I trust you have an appreciation for quality.",
	thanks = "An impeccable selection, naturally.", mood = "Formal" })

-- Shared fallback messages, by refusal code of MerchantShop.
M.messages = table.freeze({
	InsufficientCash = "You don't have enough Cash.",
	SOLD_OUT = "This item is sold out.",
	UNAVAILABLE = "This item is unavailable until a future restock.",
	InventoryFull = "Your inventory is full.",
	StackFull = "Your inventory is full.",
})

table.freeze(M.order) table.freeze(M.byId)
return table.freeze(M)
