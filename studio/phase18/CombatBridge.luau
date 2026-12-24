--!strict
-- The only door between quests and battles. Codex's side will be an adapter:
--   available() -> boolean
--   start(player, spec, done) -> boolean   true = the fight began; call done(result) when it ends
--   result = { encounterId, questId, ownerUserId, speciesId, outcome } (QUEST_ENCOUNTER_CONTRACT.md)
-- The live adapter is CombatAdapter. Optional: show(player, creatures), stop().
-- Without an adapter, or with the encounters flag off, no quest fight can start and nothing is lost.
local Bridge = {}
Bridge.disabled = table.freeze({ available = function() return false end, start = function() return false end })

function Bridge.wrap(adapter: any, enabled: boolean): any
	if not enabled or adapter == nil then return Bridge.disabled end
	assert(type(adapter.available) == "function" and type(adapter.start) == "function", "invalid combat adapter")
	return table.freeze({
		available = function(): boolean
			local ok, yes = pcall(adapter.available)
			return ok and yes == true
		end,
		start = function(player: any, spec: any, done: (any) -> ()): boolean
			local ok, started = pcall(adapter.start, player, spec, done)
			return ok and started == true
		end,
	})
end

return table.freeze(Bridge)
