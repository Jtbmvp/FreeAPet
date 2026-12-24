--!strict
-- What a product really does and when it may be used, in short sentences. The shop shows the
-- registry description and `note`; effects and restrictions are ready for a fuller view. Every number
-- is read from the registries and the server's own capture settings, so the text cannot drift from the rules.
local Shared = game:GetService("ReplicatedStorage").Shared
local Capsules = require(Shared.Combat.Capsules)
local Items = require(Shared.Combat.BattleItems)
local Capture = require(game:GetService("ServerScriptService").Server.Combat.Capture)
local Facts = {}
local BOSSES_OPEN = false -- the Mythic Boss battles (Phase 19). Set to true together with them

local BIOME = { Ice = "Frozen Tundra", Kingdom = "Forgotten Kingdom" }
local WHERE = { wild = "wild battles", pvp1v1 = "1v1 PvP", pvp2v2 = "2v2 PvP", villain = "villain battles",
	cooperativeBoss = "co-op boss battles", eventBoss = "event boss battles" }
local WHERE_ORDER = { "wild", "pvp1v1", "pvp2v2", "villain", "cooperativeBoss", "eventBoss" }

local function pct(n: number): string
	return (string.format("%.1f", n * 100):gsub("%.0$", "")) .. "%"
end
local function times(n: number): string
	return "x" .. (string.format("%.2f", n):gsub("0+$", ""):gsub("%.$", ""))
end

local rules: { [string]: (any) -> string } = {
	standard = function() return "Normal capture chance." end,
	higher = function(t) return `{times(t.higher)} capture chance.` end,
	opening = function(t) return `{times(t.opening)} capture chance in the first round. Normal chance after that.` end,
	rounds = function(t) return `+{pct(t.growth)} capture chance for every round played, up to {times(t.roundsCap)}.` end,
	lowHP = function(t) return `{times(t.lowHP)} capture chance when the target is below {pct(t.threshold)} HP. Normal chance otherwise.` end,
	critical = function(t) return `{pct(t.critical)} chance of an instant capture. If not, the normal chance applies.` end,
	status = function(t) return `+{pct(t.status)} capture chance for every negative status on the target, up to {times(1 + t.status * t.statusCap)}.` end,
	energy = function(t) return `Capture chance grows as the target loses Energy, up to {times(1 + t.energy)} at 0 Energy.` end,
	guarantee = function() return "Never fails on a pet it can capture." end,
	boss = function() return "Captures a Mythic Boss Pet." end,
}

local function capsule(def: any): any
	local limits
	if def.biome then
		limits = { `Only for the Mythic Boss Pet of {BIOME[def.biome] or def.biome}.`, "Cannot capture ordinary wild pets." }
		if not BOSSES_OPEN then table.insert(limits, "Those boss battles are not open yet. Keep the capsule for later.") end
	else
		limits = { "Wild pets only. Not for boss pets or other players' pets." }
		local mythic = Capture.tuning.naturalMythics and def.id == "Basic"
		table.insert(limits, if mythic then "Can capture wild Mythic pets. Cannot capture Exclusive pets." else "Cannot capture Mythic or Exclusive pets.")
	end
	table.insert(limits, "One capsule is used per throw, even if the pet escapes.")
	return { effects = { assert(rules[def.rule], "no text for " .. def.rule)(Capture.tuning) }, restrictions = limits,
		note = if def.biome and not BOSSES_OPEN then "Those battles are not open yet." else nil }
end

local function item(def: any): any
	local e, effects = def.effect, { def.description }
	if e.reviveEnergy then table.insert(effects, `The pet returns with {e.reviveEnergy}% Energy.`) end
	if e.boost then table.insert(effects, if e.boost.limit == 1 then "Does not stack with itself." else `Stacks up to {e.boost.limit} times.`) end
	local places = {}
	for _, id in WHERE_ORDER do
		if Items.encounters[id] then table.insert(places, WHERE[id]) end
	end
	return { effects = effects, restrictions = {
		if def.target == "faintedReserve" then "Use on a fainted pet in your team, not the active one." else "Use on your active pet.",
		`Up to {def.limit} per battle.` .. (if def.consumesTurn then " Uses your turn." else ""),
		`Works in {table.concat(places, ", ")}.`,
	} }
end

local cache: { [string]: any } = {}
-- { effects = { string }, restrictions = { string }, note = string? }: note = what a buyer must know right now
function Facts.of(kind: string, id: string): any
	local key = kind .. "." .. id
	if not cache[key] then
		local def = if kind == "Capsule" then Capsules.byId[id] else Items.byId[id]
		assert(def, "unknown product " .. key)
		cache[key] = if kind == "Capsule" then capsule(def) else item(def)
	end
	return cache[key]
end

return table.freeze(Facts)
