--!strict
-- Global two-hour rotation. Pure and deterministic: every server derives the same stock
-- from (rotation, catalogue version + content fingerprint, merchant, product). Own integer
-- hash instead of Random, so an engine change can never make servers disagree.
local Stock = require(script.Parent.Stock)
local Rotation = { SECONDS = 7200 }

local function mul32(a: number, b: number): number
	local lo = bit32.band(a, 0xFFFF) * b
	local hi = bit32.band(bit32.rshift(a, 16) * bit32.band(b, 0xFFFF), 0xFFFF) * 65536
	return (lo + hi) % 4294967296
end

function Rotation.hash(text: string): number
	local h = 2166136261
	for i = 1, #text do
		h = mul32(bit32.bxor(h, string.byte(text, i)), 16777619)
	end
	h = mul32(bit32.bxor(h, bit32.rshift(h, 16)), 2246822507)
	h = mul32(bit32.bxor(h, bit32.rshift(h, 13)), 3266489909)
	return bit32.bxor(h, bit32.rshift(h, 16))
end

local function unit(...: any): number
	return Rotation.hash(table.concat({ ... }, "|")) / 4294967296
end

function Rotation.idAt(now: number): number
	assert(type(now) == "number" and now == now and now >= 0 and now < 2 ^ 53, "invalid time")
	return now // Rotation.SECONDS
end

function Rotation.nextRestock(id: number): number
	return (id + 1) * Rotation.SECONDS
end

-- Validates once at start-up; a broken catalogue stops the shop, not a purchase.
function Rotation.compile(config: any): any
	assert(type(config.version) == "number" and config.version >= 1 and config.version % 1 == 0, "catalogue version")
	local names = {}
	for name in config.catalogues do table.insert(names, name) end
	table.sort(names)
	local parts, byCatalogue = {}, {}
	for _, name in names do
		local list, byId = {}, {}
		for _, p in config.catalogues[name] do
			assert(not byId[p.productId], "duplicate product " .. p.productId)
			assert(Stock.definition(p.kind, p.registryId), "unknown product " .. p.productId)
			assert(p.currency == "Cash", "Cash only")
			assert(p.price > 0 and p.price < 2 ^ 31 and p.price % 1 == 0, "price " .. p.productId)
			assert(p.probability >= 0 and p.probability <= 1, "probability " .. p.productId)
			assert(p.minimum >= 1 and p.maximum >= p.minimum and p.minimum % 1 == 0 and p.maximum % 1 == 0, "stock " .. p.productId)
			local product = table.freeze(table.clone(p))
			byId[p.productId] = product
			table.insert(list, product)
			table.insert(parts, table.concat({ name, p.productId, p.price, string.format("%.6f", p.probability),
				p.minimum, p.maximum, tostring(p.guaranteed), tostring(p.requiresConfirmation) }, ":"))
		end
		table.sort(list, function(a, b) return a.displayOrder < b.displayOrder end)
		byCatalogue[name] = table.freeze({ list = table.freeze(list), byId = table.freeze(byId) })
	end
	return table.freeze({
		version = config.version, approved = config.approved == true, byCatalogue = table.freeze(byCatalogue),
		fingerprint = string.format("%08x", Rotation.hash(table.concat(parts, "\n"))),
	})
end

-- Opaque token: same rotation AND same catalogue content.
function Rotation.key(compiled: any, id: number): string
	return `{id}.{compiled.version}.{compiled.fingerprint}`
end

-- Initial quantity for this rotation; 0 = did not appear.
function Rotation.initial(compiled: any, merchantId: string, product: any, id: number): number
	local v = compiled.version
	if not product.guaranteed and unit("appear", v, merchantId, product.productId, id) >= product.probability then
		return 0
	end
	local span = product.maximum - product.minimum + 1
	return product.minimum + math.floor(unit("amount", v, merchantId, product.productId, id) * span)
end

return table.freeze(Rotation)
