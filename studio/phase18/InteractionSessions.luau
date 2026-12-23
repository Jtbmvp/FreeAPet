--!strict
-- One authoritative NPC interaction per player (dialogue or shop). Fixes B4: the server
-- closes it when the player walks off, teleports, dies, enters battle or leaves.
-- deps: now(), newId(), reachable(player, npcId, distance) -> boolean (alive, not battling, near)
--       onClosed(player, session, reason), detail?(player, npcId) -> string (where the player was, for the log)
local Sessions = {}
Sessions.__index = Sessions
Sessions.LEASH = 6 -- extra studs before an open session closes, so edges do not flicker
Sessions.IDLE = 1800 -- seconds without a request. It used to count from the opening: a long, quiet visit was cut off after 15 minutes
Sessions.LOG = 40 -- newest closings kept, to explain a "random" one: self.log

function Sessions.new(deps: any): any
	return setmetatable({ deps = deps, byPlayer = {}, log = {} }, Sessions) :: any
end

function Sessions.close(self: any, player: any, reason: string): boolean
	local s = self.byPlayer[player]
	if not s then return false end
	self.byPlayer[player] = nil
	s.closed = true
	local now = self.deps.now()
	local entry = { npc = s.npcId, kind = s.kind, reason = reason, open = now - s.openedAt, idle = now - s.usedAt,
		player = tostring(player), detail = self.deps.detail and self.deps.detail(player, s.npcId) or "" }
	table.insert(self.log, entry)
	if #self.log > Sessions.LOG then table.remove(self.log, 1) end
	self.deps.onClosed(player, s, reason)
	return true
end

function Sessions.open(self: any, player: any, kind: string, npcId: string, distance: number): any
	if not self.deps.reachable(player, npcId, distance) then return nil end
	self:close(player, "Replaced")
	local s = { id = self.deps.newId(), kind = kind, npcId = npcId, distance = distance, openedAt = self.deps.now(), usedAt = self.deps.now(), closed = false }
	self.byPlayer[player] = s
	return s
end

-- Every request goes through here; a stale or foreign id never closes the live session.
function Sessions.check(self: any, player: any, id: unknown, kind: string, sweeping: boolean?): (any, string?)
	local s = self.byPlayer[player]
	if not s or s.id ~= id or s.kind ~= kind then return nil, "InvalidSession" end
	if self.deps.now() - s.usedAt > Sessions.IDLE then
		self:close(player, "Expired")
		return nil, "SessionExpired"
	end
	if not self.deps.reachable(player, s.npcId, s.distance + Sessions.LEASH) then
		self:close(player, "OutOfReach")
		return nil, "TooFar"
	end
	if not sweeping then s.usedAt = self.deps.now() end
	return s, nil
end

-- One pass over OPEN sessions only (call about twice a second).
function Sessions.sweep(self: any)
	for player, s in table.clone(self.byPlayer) do
		self:check(player, s.id, s.kind, true)
	end
end

return Sessions
