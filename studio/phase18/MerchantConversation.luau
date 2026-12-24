--!strict
-- A merchant's short greeting. "browse" is offered only while a shop presentation exists, and replaces
-- this dialogue with a Shop session. Buying is MerchantShop's job; its result carries the thank-you line.
-- deps: isReady(player), canBrowse() -> boolean
local Merchants = require(script.Parent.MerchantRegistry)
local Talk = {}
Talk.__index = Talk

function Talk.new(deps: any, sessions: any, shop: any): any
	return setmetatable({ deps = deps, sessions = sessions, shop = shop }, Talk) :: any
end

-- Called by the server when the merchant's prompt fires.
function Talk.open(self: any, player: any, merchantId: string): any
	local m = Merchants.byId[merchantId]
	if not m or not self.deps.isReady(player) then return nil end
	local s = self.sessions:open(player, "Dialogue", m.id, m.interactionDistance)
	if not s then return nil end
	s.merchantId, s.offered = m.id, { bye = true }
	local options = { { id = "bye", label = "Goodbye." } }
	if self.deps.canBrowse() then
		s.offered.browse = true
		table.insert(options, 1, { id = "browse", label = "Show me what you have." })
	end
	return { ok = true, sessionId = s.id, npc = m.id, merchant = m.id, node = "intro", text = m.intro, options = options }
end

function Talk.choose(self: any, player: any, sessionId: unknown, option: unknown): any
	local s, problem = self.sessions:check(player, sessionId, "Dialogue")
	if not s then return { ok = false, code = problem } end
	if not s.merchantId or type(option) ~= "string" or not s.offered[option] then return { ok = false, code = "InvalidOption" } end
	if option == "browse" then
		local opened = self.shop:open(player, s.merchantId)
		local view = opened and self.shop:view(player, opened.id)
		if view then return { ok = true, shop = view } end
	end
	self.sessions:close(player, "Finished")
	return { ok = true, closed = true }
end

return Talk
