--!strict
-- The only entry point for client requests (one RemoteFunction). Clients send intent: an action name
-- plus ids. Anything unexpected is refused before a module sees it. Opening an NPC and finding a
-- quest object are NOT here: the server starts those from its own prompts (Talk.open, Shop.open, found).
-- deps: clock(), isReady, inBattle, get, now, nearPoint(player, questId, pointId) -> boolean, changed(player, questId, code, pointId?)
local State = require(script.Parent.QuestState)
local Gateway = {}
Gateway.__index = Gateway
Gateway.BURST, Gateway.PER_SECOND = 8, 5

local FIELDS: any = {
	Choose = { sessionId = true, option = true },
	Close = { sessionId = true },
	ShopView = { sessionId = true },
	Buy = { sessionId = true, productId = true, rotationKey = true, requestId = true, confirmation = true },
	Tracker = {},
}

function Gateway.new(deps: any, sessions: any, talk: any, shop: any, merchants: any?): any
	return setmetatable({ deps = deps, sessions = sessions, talk = talk, shop = shop, merchants = merchants, buckets = {} }, Gateway) :: any
end

function Gateway.forget(self: any, player: any)
	self.buckets[player] = nil
end

local function allowed(self: any, player: any): boolean
	local now = self.deps.clock()
	local b = self.buckets[player] or { tokens = Gateway.BURST, at = now }
	b.tokens = math.min(Gateway.BURST, b.tokens + (now - b.at) * Gateway.PER_SECOND)
	b.at = now
	self.buckets[player] = b
	if b.tokens < 1 then return false end
	b.tokens -= 1
	return true
end

function Gateway.handle(self: any, player: any, action: unknown, request: unknown): any
	if not allowed(self, player) then return { ok = false, code = "RateLimited" } end
	local fields = if type(action) == "string" then FIELDS[action] else nil
	if not fields or type(request) ~= "table" then return { ok = false, code = "InvalidRequest" } end
	for key, value in request :: any do
		if not fields[key] or type(value) ~= "string" or #value == 0 or #value > 64 then
			return { ok = false, code = "InvalidRequest" }
		end
	end
	local r = request :: any
	if action == "Choose" then
		local s = self.sessions.byPlayer[player]
		local owner = if s and s.merchantId then self.merchants else self.talk
		if not owner then return { ok = false, code = "InvalidSession" } end
		return owner:choose(player, r.sessionId, r.option)
	elseif action == "Buy" then
		return self.shop:buy(player, r)
	elseif action == "ShopView" then
		local view = self.shop:view(player, r.sessionId)
		return if view then { ok = true, view = view } else { ok = false, code = "InvalidSession" }
	elseif action == "Close" then
		local s = self.sessions.byPlayer[player]
		return { ok = s ~= nil and s.id == r.sessionId and self.sessions:close(player, "ClosedByPlayer") }
	end
	if not self.deps.isReady(player) then return { ok = false, code = "ProfileNotReady" } end
	return { ok = true, quests = State.current(self.deps.get(player)) }
end

-- A quest object's server-side prompt fired. The prompt event alone proves nothing: check again.
function Gateway.found(self: any, player: any, questId: string, pointId: string): (boolean, string)
	local deps = self.deps
	if not deps.isReady(player) then return false, "ProfileNotReady" end
	if deps.inBattle(player) then return false, "InBattle" end
	if not deps.nearPoint(player, questId, pointId) then return false, "TooFar" end
	local ok, code = State.discover(deps.get(player), questId, pointId, deps.now())
	if ok then deps.changed(player, questId, code, pointId) end
	return ok, code
end

return Gateway
