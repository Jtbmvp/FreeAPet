--!strict
-- What THIS player bought in the current rotation, inside the normal profile. Only one
-- rotation is ever kept, so it cannot grow. Never stored in commerce.receipts:
-- ProfileMigration rejects unknown receipt kinds and the player could not load.
local Ledger = { KEY = "npcShop", MAX_RECEIPTS = 24 }

local function fresh(rotation: number, version: number): any
	return { version = 1, rotation = rotation, catalogueVersion = version, bought = {}, receipts = {} }
end

-- A damaged ledger is never guessed at: the shop refuses to sell and the save is left as it is.
local function sound(l: any): boolean
	if type(l) ~= "table" or l.version ~= 1 or type(l.bought) ~= "table" or type(l.receipts) ~= "table" then return false end
	if type(l.rotation) ~= "number" or l.rotation % 1 ~= 0 or type(l.catalogueVersion) ~= "number" then return false end
	for _, products in l.bought do
		if type(products) ~= "table" then return false end
		for _, n in products do
			if type(n) ~= "number" or n < 0 or n % 1 ~= 0 then return false end
		end
	end
	for _, r in l.receipts do
		if type(r) ~= "table" or type(r.id) ~= "string" then return false end
	end
	return true
end

-- Read only view of the purchases that count for `rotation`.
function Ledger.bought(data: any, rotation: number, merchantId: string, productId: string): number
	local l = data[Ledger.KEY]
	if not sound(l) or l.rotation ~= rotation then return 0 end
	local m = l.bought[merchantId]
	return if m then m[productId] or 0 else 0
end

-- nil when this server may sell; otherwise why not. A profile written by a newer server
-- (later rotation or catalogue) must not be sold older stock here.
function Ledger.conflict(data: any, rotation: number, version: number): string?
	local l = data[Ledger.KEY]
	if l == nil then return nil end
	if not sound(l) then return "UnsupportedSave" end
	if l.rotation > rotation then return "ServerBehind" end
	if l.rotation == rotation and l.catalogueVersion > version then return "ServerOutdated" end
	return nil
end

function Ledger.receipt(data: any, requestId: string): any
	local l = data[Ledger.KEY]
	if not sound(l) then return nil end
	for _, r in l.receipts do
		if r.id == requestId then return r end
	end
	return nil
end

-- Synchronous. Purchases survive a catalogue update inside the same rotation;
-- receipts survive the rotation change so a late duplicate is still recognised.
function Ledger.record(data: any, rotation: number, version: number, merchantId: string, productId: string, receipt: any): () -> ()
	local before = data[Ledger.KEY]
	local l = fresh(rotation, version)
	if before then
		for _, r in before.receipts do table.insert(l.receipts, r) end
		if before.rotation == rotation then
			for m, products in before.bought do l.bought[m] = table.clone(products) end
		end
	end
	local m = l.bought[merchantId] or {}
	m[productId] = (m[productId] or 0) + 1
	l.bought[merchantId] = m
	table.insert(l.receipts, receipt)
	while #l.receipts > Ledger.MAX_RECEIPTS do table.remove(l.receipts, 1) end
	data[Ledger.KEY] = l
	return function() data[Ledger.KEY] = before end
end

return table.freeze(Ledger)
