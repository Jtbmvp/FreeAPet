--!strict
-- One place that knows where a product lives in the profile. Uses the Phase 03/04
-- registries, so ids and names are never duplicated.
local Shared = game:GetService("ReplicatedStorage").Shared
local Capsules = require(Shared.Combat.Capsules)
local Items = require(Shared.Combat.BattleItems)
local Stock = { maxStack = 9999 } -- same ceiling as the live TravelerShop

function Stock.definition(kind: string, id: string): any
	if kind == "Capsule" then return Capsules.byId[id] end
	if kind == "BattleItem" then return Items.byId[id] end
	return nil
end

function Stock.count(data: any, kind: string, id: string): number
	return if kind == "Capsule" then Capsules.count(data, id) else Items.count(data, id)
end

-- Caller has validated; only the exact stack changes. Returns an exact undo.
function Stock.add(data: any, kind: string, id: string): () -> ()
	assert(Stock.definition(kind, id), "unknown product")
	local holder, key
	if kind == "BattleItem" then
		holder, key = data.inventory.items, id
	elseif id == "Basic" then
		holder, key = data, "capsules"
	else
		if data.capsuleStock == nil then data.capsuleStock = {} end
		holder, key = data.capsuleStock, Capsules.byId[id].storage
	end
	local before = holder[key]
	local count = Stock.count(data, kind, id)
	assert(count < Stock.maxStack, "stack full")
	holder[key] = count + 1
	return function() holder[key] = before end
end

return table.freeze(Stock)
