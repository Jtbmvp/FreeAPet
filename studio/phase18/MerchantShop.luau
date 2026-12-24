--!strict
-- Authoritative shop: view, inspect, buy. No cameras, no asset transforms, no yields.
-- deps: now() (server Unix time), clock() (monotonic), newId(), isReady, isBusy, get,
--       trySpend, refund, freeSlots(player), save(player, requestId), accepted(player, result)
local Merchants = require(script.Parent.MerchantRegistry)
local Rotation = require(script.Parent.StockRotation)
local Ledger = require(script.Parent.StockLedger)
local Stock = require(script.Parent.Stock)
local Facts = require(script.Parent.ProductFacts)

local Shop = {}
Shop.__index = Shop
Shop.CONTRACT = 1
Shop.CONFIRM_SECONDS = 20

function Shop.new(deps: any, sessions: any, compiled: any): any
	for _, id in Merchants.order do
		assert(compiled.byCatalogue[Merchants.byId[id].catalogueId], "missing catalogue " .. id)
	end
	return setmetatable({ deps = deps, sessions = sessions, compiled = compiled, buckets = {}, confirmations = {} }, Shop) :: any
end

function Shop.forget(self: any, player: any)
	self.buckets[player], self.confirmations[player] = nil, nil
end

local function allowed(self: any, player: any): boolean
	local now = self.deps.clock()
	local b = self.buckets[player] or { tokens = 4, at = now }
	b.tokens = math.min(4, b.tokens + (now - b.at) * 3)
	b.at = now
	self.buckets[player] = b
	if b.tokens < 1 then return false end
	b.tokens -= 1
	return true
end

function Shop.open(self: any, player: any, merchantId: unknown): any
	local merchant = if type(merchantId) == "string" then Merchants.byId[merchantId] else nil
	if not merchant or not self.deps.isReady(player) then return nil end
	return self.sessions:open(player, "Shop", merchant.id, merchant.interactionDistance)
end

local function productView(self: any, data: any, merchant: any, product: any, rotation: number): any
	local def = Stock.definition(product.kind, product.registryId)
	local facts = Facts.of(product.kind, product.registryId)
	local initial = Rotation.initial(self.compiled, merchant.id, product, rotation)
	local remaining = math.max(0, initial - Ledger.bought(data, rotation, merchant.id, product.productId))
	return {
		productId = product.productId, kind = product.kind, registryId = product.registryId,
		name = def.name, description = def.description, icon = def.icon,
		effects = facts.effects, restrictions = facts.restrictions, note = facts.note,
		price = product.price, currency = product.currency, displayOrder = product.displayOrder,
		assetReference = product.assetReference, requiresConfirmation = product.requiresConfirmation,
		stock = remaining, owned = Stock.count(data, product.kind, product.registryId),
		status = if initial == 0 then "UNAVAILABLE" elseif remaining == 0 then "SOLD_OUT" else "AVAILABLE",
	}
end

function Shop.restock(self: any): any
	local id = Rotation.idAt(self.deps.now())
	return { rotationKey = Rotation.key(self.compiled, id), nextRestockAt = Rotation.nextRestock(id) }
end

-- Whole catalogue including UNAVAILABLE and SOLD_OUT rows (they stay on the shelf).
function Shop.view(self: any, player: any, sessionId: unknown): any
	local s = self.sessions:check(player, sessionId, "Shop")
	local data = s and self.deps.isReady(player) and self.deps.get(player)
	if not data then return nil end
	local merchant = Merchants.byId[s.npcId]
	local rotation = Rotation.idAt(self.deps.now())
	local products = {}
	for _, product in self.compiled.byCatalogue[merchant.catalogueId].list do
		table.insert(products, productView(self, data, merchant, product, rotation))
	end
	return {
		contract = Shop.CONTRACT, sessionId = s.id, merchantId = merchant.id, biome = merchant.biome, shopName = merchant.shopName,
		rotationKey = Rotation.key(self.compiled, rotation), nextRestockAt = Rotation.nextRestock(rotation),
		cash = data.cash, products = products,
	}
end

local FIELDS = { sessionId = true, productId = true, rotationKey = true, requestId = true, confirmation = true }

local function refuse(code: string, extra: any?): any
	local out = extra or {}
	out.ok, out.code, out.message = false, code, Merchants.messages[code]
	return out
end

-- request = { sessionId, productId, rotationKey, requestId, confirmation? }. One unit, always.
-- The client never sends a price, quantity, merchant or time.
function Shop.buy(self: any, player: any, request: unknown): any
	if type(request) ~= "table" then return refuse("InvalidRequest") end
	local r = request :: any
	for key, value in r do
		if not FIELDS[key] or type(value) ~= "string" or #value == 0 or #value > 64 then return refuse("InvalidRequest") end
	end
	if not (r.sessionId and r.productId and r.rotationKey and r.requestId) then return refuse("InvalidRequest") end
	if not allowed(self, player) then return refuse("RateLimited") end
	local deps = self.deps
	if not deps.isReady(player) then return refuse("ProfileNotReady") end
	local data = deps.get(player)

	-- A retry of a request that already succeeded reports that success, whatever changed since.
	local old = Ledger.receipt(data, r.requestId)
	if old then
		if old.product ~= r.productId then return refuse("InvalidRequest") end
		return { ok = true, code = "Purchased", duplicate = true, requestId = old.id, productId = old.product, price = old.price }
	end

	local session, problem = self.sessions:check(player, r.sessionId, "Shop")
	if not session then return refuse(problem) end
	local merchant = Merchants.byId[session.npcId]
	local product = self.compiled.byCatalogue[merchant.catalogueId].byId[r.productId]
	if not product then return refuse("InvalidProduct") end -- includes another biome's products
	local rotation = Rotation.idAt(deps.now()) -- read once: the whole purchase uses this rotation
	local key = Rotation.key(self.compiled, rotation)
	if r.rotationKey ~= key then return refuse("RotationChanged") end
	local conflict = Ledger.conflict(data, rotation, self.compiled.version)
	if conflict then return refuse(conflict) end
	local current = productView(self, data, merchant, product, rotation)
	if current.status ~= "AVAILABLE" then return refuse(current.status) end
	if current.owned >= Stock.maxStack then return refuse("StackFull") end
	if current.owned == 0 and deps.freeSlots(player) < 1 then return refuse("InventoryFull") end
	if deps.isBusy(player) then return refuse("Busy") end
	if not (data.cash >= product.price) then return refuse("InsufficientCash") end

	if product.requiresConfirmation then
		local c = self.confirmations[player]
		self.confirmations[player] = nil -- single use, right or wrong
		local valid = c and r.confirmation == c.token and c.session == session.id
			and c.product == product.productId and c.key == key and deps.clock() <= c.expires
		if not valid then
			if r.confirmation ~= nil then return refuse("StaleConfirmation") end
			local token = deps.newId()
			self.confirmations[player] = {
				token = token, session = session.id, product = product.productId, key = key,
				expires = deps.clock() + Shop.CONFIRM_SECONDS,
			}
			return refuse("ConfirmationRequired", { confirmation = token, productId = product.productId,
				name = current.name, price = product.price, expiresIn = Shop.CONFIRM_SECONDS })
		end
	end

	-- No yields from here to the save request: Cash, item, count and receipt share a snapshot.
	local undoItem: (() -> ())?, undoLedger: (() -> ())? = nil, nil
	local spent = false
	local ok, failure = pcall(function()
		spent = deps.trySpend(player, product.price)
		assert(spent, "cash changed")
		undoItem = Stock.add(data, product.kind, product.registryId)
		undoLedger = Ledger.record(data, rotation, self.compiled.version, merchant.id, product.productId,
			{ id = r.requestId, product = product.productId, price = product.price, at = deps.now() })
	end)
	if not ok then
		if undoLedger then undoLedger() end
		if undoItem then undoItem() end
		if spent then deps.refund(player, product.price) end
		return refuse("Failed", { problem = tostring(failure) })
	end
	local result = {
		ok = true, code = "Purchased", duplicate = false, requestId = r.requestId, merchantId = merchant.id,
		productId = product.productId, name = current.name, price = product.price,
		stock = current.stock - 1, thanks = merchant.thanks, mood = merchant.mood,
	}
	-- The purchase already stands. A failed save request or animation cannot undo or repeat it.
	pcall(deps.save, player, r.requestId)
	pcall(deps.accepted, player, result)
	return result
end

return Shop
