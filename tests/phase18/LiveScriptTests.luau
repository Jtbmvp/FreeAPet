--!nonstrict
-- OFFLINE checks of the LIVE NPC scripts (B6, B7, B8): their real source runs against fake services
-- and FIXTURE profiles. No DataStore, no world, no real player, not a Play test.
-- Call with loadstring: require(module)(loadstring) -> { passed, failed, lines }.
return function(compile)
	local Real, SSS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService")
	local Http = game:GetService("HttpService")
	local Staging = game:GetService("ServerStorage").Phase18_Staging:Clone() -- fresh copy: no stale require cache
	local passed, failed, lines = 0, 0, {}
	local function test(name, fn)
		local ok, err = pcall(fn)
		if ok then passed += 1 else failed += 1 end
		table.insert(lines, (if ok then "PASS " else "FAIL ") .. name .. (if ok then "" else " :: " .. tostring(err)))
	end
	local function eq(a, b) if a ~= b then error(`expected {b}, got {a}`, 2) end end
	local function copy(t) return Http:JSONDecode(Http:JSONEncode(t)) end
	local function find(root, name) return assert(root:FindFirstChild(name, true), name) end
	local STOCK = { QuickCapsule = 5, LeafCapsule = 4, TimerCapsule = 3, SandCapsule = 2, LastChanceCapsule = 7, FrostCapsule = 9, RoyalCapsule = 6 }

	local function world()
		local w = { clock = 1000, busy = false, pos = Vector3.zero, saves = {}, later = {}, hooks = {}, caught = {}, sent = {} }
		local SIGNALS = { OnServerEvent = true, Triggered = true, PlayerAdded = true, PlayerRemoving = true, Event = true }
		local function signal()
			local s = { list = {} }
			function s:Connect(f) table.insert(s.list, f) end
			function s:Fire(...) for _, f in s.list do f(...) end end
			return s
		end
		local function node(name)
			local kids = {}
			local n = { name = name, Parent = true, Position = Vector3.zero }
			local function kid(_, k) kids[k] = kids[k] or node(k) return kids[k] end
			n.WaitForChild = kid
			n.FindFirstChild = function(_, k) return kids[k] end
			n.FindFirstChildOfClass = function() return nil end
			n.GetChildren = function() return {} end
			n.GetPlayers = function() return {} end
			n.IsStudio = function() return true end
			n.JSONEncode = function(_, v) return Http:JSONEncode(v) end
			n.JSONDecode = function(_, v) return Http:JSONDecode(v) end
			n.GenerateGUID = function() w.ids = (w.ids or 0) + 1 return "guid" .. w.ids end
			n.GetServerTimeNow = function() return 1800000000 end
			n.FireClient = function(_, _, m) table.insert(w.sent, m) end
			n.Fire = function() end
			return setmetatable(n, { __index = function(_, k)
				if type(k) ~= "string" or not k:match("^%u") then return nil end
				if SIGNALS[k] then local s = signal() rawset(n, k, s) return s end
				return kid(n, k)
			end })
		end
		local services = {}
		function w.service(name) services[name] = services[name] or node(name) return services[name] end
		w.data = { cash = 100000, capsules = 1021, capsuleStock = copy(STOCK), npcQuests = {}, npcMet = {}, animals = {}, missions = {},
			playerTotalXp = 0, rewardRevision = 0 }
		for _, id in { "Fisher", "Thirsty", "IceFisher", "OldMan" } do w.data.npcQuests[id] = { state = "done", progress = 1 } end
		for _, k in { "fisherman", "thirstyMan", "iceFisherman", "oldMan" } do
			w.data[k] = { natureTold = true, desertTold = true, frostTold = true, royalTold = true }
		end
		local attrs = {}
		w.player = { UserId = -1, Name = "Fixture", Parent = true,
			GetAttribute = function(_, k) return attrs[k] end, SetAttribute = function(_, k, v) attrs[k] = v end,
			Character = { FindFirstChildOfClass = function() return { Health = 100 } end, FindFirstChild = function() return { Position = w.pos } end } }
		local modules = {
			PlayerDataService = {
				Get = function() return w.data end, IsReady = function() return w.data ~= nil end, GetCommitted = function() return w.data end,
				SaveNow = function() if w.data then table.insert(w.saves, copy(w.data)) end end,
				SaveConfirmed = function(_, check, done) if check(copy(w.data)) then done(copy(w.data)) end end, OnLoaded = function() end,
			},
			PlayerStateService = {
				AddCash = function(_, n) w.data.cash += n end,
				TrySpend = function(_, n) if w.data.cash < n then return false end w.data.cash -= n return true end,
			},
			PlayerMutationGuard = { IsBusy = function() return w.busy end },
			NotifyService = { Send = function() end },
			AnimalService = { Get = function(id) return w.caught[id] and { speciesId = w.caught[id] } end, Rescale = function() end },
			NpcMet = { SAVE_KEY = "npcMet", Mark = function() end, Sync = function() end },
			QuestTargetService = { ForQuest = function() end },
			Remotes = { Get = function(n) return node(n) end, GetFunction = function(n) return node(n) end },
			Types = {},
		}
		w.modules = modules
		local env = setmetatable({
			game = { GetService = function(_, n) return w.service(n) end },
			require = function(n)
				local own = Staging:FindFirstChild(n.name)
				if own then return require(own) end
				if not modules[n.name] then modules[n.name] = require(find(Real, n.name)) end
				return modules[n.name]
			end,
			script = { Parent = node("Services") },
			Instance = { new = function(class)
				local n = node(class)
				if class == "BindableFunction" then table.insert(w.hooks, n) end
				return n
			end },
			os = { clock = function() return w.clock end, time = function() return 1800000000 end },
			task = { wait = function() coroutine.yield() end, defer = function(f, ...) f(...) end,
				spawn = function(f, ...) local co = coroutine.create(f) assert(coroutine.resume(co, ...)) end,
				delay = function(t, f) table.insert(w.later, { at = w.clock + t, f = f }) end },
		}, { __index = getfenv() })
		function w.stage(name) return require(Staging[name]) end
		function w.run(source, name) return setfenv(assert(compile(source, name)), env)() end
		function w.pass(seconds)
			w.clock += seconds
			for i = #w.later, 1, -1 do if w.later[i].at <= w.clock then table.remove(w.later, i).f() end end
		end
		return w
	end
	local function live(name) return find(SSS, name).Source end

	-- B6 ---------------------------------------------------------------------------------
	local function shop()
		local w = world()
		w.shop = w.run(live("TravelerShop"), "TravelerShop")
		local root = { Position = Vector3.zero, Parent = true }
		w.shop.Open(w.player, root)
		function w.buy(id) w.clock += 0.3 return w.shop.Buy(w.player, id) end
		return w
	end
	test("B6 a purchase is saved once, 1.5 s later, cash and capsule together", function()
		local w = shop() eq(w.buy("QuickCapsule").ok, true) eq(#w.saves, 0) w.pass(1.6) eq(#w.saves, 1)
		eq(w.saves[1].cash, 99850) eq(w.saves[1].capsuleStock.QuickCapsule, 6) w.pass(60) eq(#w.saves, 1)
	end)
	test("B6 a burst shares one save that holds every purchase", function()
		local w = shop() for _ = 1, 4 do eq(w.buy("QuickCapsule").ok, true) end w.pass(1.6)
		eq(#w.saves, 1) eq(w.saves[1].capsuleStock.QuickCapsule, 9) eq(w.saves[1].cash, 99400)
		w.buy("QuickCapsule") w.pass(1.6) eq(#w.saves, 2)
	end)
	test("B6 refused purchases change nothing and request no save", function()
		local w = shop() w.busy = true eq(w.buy("QuickCapsule").ok, false) w.busy = false
		w.data.cash = 10 eq(w.buy("QuickCapsule").ok, false) w.data.cash = 100000 eq(w.buy("Nope").ok, false)
		w.pos = Vector3.new(500, 0, 0) eq(w.buy("QuickCapsule").ok, false)
		w.pass(5) eq(#w.saves, 0) eq(w.data.cash, 100000) eq(w.data.capsuleStock.QuickCapsule, 5)
	end)
	test("B6 leaving before the delayed save is harmless", function()
		local w = shop() w.buy("QuickCapsule") w.service("Players").PlayerRemoving:Fire(w.player) w.data = nil w.pass(5) eq(#w.saves, 0)
	end)

	test("transition: the old shop sells nothing while the four merchants are open, and comes back when they are off", function()
		local w = shop() eq(w.buy("QuickCapsule").ok, true)
		local folder, on = w.service("ReplicatedStorage"):WaitForChild("Phase18"), true
		folder.GetAttribute = function(_, name) return name == "Shops" and on end
		local before = copy(w.data) local sent = #w.sent
		eq(w.buy("QuickCapsule").ok, false) -- a visit that was already open
		w.shop.Open(w.player, { Position = Vector3.zero, Parent = true }) eq(#w.sent, sent) -- and no new one
		local function same(x, y) -- nothing owned is touched
			if type(x) ~= "table" or type(y) ~= "table" then return x == y end
			for k, v in x do if not same(v, y[k]) then return false end end
			for k in y do if x[k] == nil then return false end end
			return true
		end
		eq(same(w.data, before), true)
		on = false eq(w.buy("QuickCapsule").ok, true)
	end)

	-- B7 ---------------------------------------------------------------------------------
	local NPCS = { FishermanServer = "Fisher", ThirstyManServer = "Thirsty", IceFishermanServer = "IceFisher", OldManServer = "OldMan" }
	local function npc(name, source)
		local w = world()
		w.modules.TravelerShop = w.run(live("TravelerShop"), "TravelerShop")
		w.run(source or live(name), name)
		w.hook = assert(w.hooks[#w.hooks], "no QA hook").OnInvoke
		return w
	end
	local function sameStock(w) for id, n in STOCK do eq(w.data.capsuleStock and w.data.capsuleStock[id], n) end eq(w.data.capsules, 1021) end
	for name, questId in NPCS do
		test(`B7 {name} reset clears only its own quest`, function()
			local w = npc(name) w.hook(w.player, "reset") sameStock(w) eq(w.data.cash, 100000)
			for _, other in NPCS do eq(w.data.npcQuests[other] == nil, other == questId) end
		end)
	end
	test("B7 control: the old wipe line IS caught by this check", function()
		local anchor = "data[D.STATE_KEY] = nil -- B7"
		local source, n = live("FishermanServer"):gsub(anchor:gsub("%p", "%%%0"), "data[D.STOCK_KEY] = nil\n" .. anchor)
		eq(n, 1) local w = npc("FishermanServer", source) w.hook(w.player, "reset") eq(pcall(sameStock, w), false)
	end)
	for _, name in { "IceFishermanServer", "OldManServer" } do
		test(`B7 {name} state/reset/restore round trip keeps every capsule`, function()
			local w = npc(name) local snap = w.hook(w.player, "state") w.hook(w.player, "reset") w.hook(w.player, "restore", snap)
			sameStock(w) eq(w.data.npcQuests[NPCS[name]].state, "done")
		end)
	end

	-- B8 ---------------------------------------------------------------------------------
	local function captures(patched)
		local w = world()
		local source = live("ProgressionService")
		if patched then source = patched(source) end
		w.service("ServerScriptService")
		local service = w.run(source, "ProgressionService") w.modules.ProgressionService = service
		w.original = service.Outcome
		w.run(live("NpcQuestServer"), "NpcQuestServer") w.service_ = service
		w.data.npcQuests.Fisher = { state = "active", progress = 0 }
		w.caught = { wolf = "SpiritWolf", other = "SandWyrm" }
		function w.outcome(kind, token) return service.Outcome(w.player, kind, 5, {}, token) end
		function w.progress() return w.data.npcQuests.Fisher.progress end
		return w
	end
	-- ProgressionService.OnOutcome is live since 2026-12-22 (Codex). NpcQuestServer must use it, and must still count
	-- through its old wrapper if a version without it ever comes back.
	local function without(source)
		local out, n = source:gsub("function ProgressionService%.OnOutcome%(", "function ProgressionService.OnOutcomeRemoved(") assert(n == 1, "OnOutcome is not in the live script")
		return out
	end
	for label, p in { ["live hook"] = false, ["fallback without the hook"] = without } do
		test(`B8 {label}: the right capture counts exactly once`, function()
			local w = captures(p) eq(w.service_.Outcome == w.original, p == false)
			eq(w.outcome("win", "w1"), true) eq(w.progress(), 0) eq(w.outcome("capture", "other"), true) eq(w.progress(), 0)
			eq(w.outcome("capture", "wolf"), true) eq(w.progress(), 1) eq(w.outcome("capture", "wolf"), false) eq(w.progress(), 1)
		end)
	end
	-- LiveAdapter ------------------------------------------------------------------------
	local function adapter()
		local w = world()
		w.data.inventory = { version = 1, items = {}, cosmetics = {} } w.data.commerce = { revision = 0, receipts = {} }
		w.data.fisherman = {}
		w.modules.InventoryService = { Get = function() return { freeSlots = 10 } end }
		w.modules.ProgressionService = w.run(live("ProgressionService"), "ProgressionService")
		w.events, w.savedIds = {}, {}
		local Talk, Dialogue, lines = w.stage("QuestConversation"), w.stage("QuestDialogue"), {}
		for id, name in { MissingCatch = "FishermanServer", LastDrop = "ThirstyManServer", FrozenTrial = "IceFishermanServer", RoyalRelic = "OldManServer" } do
			lines[id] = Talk.merge(compile("return " .. live(name):match("local LINES = (%b{})"))(), Dialogue[id])
		end
		w.callbacks = { lines = lines, reachable = function() return true end, nearNpc = function() return true end, nearPoint = function() return true end,
			sessionClosed = function() end, purchaseAccepted = function() end, purchaseSaved = function(_, id) table.insert(w.savedIds, id) end,
			questEvent = function(_, name) table.insert(w.events, name) end }
		w.build = function() return w.run(Staging.LiveAdapter.Source, "LiveAdapter").build(w.callbacks) end
		return w
	end
	test("the accepted income is used in the published game too", function()
		for _, studio in { true, false } do
			local f = loadstring(game:GetService("ReplicatedStorage").Shared.Config.BalanceTuning.Source)
			setfenv(f, setmetatable({ game = { GetService = function() return { IsStudio = function() return studio end } end } }, { __index = getfenv() }))
			local t = f() eq(t.economyActive, true) eq(t.economy, t.proposed) eq(t.economy.offlinePercent, 0.10) eq(t.economy.biomes.Kingdom, 2.5)
		end
	end)
	test("LiveAdapter refuses to start outside Studio with unapproved values", function()
		local w = adapter() w.service("RunService").IsStudio = function() return false end
		local catalogue = w.stage("MerchantCatalogues") catalogue.approved = false
		local ok, err = pcall(w.build) catalogue.approved = true
		eq(ok, false) assert(tostring(err):find("catalogue is not approved"), err)
	end)
	test("LiveAdapter starts outside Studio with the approved catalogue", function()
		local w = adapter() w.service("RunService").IsStudio = function() return false end
		assert(w.build().shop:open(w.player, "GnomBert"))
	end)
	test("LiveAdapter: quest accepted, won, claimed once through the gateway", function()
		local w = adapter() w.data.npcQuests.Fisher = nil -- never played the old quest
		local a, p = w.build(), w.player
		local page = a.talk:open(p, "MissingCatch") eq(page.node, "offer")
		eq(a.gateway:handle(p, "Choose", { sessionId = page.sessionId, option = "accept" }).node, "accepted")
		local spec = assert(a.encounters:open(p.UserId, w.data, "MissingCatch"))
		a.encounters:resolve(w.data, { encounterId = spec.encounterId, questId = spec.questId, ownerUserId = spec.ownerUserId, speciesId = spec.speciesId, outcome = "Victory" })
		page = a.talk:open(p, "MissingCatch") eq(page.node, "ready")
		eq(a.gateway:handle(p, "Choose", { sessionId = page.sessionId, option = "claim" }).node, "menu")
		eq(w.data.cash, 102500) eq(w.data.playerTotalXp, 250) eq(w.data.npcQuestsV2.interiors.Cabin, true)
		eq(a.gateway:handle(p, "Choose", { sessionId = page.sessionId, option = "claim" }).code, "InvalidOption") eq(w.data.cash, 102500)
	end)
	test("LiveAdapter: purchase is confirmed by one delayed save", function()
		local w = adapter() local a, p = w.build(), w.player
		local s = assert(a.shop:open(p, "GnomBert")) local key = a.shop:restock().rotationKey
		for i = 1, 2 do eq(a.gateway:handle(p, "Buy", { sessionId = s.id, productId = "BattleItem.SmallPotion", rotationKey = key, requestId = "r" .. i }).code, "Purchased") end
		eq(#w.savedIds, 0) w.pass(1.6) eq(table.concat(w.savedIds, ","), "r2") eq(w.data.cash, 99920) eq(w.data.inventory.items.SmallPotion, 2)
	end)
	-- Cutover patches (LivePatches): doors and Quests panel ----------------------------------
	local Patches = require(Staging.LivePatches)
	local Scripts = game:GetService("StarterPlayer").StarterPlayerScripts
	local function current(name) return (if Patches.path[name] == "ServerScriptService" then SSS else Scripts)[name].Source end
	-- Once applied, the live source is already the patched one.
	local function patched(name)
		local s = current(name)
		return if s:find("InteriorAccess_", 1, true) or s:find("Phase 18: while", 1, true) or s:find("Phase 18 quest", 1, true) then s else Patches.source(name, s)
	end
	for name in Patches.path do
		test(`cutover: {name} patch fits the live version and compiles`, function() assert(compile(patched(name), name)) end)
	end
	local function doorRule(source)
		local body = assert(source:match("(local function locked.-\nend\n)local LIFT"), "locked() not found")
		local sent = {}
		local env = setmetatable({ hinted = {}, NpcMet = { Attr = function(k) return "NpcMet_" .. k end },
			NotifyService = { Send = function(_, m) table.insert(sent, m.text) end } }, { __index = getfenv() })
		local fn = setfenv(assert(compile(body .. "\nreturn locked")), env)()
		return function(attrs, door)
			table.clear(env.hinted) table.clear(sent)
			local get = function(t) return { GetAttribute = function(_, k) return t[k] end } end
			return fn(get(attrs), get(door or { RequiresNpc = "Fisher", RequiresNpcName = "Fisherman" })), sent[1]
		end
	end
	test("cutover: doors keep today's rule while Phase 18 is off", function()
		local new = doorRule(patched("InteriorDoorsServer"))
		for _, attrs in { {}, { NpcMet_Fisher = true }, { NpcMet_Fisher = false }, { NpcMet_OldMan = true } } do
			local shut, text = new(attrs) local met = attrs.NpcMet_Fisher == true
			eq(shut, not met) eq(text, if met then nil else "Locked! Talk to the Fisherman first.")
		end
		eq(new({}, {}), false) -- exits and unlocked doors
	end)
	test("cutover: with Phase 18 on, only the finished quest opens the door", function()
		local rule = doorRule(patched("InteriorDoorsServer"))
		eq(rule({ InteriorAccess_Fisher = true }), false)
		local shut, text = rule({ InteriorAccess_Fisher = false, NpcMet_Fisher = true }) eq(shut, true) eq(text, "Locked! Finish the Fisherman's quest first.")
		eq(rule({ InteriorAccess_OldMan = true, InteriorAccess_Fisher = false }), true)
	end)
	local function panel(view, on)
		local w = world() w.data.npcQuests.Fisher = { state = "active", progress = 0 } w.caught = { wolf = "SpiritWolf" }
		w.modules.ProgressionService = w.run(live("ProgressionService"), "ProgressionService")
		if on then rawset(w.service("ServerStorage"):WaitForChild("Phase18QuestPanel"), "Invoke", function() return view end) end
		w.run(patched("NpcQuestServer"), "NpcQuestServer") table.clear(w.sent)
		function w.push() w.service("ServerStorage"):WaitForChild("NpcQuestPush").Event:Fire(w.player) end
		return w
	end
	test("cutover: old quests still count while Phase 18 is off", function()
		local w = panel(nil, false) w.modules.ProgressionService.Outcome(w.player, "capture", 5, {}, "wolf") eq(w.data.npcQuests.Fisher.progress, 1)
	end)
	test("cutover: with Phase 18 on, captures leave the old quests alone", function()
		local w = panel({}, true) w.modules.ProgressionService.Outcome(w.player, "capture", 5, {}, "wolf") eq(w.data.npcQuests.Fisher.progress, 0)
	end)
	return { passed = passed, failed = failed, lines = lines, patch = patch }
end
