--!nonstrict
-- OFFLINE: the live InventoryService source with fixture profiles and the live capacity read fresh from its source.
-- Call with loadstring. Returns { passed, failed, lines, report }.
return function(compile)
	local RS, SSS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService")
	local passed, failed, lines, report = 0, 0, {}, {}
	local function check(name, ok, detail)
		if ok then passed += 1 else failed += 1 end
		table.insert(lines, (if ok then "PASS " else "FAIL ") .. name .. (if ok then "" else " :: " .. tostring(detail)))
	end
	local Capsules, Items = require(RS.Shared.Combat.Capsules), require(RS.Shared.Combat.BattleItems)
	local fresh = RS.Shared.Config:Clone() -- require() of the live one may return an old copy in Edit
	local Config = { Inventory = { capacity = require(fresh.BalanceTuning).inventoryCapacity, columns = 6 } }
	local Players = game:GetService("Players")
	local player = { Parent = Players, UserId = 1, GetAttribute = function() end, SetAttribute = function() end }
	local data, tags = nil, {}
	local service = SSS.Server.Services.InventoryService
	local fakes = {
		[RS.Shared.Config] = Config, [RS.Shared.Remotes] = {},
		[service.Parent.PlayerDataService] = { IsReady = function() return true end, Get = function() return data end },
		[service.Parent.PlayerTagService] = { TitleFor = function() return { id = "x" } end, Unlocked = function() return tags end },
	}
	local function load(capacity)
		Config.Inventory.capacity = capacity
		local chunk = compile(service.Source)
		setfenv(chunk, setmetatable({ script = service, require = function(m) return fakes[m] or require(m) end }, { __index = getfenv(0) }))
		return chunk()
	end
	local function profile(nCapsules, nItems, nTags)
		local d = { cash = 0, capsules = 0, capsuleStock = {}, inventory = { version = 1, items = {}, cosmetics = {} } }
		for i, c in Capsules.ordered do if i <= nCapsules then if c.storage == "BasicCapsule" or c.id == "Basic" then d.capsules = 5 else d.capsuleStock[c.storage] = i + 2 end end end
		for i, it in Items.ordered do if i <= nItems then d.inventory.items[it.id] = i end end
		tags = {} for i = 1, nTags do tags[i] = { id = "Tag" .. i, emoji = "*", color = "FFFFFF" } end
		return d
	end
	local C, I = #Capsules.ordered, #Items.ordered
	table.insert(report, `{C} capsules + {I} battle items = {C + I} possible stacks, plus name tags; capacity 24 -> {Config.Inventory.capacity}`)
	check("capacity is 48", Config.Inventory.capacity == 48, Config.Inventory.capacity)
	local before = profile(C, I, 6)
	data = before
	local Http = game:GetService("HttpService")
	local snapshot = Http:JSONEncode(before)
	local old, new = load(24), load(48)
	local V = load(48)
	local function view(cap, cat) Config.Inventory.capacity = cap return V.Get(player, cat) end
	local a, b = view(24, "All"), view(48, "All")
	check("the change moves nothing in the save", Http:JSONEncode(data) == snapshot)
	check("the same stacks before and after", a and b and #a.entries == #b.entries and a.usedSlots == b.usedSlots)
	check("every stack and its amount is listed", #b.entries == C + I + 6, #b.entries)
	local slots, clash = {}, false
	for _, e in b.entries do clash = clash or slots[e.slot] ~= nil slots[e.slot] = true end
	check("no two stacks share a place", not clash)
	check("everything a player can own has a place", b.usedSlots <= 48, b.usedSlots)
	check("free places", b.freeSlots == 48 - b.usedSlots and a.freeSlots == 0, `{a.freeSlots} {b.freeSlots}`)
	for _, cat in { "Capsules", "Items", "Cosmetics" } do
		local v = view(48, cat)
		check(cat .. " tab", v and #v.entries == (({ Capsules = C, Items = I, Cosmetics = 6 }) :: any)[cat] and v.entries[1].slot == 1)
	end
	data = profile(C, I, 40)
	local over = view(48, "All")
	check("more tags than places: none is dropped by the server, nothing can go negative", #over.entries == C + I + 40 and over.freeSlots == 0)
	table.insert(report, `with 40 name tags: {over.usedSlots} used of 48`)
	fresh:Destroy()
	return { passed = passed, failed = failed, lines = lines, report = report }
end
