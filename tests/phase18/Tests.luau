--!nonstrict
-- OFFLINE tests: real Phase 18 modules + the game's real registries, ProfileMigration and
-- WildEncounter, with FIXTURE players, clocks and profiles. No DataStore, no world, not a
-- Play test. Returns { passed, failed, lines }.
return function(P, compile)
	local Registry, State = require(P.QuestRegistry), require(P.QuestState)
	local Encounters, Rewards = require(P.QuestEncounters), require(P.QuestRewards)
	local Migration, Policy = require(P.QuestMigration), require(P.EncounterPolicy)
	local Merchants, Proposal = require(P.MerchantRegistry), require(P.MerchantCatalogues)
	local Rotation, Ledger, Stock = require(P.StockRotation), require(P.StockLedger), require(P.Stock)
	local Sessions, Shop = require(P.InteractionSessions), require(P.MerchantShop)
	local Server = game:GetService("ServerScriptService").Server
	local LiveMigration = require(Server.Services.ProfileMigration)
	local Http = game:GetService("HttpService")

	local passed, failed, lines = 0, 0, {}
	local function test(name, fn)
		local ok, err = xpcall(fn, function(e) return tostring(e) .. " @ " .. debug.traceback(nil, 2):gsub("\n", " < "):sub(1, 200) end)
		if ok then passed += 1 else failed += 1 end
		table.insert(lines, (if ok then "PASS " else "FAIL ") .. name .. (if ok then "" else " :: " .. err))
	end
	local function eq(a, b) if a ~= b then error(`expected {b}, got {a}`, 2) end end
	local function copy(t) return Http:JSONDecode(Http:JSONEncode(t)) end -- what a save round trip does

	local function profile()
		return { schemaVersion = 3, cash = 100000, baseSlots = 10, animals = {}, research = {}, index = {}, capsules = 0,
			trades = { day = 0, count = 0 }, bestIncome = 0, lastOnlineAt = 0, offlinePending = 0, playerTotalXp = 0,
			rewardRevision = 0, missions = {}, retiredResearch = {}, starters = { choices = {}, capsulesGranted = false },
			commerce = { revision = 0, receipts = {} }, inventory = { version = 1, items = {}, cosmetics = {} } }
	end
	local T0 = 7200 * 250000 + 10

	-- FIXTURE quest world
	local function quests()
		local w = { near = true, battle = false, busy = false, ready = true, n = 0, xpFails = false }
		w.data = { a = profile(), b = profile() }
		w.enc = Encounters.new({ now = function() return T0 end, newId = function() w.n += 1 return "enc" .. w.n end })
		w.deps = {
			isReady = function() return w.ready end, isBusy = function() return w.busy end, inBattle = function() return w.battle end,
			nearNpc = function() return w.near end, get = function(p) return w.data[p] end, now = function() return T0 end,
			addCash = function(p, n) w.data[p].cash = math.max(0, w.data[p].cash + n) end,
			commitXp = function(p, n) w.data[p].playerTotalXp += n return not w.xpFails end, save = function() w.saves = (w.saves or 0) + 1 end,
		}
		function w.result(spec, outcome, over)
			local r = { encounterId = spec.encounterId, questId = spec.questId, ownerUserId = spec.ownerUserId, speciesId = spec.speciesId, outcome = outcome }
			for k, v in over or {} do r[k] = v end
			return r
		end
		function w.win(p, uid, quest)
			local spec = assert(w.enc:open(uid, w.data[p], quest))
			return w.enc:resolve(w.data[p], w.result(spec, "Victory"))
		end
		function w.finish(p, uid, quest)
			State.accept(w.data[p], quest, T0)
			while State.status(w.data[p], quest) == "Active" do
				local stage = State.stage(w.data[p], quest)
				if stage.kind == "encounter" then assert(w.win(p, uid, quest))
				else for _, point in stage.points do assert(State.discover(w.data[p], quest, point, T0)) end end
			end
		end
		return w
	end

	-- QUEST STATE -----------------------------------------------------------
	test("four quests, one per biome, each with a combat encounter", function()
		eq(#Registry.order, 4)
		local biomes = {}
		for _, id in Registry.order do
			local def, fights = Registry.byId[id], 0
			assert(not biomes[def.biome]) biomes[def.biome] = true
			for _, s in def.stages do if s.kind == "encounter" then fights += 1 end end
			eq(fights, 1)
		end
	end)
	test("encounter species exist in the live species list and match the biome", function()
		local Species = require(game.ReplicatedStorage.Shared.Config.Species)
		for _, id in Registry.order do for _, s in Registry.byId[id].stages do
			if s.encounter then eq(Species[Registry.encounters[s.encounter].speciesId].biome, Registry.byId[id].biome) end
		end end
	end)
	test("no quest creature is capturable", function()
		for _, e in Registry.encounters do eq(e.allowCapture, false) end
	end)
	test("accept once only", function()
		local d = profile()
		eq(State.status(d, "MissingCatch"), "NotAccepted")
		eq(State.accept(d, "MissingCatch", T0), true)
		eq(select(2, State.accept(d, "MissingCatch", T0)), "AlreadyAccepted")
		eq(select(2, State.accept(d, "Nope", T0)), "UnknownQuest")
	end)
	test("trail must be followed in order, duplicates ignored", function()
		local d = profile() State.accept(d, "LastDrop", T0)
		eq(select(2, State.discover(d, "LastDrop", "Canteen", T0)), "OutOfOrder")
		eq(select(2, State.discover(d, "LastDrop", "AbandonedCloth", T0)), "Found")
		eq(select(2, State.discover(d, "LastDrop", "AbandonedCloth", T0)), "AlreadyFound")
		eq(select(2, State.discover(d, "LastDrop", "Relic", T0)), "WrongPoint")
	end)
	test("canteen cannot be taken before the fight", function()
		local d = profile() State.accept(d, "LastDrop", T0)
		for _, p in { "AbandonedCloth", "Footprints", "Canteen" } do State.discover(d, "LastDrop", p, T0) end
		eq(select(2, State.discover(d, "LastDrop", "Canteen", T0)), "WrongStage")
	end)
	test("all four quests complete end to end with fixture victories", function()
		local w = quests()
		for _, id in Registry.order do w.finish("a", 1, id) eq(State.status(w.data.a, id), "ReadyToClaim") end
	end)
	test("progress survives a save round trip mid-trail", function()
		local d = profile() State.accept(d, "LastDrop", T0) State.discover(d, "LastDrop", "AbandonedCloth", T0)
		d = copy(d)
		eq(select(2, State.discover(d, "LastDrop", "Footprints", T0)), "Found")
	end)
	test("a newer save version is refused, not reinterpreted", function()
		local d = profile() d.npcQuestsV2 = { version = 2, quests = {}, interiors = {} }
		assert(not pcall(State.status, d, "MissingCatch"))
	end)
	test("tracker: hidden, objective, then return to NPC; no point ids leak", function()
		local w = quests() eq(#State.current(w.data.a), 0)
		State.accept(w.data.a, "LastDrop", T0)
		local v = State.current(w.data.a)[1] eq(v.objective, "Find the missing canteen.")
		assert(not Http:JSONEncode(v):find("AbandonedCloth"))
		w.finish("a", 1, "MissingCatch") eq(State.current(w.data.a)[1].objective, "Return to the Fisherman.")
	end)

	-- ENCOUNTERS --------------------------------------------------------------
	test("defeat, escape, surrender and cancel leave the quest retryable", function()
		local w = quests() State.accept(w.data.a, "MissingCatch", T0)
		for i, o in { "Defeat", "Escape", "Surrender", "Cancelled" } do
			local spec = assert(w.enc:open(1, w.data.a, "MissingCatch"))
			eq(select(2, w.enc:resolve(w.data.a, w.result(spec, o))), "Retry")
			eq(State.status(w.data.a, "MissingCatch"), "Active") eq(State.entry(w.data.a, "MissingCatch").attempts, i)
		end
		eq((w.win("a", 1, "MissingCatch")), true)
	end)
	test("duplicate victory is ignored", function()
		local w = quests() State.accept(w.data.a, "MissingCatch", T0)
		local spec = w.enc:open(1, w.data.a, "MissingCatch") local r = w.result(spec, "Victory")
		eq((w.enc:resolve(w.data.a, r)), true)
		eq(select(2, w.enc:resolve(w.data.a, r)), "UnknownEncounter")
	end)
	test("wrong player, quest, species, id or outcome changes nothing", function()
		local w = quests() State.accept(w.data.a, "MissingCatch", T0)
		local spec = w.enc:open(1, w.data.a, "MissingCatch")
		for _, c in { { { ownerUserId = 2 }, "WrongOwner" }, { { questId = "LastDrop" }, "WrongQuest" }, { { speciesId = "SandWyrm" }, "WrongSpecies" },
			{ { encounterId = "x" }, "UnknownEncounter" }, { { outcome = "win" }, "InvalidResult" } } do
			eq(select(2, w.enc:resolve(w.data.a, w.result(spec, "Victory", c[1]))), c[2])
			eq(State.status(w.data.a, "MissingCatch"), "Active") eq(w.enc:active(1), spec)
		end
	end)
	test("a capture result never progresses the quest", function()
		local w = quests() State.accept(w.data.a, "MissingCatch", T0)
		eq(select(2, w.enc:resolve(w.data.a, w.result(w.enc:open(1, w.data.a, "MissingCatch"), "Captured"))), "CaptureNotAllowed")
		eq(State.status(w.data.a, "MissingCatch"), "Active")
	end)
	test("one live encounter per player; none before accepting or on a trail stage", function()
		local w = quests() eq(select(2, w.enc:open(1, w.data.a, "MissingCatch")), "NotActive")
		State.accept(w.data.a, "LastDrop", T0) eq(select(2, w.enc:open(1, w.data.a, "LastDrop")), "WrongStage")
		State.accept(w.data.a, "MissingCatch", T0) w.enc:open(1, w.data.a, "MissingCatch")
		eq(select(2, w.enc:open(1, w.data.a, "MissingCatch")), "AlreadyOpen")
	end)
	test("two players: independent encounters and progress", function()
		local w = quests() State.accept(w.data.a, "MissingCatch", T0) State.accept(w.data.b, "MissingCatch", T0)
		local sa, sb = w.enc:open(1, w.data.a, "MissingCatch"), w.enc:open(2, w.data.b, "MissingCatch")
		w.enc:resolve(w.data.a, w.result(sa, "Victory"))
		eq(State.status(w.data.b, "MissingCatch"), "Active") eq(w.enc:active(2), sb)
	end)
	test("leaving cancels the encounter, late result is ignored, retry works", function()
		local w = quests() State.accept(w.data.a, "FrozenTrial", T0) local spec = w.enc:open(1, w.data.a, "FrozenTrial")
		eq(w.enc:cancel(1), true) eq(select(2, w.enc:resolve(w.data.a, w.result(spec, "Victory"))), "UnknownEncounter")
		eq((w.win("a", 1, "FrozenTrial")), true)
	end)

	-- FROZEN TRIAL against the REAL WildEncounter ------------------------------
	local Wild = require(Server.Combat.WildEncounter)
	local function trial(user)
		local w = quests() State.accept(w.data.a, "FrozenTrial", T0)
		local spec = w.enc:open(user, w.data.a, "FrozenTrial")
		local enc = Wild.open("p18-" .. user, user, { { id = "pet" .. user, speciesId = "SpiritWolf", level = 10 } },
			{ id = "valk" .. user, speciesId = spec.speciesId, level = spec.level, state = "Wild", questTarget = user }, 0, 30, function() return 0.5 end)
		assert(enc, "encounter did not open")
		return spec, enc
	end
	test("real engine: Frozen Trial blocks a usable item and a capsule, consuming nothing", function()
		local Bag, Fx = require(Server.Combat.ItemBag), require(Server.Combat.Effects)
		-- control = same fight without the policy: the item MUST work, or this test proves nothing
		local function attempt(user, withPolicy)
			local spec, enc = trial(user)
			local d = profile() d.inventory.items.AttackBoost = 2
			enc.hooks.bag = Bag.new(user, "wild", function() return d end)
			if withPolicy then enc.hooks.validate = Policy.validator(spec) end
			local captures = 0
			local function send(extra)
				extra.session, extra.turn = enc.session.id, enc.session.turn
				return Wild.submit(enc, user, extra, 1, function() return true end, function() captures += 1 return true end)
			end
			local item = send({ kind = "item", itemId = "AttackBoost", index = 1, targetId = "pet" .. user }) ~= nil
			local capsule = if withPolicy then send({ kind = "capsule", capsuleId = "Ultra", targetId = "valk" .. user }) ~= nil else nil
			local ran = if withPolicy then send({ kind = "run" }) ~= nil else nil
			Wild.close(enc, "ran")
			return item, capsule, ran, d.inventory.items.AttackBoost, captures
		end
		local item, _, _, left = attempt(910011, false) eq(item, true) eq(left, 1)
		local item2, capsule, ran, left2, captures = attempt(910012, true)
		eq(item2, false) eq(left2, 2) eq(capsule, false) eq(captures, 0) eq(ran, true)
	end)
	test("real engine: ordinary quest fight allows items policy but not capture", function()
		local w = quests() State.accept(w.data.a, "MissingCatch", T0)
		local v = Policy.validator(w.enc:open(1, w.data.a, "MissingCatch"))
		eq(v(1, { kind = "item" }), true) eq(v(1, { kind = "capsule" }), false) eq(v(1, { kind = "move" }), true) eq(v(2, { kind = "move" }), false)
	end)
	test("real engine: existing Effects can apply a guaranteed starting Freeze", function()
		local _, enc = trial(910002)
		local Effects, Combat = require(Server.Combat.Effects), require(Server.Combat.Combat)
		Effects.apply(enc.player.team[1], { kind = "status", status = "Freeze", turns = 1, chance = 100 }, function() return 1 end, {})
		eq(Effects.blocked(enc.player.team[1]), "Freeze")
		table.insert(lines, "INFO prompt with a frozen opener = " .. tostring(Combat.prompt(enc.player)))
		local out = Wild.submit(enc, 910002, { session = enc.session.id, turn = enc.session.turn, kind = "pass" }, 1, function() return false end, function() return false end)
		table.insert(lines, "INFO 'pass' accepted while frozen at the opening = " .. tostring(out ~= nil))
		Wild.close(enc, "ran")
	end)
	test("sessions: a quiet visit stays open, only half an hour without a request ends it; every closing is explained", function()
		local clock, near, closed = 0, true, {}
		local s = Sessions.new({ now = function() return clock end, newId = function() return tostring(clock) .. #closed end, reachable = function() return near end,
			onClosed = function(_, _, why) table.insert(closed, why) end, detail = function() return "distance 9" end })
		local a = s:open("p", "Shop", "Mori", 10)
		for _ = 1, 20 do clock += 100 s:sweep() if clock % 1000 == 0 then assert(s:check("p", a.id, "Shop")) end end
		eq(#closed, 0) clock += 1790 s:sweep() eq(#closed, 0) clock += 20 s:sweep() eq(closed[1], "Expired")
		eq(s.log[1].detail, "distance 9") eq(s.log[1].idle, 1810)
		s:open("p", "Shop", "Mori", 10) near = false s:sweep() eq(closed[2], "OutOfReach") near = true
		for _ = 1, 500 do local v = s:open("p", "Shop", "Mori", 10) for _ = 1, 10 do clock += 0.5 s:sweep() end eq(s.byPlayer.p, v) assert(s:close("p", "ClosedByPlayer")) end
		eq(#closed, 502) eq(#s.log, 40)
	end)
	-- QUEST FIGHTS in a copy of the live engine ---------------------------------
	local function engine()
		local folder = Server.Combat:Clone()
		return folder, require(folder.WildEncounter), require(folder.Combat), require(folder.QuestEncounter)
	end
	local function openTrial(E, Quest, id, team, roll)
		local wild = { id = id .. "w", speciesId = "Valkyra", level = 25, state = "Wild", questTarget = 1 }
		Quest.bind(wild, { encounterId = "FrozenTrial", questId = "FrozenTrial", userId = 1, targetId = wild.id, speciesId = "Valkyra", level = 25, startingStatuses = { Freeze = 1 }, allowBag = false, allowCapture = false, allowRetry = true })
		return assert(E.open(id, 1, team, wild, 0, 60, roll or function() return 0.5 end))
	end
	test("Freeze at the start: one lost turn, a reply, then the player chooses; never again after a switch", function()
		local folder, E, C, Quest = engine()
		local team = { { id = "f1", speciesId = "Spoutle", level = 25 }, { id = "f2", speciesId = "SnowHorn", level = 25 } }
		local enc = openTrial(E, Quest, "fz1", team)
		eq(C.prompt(enc.player), "skip")
		local events, result = E.opening(enc, 1)
		local kinds = {} for _, e in events do table.insert(kinds, e.kind) end
		assert(table.find(kinds, "skip") and table.find(kinds, "expire") and table.find(kinds, "ability"), table.concat(kinds, ","))
		eq(result, nil) eq(C.prompt(enc.player), "act") eq(enc.session.phase, "SelectingAction") eq(enc.session.turn, 2) eq(enc.completedRounds, 1)
		eq(E.opening(enc, 2), nil) eq(C.prompt(enc.player), "act") -- once
		local function send(a) a.session, a.turn = enc.session.id, enc.session.turn return E.submit(enc, 1, a, enc.last + 2, function() return true end, function() return true end) end
		for _, kind in { "capsule", "item" } do local out = send({ kind = kind, capsuleId = "Basic", itemId = "SmallPotion", index = 1, targetId = "f1" }) eq(enc.session.turn, 2) eq(enc.result, nil) end -- refused, no turn lost
		assert(send({ kind = "switch", index = 2 })) for _, e in enc.player.team[2].effects do assert(e.id ~= "Freeze", "frozen again") end
		assert(send({ kind = "run" })) eq(enc.result, "ran") E.close(enc, "ran") folder:Destroy()
	end)
	test("Freeze at the start: 400 random fights all reach an end, with one, two or three pets", function()
		local folder, E, C, Quest = engine() local AI = require(folder.WildAI) local rng = Random.new(5) local ends = {}
		for n = 1, 400 do
			local team = {} for i = 1, n % 3 + 1 do team[i] = { id = `r{n}p{i}`, speciesId = ({ "Spoutle", "SnowHorn", "NightCrow" })[i], level = rng:NextInteger(1, 30) } end
			local function roll() return rng:NextNumber() end
			local enc = openTrial(E, Quest, "r" .. n, team, roll) local _, result = E.opening(enc, 1) local steps = 0
			while not result do
				steps += 1 assert(steps < 400, "endless fight") assert(C.prompt(enc.player) ~= "skip", "stuck: the player is asked but may do nothing")
				local a = AI.choose(enc.player, enc.wild, roll) a.session, a.turn = enc.session.id, enc.session.turn
				local out out, result = E.submit(enc, 1, a, enc.last + 2, function() return false end, function() return false end) assert(out, "refused " .. a.kind)
			end
			assert(result == "won" or result == "lost", result) ends[result] = (ends[result] or 0) + 1 E.close(enc, result)
		end
		assert((ends.won or 0) > 20 and (ends.lost or 0) > 20, "one-sided sample") folder:Destroy()
	end)
	test("the live battle scripts still offer what the quests need", function()
		local QB = require(Server.Combat.QuestBattle) eq(type(QB.new), "function")
		local source = Server.Services.BattleService.Source
		for _, need in { "BattleService.BindQuestTarget", "BattleService.QuestFinished", "function BattleService.IsBattling" } do assert(source:find(need, 1, true), need) end
	end)
	test("bag view: visible, greyed, locked, exact tooltip", function()
		local w = quests() State.accept(w.data.a, "FrozenTrial", T0)
		local v = Policy.bagView(w.enc:open(1, w.data.a, "FrozenTrial"))
		eq(v.visible, true) eq(v.enabled, false) eq(v.locked, true) eq(v.tooltip, "Items are not allowed during the Frozen Trial.")
	end)

	-- REWARDS -------------------------------------------------------------------
	test("claim pays cash, xp, one biome capsule and opens only that interior", function()
		for _, id in Registry.order do
			local w, def = quests(), Registry.byId[id] w.finish("a", 1, id)
			local r = Rewards.claim(w.deps, "a", id) eq(r.code, "Claimed")
			eq(w.data.a.cash, 100000 + def.reward.cash) eq(w.data.a.playerTotalXp, def.reward.playerXp)
			eq(Stock.count(w.data.a, "Capsule", def.reward.capsule), 1)
			for name in Registry.byInterior do eq(State.interiorUnlocked(w.data.a, name), name == def.interior) end
			eq(Rewards.claim(w.deps, "a", id).code, "AlreadyClaimed") eq(Stock.count(w.data.a, "Capsule", def.reward.capsule), 1)
		end
	end)
	test("claim still refused after reconnect", function()
		local w = quests() w.finish("a", 1, "MissingCatch") Rewards.claim(w.deps, "a", "MissingCatch")
		w.data.a = copy(w.data.a) eq(Rewards.claim(w.deps, "a", "MissingCatch").code, "AlreadyClaimed")
	end)
	test("claim context checks", function()
		local w = quests() State.accept(w.data.a, "MissingCatch", T0) eq(Rewards.claim(w.deps, "a", "MissingCatch").code, "NotCompleted")
		eq(Rewards.claim(w.deps, "a", 5).code, "UnknownQuest") w.finish("a", 1, "MissingCatch")
		w.near = false eq(Rewards.claim(w.deps, "a", "MissingCatch").code, "TooFar") w.near = true
		w.battle = true eq(Rewards.claim(w.deps, "a", "MissingCatch").code, "InBattle") w.battle = false
		w.busy = true eq(Rewards.claim(w.deps, "a", "MissingCatch").code, "Busy") w.busy = false
		w.ready = false eq(Rewards.claim(w.deps, "a", "MissingCatch").code, "ProfileNotReady") w.ready = true
		eq(Rewards.claim(w.deps, "b", "MissingCatch").code, "NotCompleted") eq(w.data.a.cash, 100000)
	end)
	test("old story gift and quest capsule are never both granted", function()
		local w = quests() w.data.a.fisherman = { natureTold = true } w.data.a.capsuleStock = { LeafCapsule = 1 }
		w.finish("a", 1, "MissingCatch") local r = Rewards.claim(w.deps, "a", "MissingCatch")
		eq(r.ok, true) eq(r.capsule, nil) eq(w.data.a.capsuleStock.LeafCapsule, 1)
		local w2 = quests() w2.finish("a", 1, "MissingCatch") Rewards.claim(w2.deps, "a", "MissingCatch")
		eq(w2.data.a.fisherman.natureTold, true) -- legacy storyEnd now takes its "again" branch
	end)
	test("failure inside the claim rolls everything back and can be claimed later", function()
		local w = quests() w.finish("a", 1, "RoyalRelic") w.xpFails = true
		eq(Rewards.claim(w.deps, "a", "RoyalRelic").code, "Failed")
		eq(w.data.a.cash, 100000) eq(w.data.a.playerTotalXp, 0) eq(Stock.count(w.data.a, "Capsule", "Royal"), 0)
		eq(State.interiorUnlocked(w.data.a, "Castle"), false) eq(w.data.a.oldMan, nil)
		w.xpFails = false eq(Rewards.claim(w.deps, "a", "RoyalRelic").code, "Claimed")
	end)
	test("full capsule stack keeps the reward waiting", function()
		local w = quests() w.data.a.capsuleStock = { LeafCapsule = 9999 } w.finish("a", 1, "MissingCatch")
		eq(Rewards.claim(w.deps, "a", "MissingCatch").code, "CapsuleStackFull") eq(State.status(w.data.a, "MissingCatch"), "ReadyToClaim")
		eq(State.status(w.data.a, "MissingCatch", true), "ObjectiveCompleted")
		w.data.a.capsuleStock.LeafCapsule = 5 eq(Rewards.claim(w.deps, "a", "MissingCatch").ok, true)
	end)

	-- MIGRATION -------------------------------------------------------------------
	local approved = Migration.policy local unapproved = table.clone(approved) unapproved.approved = false
	test("unapproved migration policy cannot be applied", function()
		local d = profile() assert(not pcall(Migration.apply, d, unapproved, T0)) eq(d.npcQuestsV2, nil)
	end)
	test("migration matrix keeps cash, capsules and legacy data", function()
		local d = profile()
		d.npcQuests = { Thirsty = { state = "active", progress = 0 }, IceFisher = { state = "active", progress = 1 }, OldMan = { state = "done", progress = 1 } }
		d.oldMan = { royalTold = true } d.npcMet = { Fisher = true } d.capsuleStock = { RoyalCapsule = 3 }
		local legacy = Http:JSONEncode(d.npcQuests)
		eq(Migration.apply(d, approved, T0), true)
		eq(State.status(d, "MissingCatch"), "NotAccepted") eq(State.interiorUnlocked(d, "Cabin"), true)
		eq(State.status(d, "LastDrop"), "Active") eq(State.status(d, "FrozenTrial"), "ReadyToClaim") eq(State.status(d, "RoyalRelic"), "Claimed")
		eq(d.cash, 100000) eq(d.capsuleStock.RoyalCapsule, 3) eq(Http:JSONEncode(d.npcQuests), legacy)
		eq(Migration.apply(d, approved, T0), false)
	end)
	test("claimed old quests stay claimed: never Cash or XP again, only a missing story capsule, once", function()
		for _, id in Registry.order do for _, told in { true, false } do
			local w, def = quests(), Registry.byId[id] local d = w.data.a
			d.npcQuests = { [def.legacyKey] = { state = "done", progress = 1, claimedAt = 5 } } if told then d[def.giftKey] = { [def.giftField] = true } end
			eq(Migration.run(d, approved, T0), "Migrated") eq(State.status(d, id), "Claimed") eq(State.interiorUnlocked(d, def.interior), true)
			eq(Rewards.claim(w.deps, "a", id).code, "AlreadyClaimed")
			w.busy = true eq(Rewards.collectOwed(w.deps, "a", id), if told then "Nothing" else "Busy") w.busy = false
			w.data.a = copy(d) d = w.data.a eq(Rewards.collectOwed(w.deps, "a", id), if told then "Nothing" else "Granted") eq(Rewards.collectOwed(w.deps, "a", id), "Nothing")
			eq(Stock.count(d, "Capsule", def.reward.capsule), if told then 0 else 1) eq(d.cash, 100000) eq(d.playerTotalXp, 0) eq(d[def.giftKey][def.giftField], true)
		end end
	end)
	test("owned capsules do not decide anything: only the saved flag does", function()
		local w = quests() local d = w.data.a d.npcQuests = { Fisher = { state = "done", progress = 1 } } d.capsuleStock = { LeafCapsule = 7 }
		Migration.run(d, approved, T0) eq(Rewards.collectOwed(w.deps, "a", "MissingCatch"), "Granted") eq(d.capsuleStock.LeafCapsule, 8)
		d.capsuleStock.LeafCapsule = 0 eq(Rewards.collectOwed(w.deps, "a", "MissingCatch"), "Nothing") eq(d.capsuleStock.LeafCapsule, 0)
	end)
	test("a story capsule is owed only when the migration marked it", function()
		local w = quests() local d = w.data.a d.npcQuests = { Fisher = { state = "done" }, Thirsty = { state = "done" } } d.thirstyMan = { desertTold = true } Migration.run(d, approved, T0)
		eq(d.npcQuestsV2.quests.MissingCatch.owedCapsule, true) eq(d.npcQuestsV2.quests.LastDrop.owedCapsule, nil)
		d.npcQuestsV2.quests.MissingCatch.owedCapsule = nil eq(Rewards.collectOwed(w.deps, "a", "MissingCatch"), "Nothing") eq(Stock.count(d, "Capsule", "Forest"), 0)
	end)
	test("a full stack keeps an owed story capsule waiting", function()
		local w = quests() local d = w.data.a d.npcQuests = { Fisher = { state = "done", progress = 1 } } d.capsuleStock = { LeafCapsule = 9999 } Migration.run(d, approved, T0)
		eq(Rewards.collectOwed(w.deps, "a", "MissingCatch"), "CapsuleStackFull") d.capsuleStock.LeafCapsule = 1 eq(Rewards.collectOwed(w.deps, "a", "MissingCatch"), "Granted")
	end)
	test("completed but unclaimed: pays what is outstanding, less what the flags show was given", function()
		local w = quests() local d = w.data.a d.npcQuests = { Fisher = { state = "active", progress = 1 }, Thirsty = { state = "active", progress = 1 } } d.thirstyMan = { desertTold = true }
		Migration.run(d, approved, T0) local r = Rewards.claim(w.deps, "a", "MissingCatch") eq(r.cash, 2500) eq(r.playerXp, 250) eq(r.capsule, "Forest")
		r = Rewards.claim(w.deps, "a", "LastDrop") eq(r.cash, 10000) eq(r.capsule, nil) eq(Stock.count(d, "Capsule", "Desert"), 0)
		-- the old scripts ran again after the migration and paid the old reward
		local w2 = quests() d = w2.data.a d.npcQuests = { OldMan = { state = "active", progress = 1 } } Migration.run(d, approved, T0) d.npcQuests.OldMan.state = "done"
		r = Rewards.claim(w2.deps, "a", "RoyalRelic") eq(r.ok, true) eq(r.cash, 0) eq(r.playerXp, 0) eq(r.capsule, "Royal") eq(d.cash, 100000) eq(w2.saves, 1) eq(State.interiorUnlocked(d, "Castle"), true)
	end)
	test("ambiguous records: nothing paid, nothing removed, access kept, case written down", function()
		for _, bad in { { q = { state = "finished" } }, { q = "done" }, { q = { state = "active", progress = 1, claimedAt = 9 } }, { q = { state = "active", progress = "1" } },
			{ q = { state = "done" }, g = "yes" }, { q = { state = "done" }, g = { natureTold = 1 } } } do
			local d = profile() d.npcQuests = { Fisher = bad.q } d.fisherman = bad.g d.capsuleStock = { LeafCapsule = 2 } local before = Http:JSONEncode({ d.npcQuests, d.fisherman or 0, d.capsuleStock })
			eq(Migration.run(d, approved, T0), "Migrated") assert(type(d.npcQuestsV2.migration.review.MissingCatch) == "string") eq(State.status(d, "MissingCatch"), "NotAccepted")
			eq(State.interiorUnlocked(d, "Cabin"), true) eq(Http:JSONEncode({ d.npcQuests, d.fisherman or 0, d.capsuleStock }), before) eq(d.cash, 100000)
			eq(State.accept(d, "MissingCatch", T0), true) eq(Migration.run(copy(d), approved, T0), "AlreadyDone")
		end
		local d = profile() d.npcQuests = "broken" eq(Migration.run(d, approved, T0), "Migrated") local n = 0 for _ in d.npcQuestsV2.migration.review do n += 1 end eq(n, 4) eq(d.npcQuests, "broken")
	end)
	test("the old reward is never paid twice, whichever order old and new scripts ran in", function()
		local function finish(d) d.npcQuestsV2.quests.RoyalRelic.state = "ObjectiveCompleted" end
		-- migrated as a new player, then Phase 18 off (old quest played and paid), then on again
		local w = quests() local d = w.data.a eq(Migration.run(d, approved, T0), "Migrated")
		d.npcQuests = { OldMan = { state = "done", progress = 1 } }
		eq(Migration.run(d, approved, T0 + 9), "AlreadyDone") eq(State.accept(d, "RoyalRelic", T0), true) finish(d)
		local due = Rewards.due(d, "RoyalRelic") eq(due.cash, 0) eq(due.playerXp, 0) eq(due.capsule, "Royal")
		-- new quest started before the migration ran: progress kept, old payment respected
		w = quests() d = w.data.a d.npcQuests = { OldMan = { state = "done", progress = 1 } } State.accept(d, "RoyalRelic", T0)
		eq(Migration.run(d, approved, T0), "Migrated") eq(State.status(d, "RoyalRelic"), "Active") finish(d) eq(Rewards.due(d, "RoyalRelic").cash, 0)
		-- unreadable old record: played and paid normally
		w = quests() d = w.data.a d.npcQuests = { OldMan = { state = "done", progress = "x" } }
		eq(Migration.run(d, approved, T0), "Migrated") State.accept(d, "RoyalRelic", T0) finish(d) assert(Rewards.due(d, "RoyalRelic").cash > 0)
	end)
	test("a damaged or newer quest save never throws, is not changed and keeps the doors", function()
		for _, bad in { { version = 1 }, { version = 1, quests = {} }, { version = 1, quests = {}, interiors = 5 }, { version = 2, quests = {}, interiors = {} }, "text" } :: { any } do
			local d = profile() d.npcMet = { Fisher = true } d.npcQuestsV2 = bad
			eq(Migration.run(d, approved, T0), "UnsupportedSave") eq(d.npcQuestsV2, bad) eq(State.supported(d), false)
			eq(Migration.canEnter(d, "Cabin"), true) eq(Migration.canEnter(d, "Igloo"), false)
		end
	end)
	test("migration is versioned: an unknown version is left alone", function()
		local d = profile() Migration.run(d, approved, T0) eq(d.npcQuestsV2.migration.version, 1) eq(d.npcQuestsV2.migration.review, nil)
		d.npcQuestsV2.migration.version = 2 eq(Migration.run(d, approved, T0), "UnsupportedSave") eq(d.npcQuestsV2.migration.version, 2)
	end)
	test("brand new player: nothing unlocked", function()
		local d = profile() Migration.apply(d, approved, T0) for name in Registry.byInterior do eq(State.interiorUnlocked(d, name), false) end
	end)

	-- ROTATION ----------------------------------------------------------------------
	local compiled = Rotation.compile(Proposal)
	test("hash is the known murmur-finalised FNV and stays inside 32 bits", function()
		for _, s in { "", "a", "rotation|1|x" } do local h = Rotation.hash(s) assert(h >= 0 and h < 2 ^ 32 and h % 1 == 0) end
		assert(Rotation.hash("a") ~= Rotation.hash("b"))
	end)
	test("two servers compile the same key and the same stock", function()
		local other = Rotation.compile(copy(Proposal)) eq(other.fingerprint, compiled.fingerprint)
		for id = 250000, 250020 do for _, m in Merchants.order do local c = Merchants.byId[m].catalogueId
			for i, p in compiled.byCatalogue[c].list do eq(Rotation.initial(other, m, other.byCatalogue[c].list[i], id), Rotation.initial(compiled, m, p, id)) end
		end end
	end)
	test("boundary: 7199 and 7200 are different rotations", function()
		eq(Rotation.idAt(7199.999), 0) eq(Rotation.idAt(7200), 1) eq(Rotation.nextRestock(0), 7200)
	end)
	test("3000 rotations: guaranteed always, quantities in range, odds close to configured", function()
		for _, m in Merchants.order do for _, p in compiled.byCatalogue[Merchants.byId[m].catalogueId].list do
			local seen, low, high = 0, false, false
			for id = 1, 3000 do local n = Rotation.initial(compiled, m, p, id)
				if n > 0 then seen += 1 assert(n >= p.minimum and n <= p.maximum) low = low or n == p.minimum high = high or n == p.maximum end end
			if p.guaranteed then eq(seen, 3000) else assert(math.abs(seen / 3000 - p.probability) < 0.04, `{m} {p.productId} {seen / 3000}`) end
			assert(low and high, "range not covered")
		end end
	end)
	test("any catalogue edit changes the rotation key", function()
		local c = copy(Proposal) c.catalogues.Woodland[1].price += 1
		assert(Rotation.key(Rotation.compile(c), 1) ~= Rotation.key(compiled, 1))
	end)
	test("invalid catalogues refuse to start", function()
		for _, edit in { { "price", 0 }, { "price", -5 }, { "currency", "Robux" }, { "probability", 2 }, { "registryId", "XmasCapsule" }, { "minimum", 9999 } } do
			local c = copy(Proposal) c.catalogues.Woodland[1][edit[1]] = edit[2] assert(not pcall(Rotation.compile, c), edit[1])
		end
	end)
	-- Transcribed from the owner's message, not from the module.
	local OFFICIAL = {
		GnomBert = "Small Potion:Guaranteed,Basic Capsule:Guaranteed,Potion:Frequent,Antidote:Frequent,Quick Capsule:Occasional,Forest Capsule:VeryRare",
		Zahir = "Potion:Guaranteed,Energy Potion:Guaranteed,Attack Boost:Frequent,Antidote:Frequent,Time Capsule:Occasional,Energy Capsule:Rare,Desert Capsule:VeryRare",
		Mori = "Potion:Guaranteed,Energy Potion:Guaranteed,Mega Potion:Occasional,Defense Boost:Frequent,Purify:Occasional,Ultra Capsule:Occasional,Last Chance Capsule:Rare,Frozen Tundra Capsule:VeryRare",
		Sebastian = "Potion:Guaranteed,Mega Potion:Frequent,Mega Energy Potion:Frequent,Attack Boost:Occasional,Defense Boost:Occasional,Purify:Occasional,Revive:Rare,Critical Capsule:Rare,Combo Capsule:Rare,Master Capsule:ExtremelyRare,Royal Capsule:VeryRare",
	}
	test("official catalogues: exact products, order and availability, 32 in total", function()
		local total = 0
		for m, want in OFFICIAL do local out = {}
			for i, p in compiled.byCatalogue[Merchants.byId[m].catalogueId].list do eq(p.displayOrder, i) total += 1
				table.insert(out, Stock.definition(p.kind, p.registryId).name .. ":" .. p.availability) end
			eq(table.concat(out, ","), want)
		end
		eq(total, 32) local v = Proposal.availability
		assert(v.Guaranteed == 1 and v.Frequent > v.Occasional and v.Occasional > v.Rare and v.Rare > v.VeryRare and v.VeryRare > v.ExtremelyRare and v.ExtremelyRare > 0)
	end)

	-- SHOP ----------------------------------------------------------------------------
	-- FIXTURE catalogue: deterministic stock so results do not depend on luck.
	local function row(kind, id, price, prob, amount, confirm, order)
		return { productId = kind .. "." .. id, kind = kind, registryId = id, price = price, currency = "Cash", probability = prob, minimum = amount, maximum = amount,
			guaranteed = prob >= 1, requiresConfirmation = confirm, displayOrder = order, assetReference = id }
	end
	local fixture = { version = 1, approved = false, catalogues = {
		Woodland = { row("BattleItem", "Potion", 90, 1, 3, false, 1), row("Capsule", "Basic", 50, 1, 9, false, 2), row("Capsule", "Forest", 400, 1, 2, true, 3), row("BattleItem", "Revive", 380, 0, 1, false, 4) },
		Oasis = { row("BattleItem", "Purify", 160, 1, 2, false, 1) }, Frostbound = { row("BattleItem", "Potion", 90, 1, 3, false, 1) }, Royal = { row("BattleItem", "Potion", 90, 1, 3, false, 1) } } }
	local function shop(data, config)
		local w = { t = T0, c = 0, near = true, busy = false, ready = true, slots = 10, saves = 0, accepted = 0, closed = {}, n = 0, data = data or { a = profile(), b = profile() } }
		local function id() w.n += 1 return "id" .. w.n end
		w.sessions = Sessions.new({ now = function() return w.c end, newId = id, reachable = function() return w.near end,
			onClosed = function(p, _, reason) table.insert(w.closed, p .. ":" .. reason) end })
		w.deps = { now = function() return w.t end, clock = function() return w.c end, newId = id, isReady = function() return w.ready end, isBusy = function() return w.busy end,
			get = function(p) return w.data[p] end, freeSlots = function() return w.slots end,
			trySpend = function(p, n) if w.data[p].cash < n then return false end w.data[p].cash -= n return true end,
			refund = function(p, n) w.data[p].cash += n end, save = function() w.saves += 1 if w.saveFails then error("store down") end end,
			accepted = function() w.accepted += 1 end }
		w.shop = Shop.new(w.deps, w.sessions, Rotation.compile(config or fixture))
		function w.enter(p, m) w[p] = assert(w.shop:open(p, m or "GnomBert")) return w.shop:view(p, w[p].id) end
		function w.req(p, product, over)
			w.n += 1
			local r = { sessionId = w[p].id, productId = product, rotationKey = w.shop:restock().rotationKey, requestId = "req" .. w.n }
			for k, v in over or {} do r[k] = v end return r
		end
		function w.buy(p, product, over) w.c += 1 return w.shop:buy(p, w.req(p, product, over)) end
		return w
	end
	test("purchase moves cash, item, stock and receipt together", function()
		local w = shop() w.enter("a") local r = w.buy("a", "BattleItem.Potion")
		eq(r.code, "Purchased") eq(r.stock, 2) eq(w.data.a.cash, 99910) eq(w.data.a.inventory.items.Potion, 1) eq(w.saves, 1) eq(w.accepted, 1)
		eq(r.thanks, Merchants.byId.GnomBert.thanks)
	end)
	test("basic capsule uses the legacy counter, others the live storage key", function()
		local w = shop() w.enter("a") w.buy("a", "Capsule.Basic") eq(w.data.a.capsules, 1)
		local c = w.buy("a", "Capsule.Forest") eq(c.code, "ConfirmationRequired") eq(c.price, 400)
		eq(w.buy("a", "Capsule.Forest", { confirmation = c.confirmation }).ok, true) eq(w.data.a.capsuleStock.LeafCapsule, 1)
	end)
	test("three states; sold out and unavailable stay listed and cannot be bought", function()
		local w = shop() w.enter("a") for _ = 1, 3 do eq(w.buy("a", "BattleItem.Potion").ok, true) end
		eq(w.buy("a", "BattleItem.Potion").code, "SOLD_OUT") eq(w.buy("a", "BattleItem.Revive").code, "UNAVAILABLE")
		local v = w.shop:view("a", w.a.id) eq(#v.products, 4) eq(v.products[1].status, "SOLD_OUT") eq(v.products[2].status, "AVAILABLE") eq(v.products[4].status, "UNAVAILABLE")
		eq(w.data.a.cash, 100000 - 270)
	end)
	test("stock is individual: buying out does not touch another player", function()
		local w = shop() w.enter("a") w.enter("b") for _ = 1, 3 do w.buy("a", "BattleItem.Potion") end
		eq(w.shop:view("b", w.b.id).products[1].stock, 3)
	end)
	test("reopen, rejoin and server hop do not reset stock", function()
		local w = shop() w.enter("a") w.buy("a", "BattleItem.Potion") eq(w.enter("a").products[1].stock, 2)
		local other = shop({ a = copy(w.data.a) }) eq(other.enter("a").products[1].stock, 2)
	end)
	test("duplicate request id is paid once, even after sell-out, session close or restock", function()
		local w = shop() w.enter("a") w.c += 1 local r = w.req("a", "BattleItem.Potion")
		eq(w.shop:buy("a", r).duplicate, false) eq(w.shop:buy("a", r).duplicate, true)
		w.sessions:close("a", "x") w.t += 7200 w.c += 5 eq(w.shop:buy("a", r).duplicate, true)
		eq(w.data.a.inventory.items.Potion, 1) eq(w.data.a.cash, 99910) eq(w.accepted, 1)
	end)
	test("a receipt id cannot be reused for another product", function()
		local w = shop() w.enter("a") w.buy("a", "BattleItem.Potion", { requestId = "same" }) eq(w.buy("a", "Capsule.Basic", { requestId = "same" }).code, "InvalidRequest")
	end)
	test("restock boundary: stale key refused, new rotation restores stock, ledger stays small", function()
		local w = shop() w.enter("a") w.buy("a", "BattleItem.Potion") local stale = w.shop:restock().rotationKey
		w.t = Rotation.nextRestock(Rotation.idAt(T0)) eq(w.buy("a", "BattleItem.Potion", { rotationKey = stale }).code, "RotationChanged") eq(w.data.a.cash, 99910)
		eq(w.shop:view("a", w.a.id).products[1].stock, 3) eq(w.buy("a", "BattleItem.Potion").ok, true)
		eq(w.data.a.npcShop.bought.GnomBert["BattleItem.Potion"], 1)
	end)
	test("ledger is bounded over 200 rotations", function()
		local w = shop() for _ = 1, 200 do w.t += 7200 w.c = 0 w.shop:forget("a") w.enter("a") eq(w.buy("a", "Capsule.Basic").ok, true) end
		eq(#w.data.a.npcShop.receipts, Ledger.MAX_RECEIPTS) assert(#Http:JSONEncode(w.data.a.npcShop) < 4000)
	end)
	test("another biome's product, unknown product and forged fields are refused", function()
		local w = shop() w.enter("a") eq(w.buy("a", "BattleItem.Purify").code, "InvalidProduct") eq(w.buy("a", "Capsule.Master").code, "InvalidProduct")
		for _, bad in { { price = "1" }, { quantity = "5" }, { productId = 7 }, { requestId = string.rep("x", 65) }, { merchantId = "Zahir" } } do eq(w.buy("a", "BattleItem.Potion", bad).code, "InvalidRequest") end
		eq(w.shop:buy("a", "x").code, "InvalidRequest") eq(w.shop:buy("a", nil).code, "InvalidRequest") eq(w.data.a.cash, 100000)
	end)
	test("insufficient cash, full inventory, full stack, busy, not ready", function()
		local w = shop() w.enter("a") w.data.a.cash = 89 eq(w.buy("a", "BattleItem.Potion").code, "InsufficientCash") eq(w.data.a.cash, 89) w.data.a.cash = 1000
		w.slots = 0 eq(w.buy("a", "BattleItem.Potion").code, "InventoryFull") w.data.a.inventory.items.Potion = 1 eq(w.buy("a", "BattleItem.Potion").ok, true)
		w.data.a.inventory.items.Potion = 9999 eq(w.buy("a", "BattleItem.Potion").code, "StackFull") w.data.a.inventory.items.Potion = 1
		w.busy = true eq(w.buy("a", "BattleItem.Potion").code, "Busy") w.busy = false w.ready = false eq(w.buy("a", "BattleItem.Potion").code, "ProfileNotReady")
	end)
	test("confirmation: single use, product bound, session bound, expires, dies with the rotation", function()
		local w = shop() w.enter("a") local function token() return w.buy("a", "Capsule.Forest").confirmation end
		eq(w.buy("a", "Capsule.Forest", { confirmation = "made-up" }).code, "StaleConfirmation")
		local t = token() w.c += 25 eq(w.buy("a", "Capsule.Forest", { confirmation = t }).code, "StaleConfirmation")
		t = token() w.enter("a") eq(w.buy("a", "Capsule.Forest", { confirmation = t }).code, "StaleConfirmation")
		t = token() w.t += 7200 eq(w.buy("a", "Capsule.Forest", { confirmation = t }).code, "StaleConfirmation")
		t = token() eq(w.buy("a", "Capsule.Forest", { confirmation = t }).ok, true) eq(w.buy("a", "Capsule.Forest", { confirmation = t }).code, "StaleConfirmation")
		eq(w.data.a.cash, 99600)
	end)
	test("rate limit", function()
		local w = shop() w.enter("a") local codes = {} for _ = 1, 8 do codes[w.shop:buy("a", w.req("a", "Capsule.Basic")).code] = true end eq(codes.RateLimited, true)
	end)
	test("mutation failure refunds everything", function()
		local w = shop() w.enter("a") w.data.a.inventory.items = nil
		local spend = w.deps.trySpend w.deps.trySpend = function(p, n) local ok = spend(p, n) return ok end
		eq(w.buy("a", "BattleItem.Potion").code, "Failed") eq(w.data.a.cash, 100000) eq(w.data.a.npcShop, nil) eq(w.accepted, 0)
	end)
	test("save outage keeps the purchase in the live profile, once", function()
		local w = shop() w.saveFails = true w.enter("a") eq(w.buy("a", "BattleItem.Potion").ok, true) eq(w.data.a.inventory.items.Potion, 1) eq(w.data.a.cash, 99910)
	end)
	test("older server refuses profiles from a newer rotation or catalogue", function()
		local w = shop() w.enter("a") w.buy("a", "BattleItem.Potion") w.data.a.npcShop.rotation += 1 eq(w.buy("a", "BattleItem.Potion").code, "ServerBehind")
		w.data.a.npcShop.rotation -= 1 w.data.a.npcShop.catalogueVersion = 2 eq(w.buy("a", "BattleItem.Potion").code, "ServerOutdated")
	end)
	test("catalogue update inside a rotation keeps purchases", function()
		local w = shop() w.enter("a") for _ = 1, 3 do w.buy("a", "BattleItem.Potion") end
		local c = copy(fixture) c.version = 2 local n = shop({ a = w.data.a }, c) eq(n.enter("a").products[1].status, "SOLD_OUT")
	end)

	-- SESSIONS -------------------------------------------------------------------------
	test("walking away closes the session on the sweep and blocks buying", function()
		local w = shop() w.enter("a") w.near = false w.sessions:sweep() eq(w.closed[1], "a:OutOfReach") eq(w.buy("a", "Capsule.Basic").code, "InvalidSession")
	end)
	test("sessions expire, cannot be shared or opened from afar", function()
		local w = shop() w.enter("a") w.enter("b") eq(w.buy("a", "Capsule.Basic", { sessionId = w.b.id }).code, "InvalidSession")
		w.c += 1801 eq(w.buy("a", "Capsule.Basic").code, "SessionExpired") w.near = false eq(w.shop:open("a", "GnomBert"), nil) eq(w.shop:open("a", "Bram"), nil)
	end)
	test("a dialogue session cannot buy; opening a shop replaces the dialogue", function()
		local w = shop() w.a = w.sessions:open("a", "Dialogue", "Fisherman", 16) eq(w.buy("a", "Capsule.Basic").code, "InvalidSession") w.enter("a") eq(w.closed[1], "a:Replaced")
	end)

	-- CONVERSATION and REQUESTS -----------------------------------------------------------
	local Talk, Gateway, Dialogue = require(P.QuestConversation), require(P.RequestGateway), require(P.QuestDialogue)
	-- The live NPC scripts' own text, so a renamed or missing line fails here.
	local function liveLines(compile)
		local out = {}
		for id, name in { MissingCatch = "FishermanServer", LastDrop = "ThirstyManServer", FrozenTrial = "IceFishermanServer", RoyalRelic = "OldManServer" } do
			local block = game:GetService("ServerScriptService")[name].Source:match("local LINES = (%b{})")
			out[id] = Talk.merge(compile("return " .. block)(), Dialogue[id])
		end
		return out
	end
	local function talk()
		local w = quests() w.c, w.events, w.near2 = 0, {}, true
		w.sessions = Sessions.new({ now = function() return w.c end, newId = function() w.n += 1 return "s" .. w.n end,
			reachable = function() return w.near and not w.battle end, onClosed = function() end })
		w.deps.event = function(_, name) table.insert(w.events, name) end
		w.deps.clock = function() return w.c end
		w.deps.nearPoint = function() return w.near2 end
		w.deps.changed = function(_, _, code) table.insert(w.events, code) end
		w.talk = Talk.new(w.deps, w.sessions, liveLines(compile))
		w.gate = Gateway.new(w.deps, w.sessions, w.talk, { buy = function() return { ok = true, code = "SHOP" } end, view = function() return nil end })
		function w.open(quest) w.page = w.talk:open("a", quest) return w.page end
		function w.pick(option) w.c += 1 w.page = w.gate:handle("a", "Choose", { sessionId = w.page.sessionId or w.last, option = option }) w.last = w.page.sessionId or w.last return w.page end
		return w
	end
	for _, id in Registry.order do
		test("conversation: full path for " .. id, function()
			local w = talk() eq(w.open(id).node, "offer") eq(w.pick("accept").node, "accepted") eq(w.pick("bye").closed, true)
			eq(w.open(id).node, "active") w.finish("a", 1, id) local cash = w.data.a.cash
			eq(w.open(id).node, "ready") eq(w.pick("claim").node, "menu") eq(w.data.a.cash, cash + Registry.byId[id].reward.cash)
			eq(w.pick("story").node, "story") for _ = 1, 7 do eq(w.pick("next").node, "story") end
			eq(w.pick("next").node, "storyEnd") eq(w.pick("menu").node, "menu") eq(w.data.a.cash, cash + Registry.byId[id].reward.cash)
			eq(table.concat(w.events, ","), "Met,Accepted,Met,Met,Claimed")
		end)
	end
	test("the story hands over an owed capsule through the real conversation", function()
		local w = talk() local d = w.data.a d.npcQuests = { Fisher = { state = "done", progress = 1 } } Migration.run(d, approved, T0)
		local page = w.talk:open("a", "MissingCatch") eq(page.node, "menu")
		page = w.talk:choose("a", page.sessionId, "story") while page.node == "story" do page = w.talk:choose("a", page.sessionId, "next") end
		eq(page.node, "storyEnd") eq(Stock.count(d, "Capsule", "Forest"), 1) eq(d.cash, 100000)
		page = w.talk:choose("a", page.sessionId, "menu") page = w.talk:choose("a", page.sessionId, "story") while page.node == "story" do page = w.talk:choose("a", page.sessionId, "next") end
		eq(Stock.count(d, "Capsule", "Forest"), 1)
	end)
	test("conversation: options that were not offered are refused", function()
		local w = talk() w.open("LastDrop")
		for _, bad in { "claim", "story", "next", "menu", "ACCEPT" } do eq(w.gate:handle("a", "Choose", { sessionId = w.page.sessionId, option = bad }).code, "InvalidOption") end
		eq(State.status(w.data.a, "LastDrop"), "NotAccepted") eq(w.gate:handle("b", "Choose", { sessionId = w.page.sessionId, option = "accept" }).code, "InvalidSession")
	end)
	test("conversation: busy save and full capsule stack keep the reward", function()
		local w = talk() w.finish("a", 1, "MissingCatch") local cash = w.data.a.cash
		w.busy = true w.open("MissingCatch") eq(w.pick("claim").node, "ready") eq(State.status(w.data.a, "MissingCatch"), "ReadyToClaim")
		w.busy = false eq(w.pick("claim").node, "menu") eq(w.data.a.cash, cash + Registry.byId.MissingCatch.reward.cash)
		local f = talk() f.finish("a", 1, "MissingCatch") Stock.add(f.data.a, "Capsule", "Forest")
		for _ = 2, Stock.maxStack do Stock.add(f.data.a, "Capsule", "Forest") end
		f.open("MissingCatch") eq(f.pick("claim").node, "ready") eq(f.pick("bye").closed, true) eq(State.status(f.data.a, "MissingCatch"), "ReadyToClaim")
	end)
	test("conversation: walking away ends it", function()
		local w = talk() w.open("RoyalRelic") w.near = false eq(w.pick("accept").code, "TooFar") eq(State.status(w.data.a, "RoyalRelic"), "NotAccepted")
	end)
	test("gateway refuses malformed requests", function()
		local w = talk() w.open("LastDrop") local id = w.page.sessionId
		for _, bad in { { "Nope", {} }, { 5, {} }, { "Choose", "x" }, { "Choose", { sessionId = id, option = {} } }, { "Choose", { sessionId = id, option = "" } },
			{ "Choose", { sessionId = id, option = string.rep("x", 65) } }, { "Choose", { sessionId = id, option = "accept", questId = "RoyalRelic" } }, { "Buy", { price = "1" } }, { "Accept", { questId = "LastDrop" } } } do
			w.c += 1 eq(w.gate:handle("a", bad[1], bad[2]).code, "InvalidRequest")
		end
		eq(State.status(w.data.a, "LastDrop"), "NotAccepted")
	end)
	test("gateway limits a flood per player and recovers", function()
		local w = talk() local refused = 0
		for _ = 1, 50 do if w.gate:handle("a", "Tracker", {}).code == "RateLimited" then refused += 1 end end
		eq(refused, 42) eq(w.gate:handle("b", "Tracker", {}).ok, true) w.c += 1 eq(w.gate:handle("a", "Tracker", {}).ok, true)
	end)
	test("gateway close needs the current session", function()
		local w = talk() w.open("LastDrop") eq(w.gate:handle("a", "Close", { sessionId = "old" }).ok, false)
		eq(w.gate:handle("a", "Close", { sessionId = w.page.sessionId }).ok, true) eq(w.gate:handle("a", "Close", { sessionId = w.page.sessionId }).ok, false)
	end)
	test("quest objects: distance, battle and order are checked", function()
		local w = talk() State.accept(w.data.a, "LastDrop", T0)
		w.near2 = false eq(select(2, w.gate:found("a", "LastDrop", "AbandonedCloth")), "TooFar") w.near2 = true
		w.battle = true eq(select(2, w.gate:found("a", "LastDrop", "AbandonedCloth")), "InBattle") w.battle = false
		eq(select(2, w.gate:found("a", "LastDrop", "Canteen")), "OutOfOrder") eq(select(2, w.gate:found("a", "LastDrop", "AbandonedCloth")), "Found")
		eq(w.gate:handle("a", "Tracker", {}).quests[1].questId, "LastDrop")
	end)

	-- CATALOGUES, PERSISTENCE, OBJECTIVES, MIGRATION (second batch) -------------------------
	local Rules, Objectives, Bridge, MerchantTalk = require(P.CatalogueRules), require(P.QuestObjectives), require(P.CombatBridge), require(P.MerchantConversation)
	test("published game: the battle adapter gets through, every other start option is ignored", function()
		local allowed, combat = require(P.Runtime).allowed, {}
		local given = { combat = combat, flags = { runtime = true }, services = {}, presentation = true, notify = print }
		local live = allowed(given, false) eq(live.combat, combat)
		for k in live do eq(k, "combat") end
		eq(allowed(given, true), given) eq(next(allowed(nil, false)), nil) eq(next(allowed(nil, true)), nil)
	end)
	test("the four catalogues follow the approved direction", function() eq(table.concat(Rules.check(Proposal), "; "), "") eq(Proposal.productsApproved, true) end)
	test("catalogue rules catch each forbidden change", function()
		local function broken(edit) local c = copy(Proposal) edit(c.catalogues) return #Rules.check(c) end
		local function row(list, id) for _, p in list do if p.registryId == id then return p end end end
		eq(broken(function(c) c.Oasis = nil end), 1)
		eq(broken(function(c) row(c.Woodland, "Quick").registryId = "Underworld" end), 1) eq(broken(function(c) row(c.Royal, "Master").registryId = "CelestialKingdom" end), 1)
		eq(broken(function(c) row(c.Woodland, "Quick").registryId = "Desert" end), 1)
		eq(broken(function(c) row(c.Royal, "Potion").guaranteed = false end), 1) eq(broken(function(c) row(c.Royal, "Potion").maximum = 9999 end), 1) eq(broken(function(c) row(c.Royal, "Potion").currency = "Robux" end), 1)
		eq(broken(function(c) row(c.Royal, "Royal").probability = 0.5 end), 1)
		eq(broken(function(c) row(c.Royal, "Master").price = row(c.Royal, "Royal").price end), 1)
	end)
	test("all 32 official products: buy to the last one, stay on the shelf, survive a rejoin and the real save check", function()
		local tried = 0
		for _, m in Merchants.order do for _, p in compiled.byCatalogue[Merchants.byId[m].catalogueId].list do
			local id = 250000 while Rotation.initial(compiled, m, p, id) == 0 do id += 1 end
			local n = Rotation.initial(compiled, m, p, id)
			local w = shop(nil, copy(Proposal)) w.t = id * 7200 + 10 w.data.a.cash = 1e6 w.enter("a", m)
			for i = 1, n do local req = w.req("a", p.productId) local r = w.shop:buy("a", req)
				eq(r.code == "ConfirmationRequired", p.requiresConfirmation) w.c += 2
				if p.requiresConfirmation then req.confirmation = r.confirmation r = w.shop:buy("a", req) end
				eq(r.code, "Purchased") eq(r.stock, n - i) w.c += 2 end
			eq(Stock.count(w.data.a, p.kind, p.registryId), n) eq(w.data.a.cash, 1e6 - n * p.price)
			w.data.a = LiveMigration.Prepare(copy(w.data.a), w.t) eq(Stock.count(w.data.a, p.kind, p.registryId), n)
			w.enter("a", m) w.enter("b", m)
			local function shown(who) local v = w.shop:view(who, w[who].id) eq(#v.products, #compiled.byCatalogue[Merchants.byId[m].catalogueId].list) return v.products[p.displayOrder] end
			eq(shown("a").productId, p.productId) eq(shown("a").stock, 0) eq(shown("b").stock, n) tried += 1
		end end
		eq(tried, 32)
	end)
	test("a damaged stock ledger refuses to sell and is left untouched", function()
		for _, edit in { function(l) l.bought = 5 end, function(l) l.bought.GnomBert = "x" end, function(l) l.bought.GnomBert = { ["Capsule.Basic"] = -3 } end,
			function(l) l.receipts = { 1 } end, function(l) l.rotation = "a" end, function(l) l.rotation = 0 / 0 end } do
			local w = shop() w.enter("a") w.buy("a", "Capsule.Basic") edit(w.data.a.npcShop) local before, cash = w.data.a.npcShop, w.data.a.cash
			assert(w.shop:view("a", w.a.id)) eq(w.buy("a", "Capsule.Basic").code, "UnsupportedSave") eq(w.data.a.npcShop, before) eq(w.data.a.cash, cash)
		end
	end)
	test("a NaN cash value never buys", function() local w = shop() w.enter("a") w.data.a.cash = 0 / 0 eq(w.buy("a", "Capsule.Basic").code, "InsufficientCash") end)
	test("purchase storm: 8000 random steps keep every invariant", function()
		local real = copy(Proposal) local w = shop(nil, real) local rng = Random.new(18) local compiled = Rotation.compile(real)
		local ids, spent, got, sold = {}, { a = 0, b = 0 }, { a = 0, b = 0 }, 0
		for id in compiled.byCatalogue.Royal.byId do table.insert(ids, id) end table.sort(ids)
		w.data.a.cash, w.data.b.cash = 1e8, 1e8 w.enter("a", "Sebastian") w.enter("b", "Sebastian") local last = {}
		for _ = 1, 8000 do
			local p = if rng:NextNumber() < 0.5 then "a" else "b"
			local dice = rng:NextNumber()
			if dice < 0.01 then w.t += 7200 elseif dice < 0.03 then w.busy = not w.busy elseif dice < 0.05 then w.data[p] = copy(w.data[p])
			elseif dice < 0.07 then w.c += 1000 w.enter(p, "Sebastian") else
				local id = ids[rng:NextInteger(1, #ids)] local old = last[p]
				local req = if old and rng:NextNumber() < 0.2 then old else w.req(p, id)
				w.c += rng:NextNumber() local r = w.shop:buy(p, req)
				if r.code == "ConfirmationRequired" then eq(r.price, compiled.byCatalogue.Royal.byId[req.productId].price) req.confirmation = r.confirmation w.c += 0.5 r = w.shop:buy(p, req) req.confirmation = nil end
				if r.ok and not r.duplicate then spent[p] += r.price got[p] += 1 sold += 1 last[p] = req assert(r.stock >= 0, "oversold") end
			end
			local l = w.data[p].npcShop
			if l then assert(#l.receipts <= 24) for m, products in l.bought do for id, n in products do
				assert(n <= Rotation.initial(compiled, m, compiled.byCatalogue.Royal.byId[id], l.rotation), "more than the stock") end end end
		end
		for _, p in { "a", "b" } do
			eq(w.data[p].cash, 1e8 - spent[p]) local n = w.data[p].capsules
			for _, t in { w.data[p].capsuleStock or {}, w.data[p].inventory.items } do for _, k in t do n += k end end eq(n, got[p])
		end
		assert(sold > 200, "storm bought too little: " .. sold)
	end)
	test("merchant greeting: browse only with a presentation, then a shop session", function()
		local w = shop() local can = false
		local m = MerchantTalk.new({ isReady = function() return true end, canBrowse = function() return can end }, w.sessions, w.shop)
		local g = Gateway.new({ clock = function() return w.c end }, w.sessions, nil, w.shop, m)
		local page = m:open("a", "Zahir") eq(#page.options, 1) eq(g:handle("a", "Choose", { sessionId = page.sessionId, option = "browse" }).code, "InvalidOption")
		can = true page = m:open("a", "GnomBert") eq(page.text, Merchants.byId.GnomBert.intro)
		local r = g:handle("a", "Choose", { sessionId = page.sessionId, option = "browse" }) eq(r.shop.merchantId, "GnomBert")
		eq(g:handle("a", "Choose", { sessionId = page.sessionId, option = "bye" }).ok, false) eq(g:handle("a", "ShopView", { sessionId = r.shop.sessionId }).ok, true)
		page = m:open("a", "Mori") eq(g:handle("a", "Choose", { sessionId = page.sessionId, option = "bye" }).closed, true) eq(m:open("a", "Bram"), nil)
	end)
	-- FIXTURE combat: `script` decides how each fight ends. The real battle system is not involved.
	local function world(script)
		local w = talk() w.pa = { UserId = 1 } w.data[w.pa] = w.data.a
		local adapter = { available = function() return w.noCombat ~= true end, start = function(_, spec, done) w.spec, w.done = spec, done return script(w, spec, done) end }
		w.obj = Objectives.new({ isReady = w.deps.isReady, inBattle = w.deps.inBattle, get = w.deps.get, nearPoint = w.deps.nearPoint, changed = w.deps.changed },
			function(p, q, i) return w.gate:found(p, q, i) end, w.enc, Bridge.wrap(adapter, w.flagOff ~= true))
		function w.go(q, i) return select(2, w.obj:interact(w.pa, q, i)) end
		return w
	end
	local function wins(w, spec, done) done(w.result(spec, "Victory")) return true end
	for _, id in Registry.order do
		test("objectives: only the next point is offered, all the way through " .. id, function()
			local w = world(wins) eq(#Objectives.targets(w.data.a), 0) State.accept(w.data.a, id, T0) local steps = 0
			while State.status(w.data.a, id) == "Active" do
				local t = Objectives.targets(w.data.a) eq(#t, 1) steps += 1 assert(steps < 10)
				for _, other in Objectives.allPoints() do if other.questId == id and other.pointId ~= t[1].pointId then assert(not w.obj:interact(w.pa, id, other.pointId), "skipped to " .. other.pointId) end end
				assert(w.obj:interact(w.pa, id, t[1].pointId))
			end
			eq(State.status(w.data.a, id), "ReadyToClaim") eq(#Objectives.targets(w.data.a), 0)
		end)
	end
	test("fights: no adapter, flag off or a crash never costs progress or an attempt", function()
		local w = world(wins) State.accept(w.data.a, "MissingCatch", T0) w.noCombat = true eq(w.go("MissingCatch", "SpiritWolfThief"), "EncounterUnavailable")
		w.obj.bridge = Bridge.wrap(nil, true) eq(w.go("MissingCatch", "SpiritWolfThief"), "EncounterUnavailable")
		w.obj.bridge = Bridge.wrap({ available = function() return true end, start = function() return true end }, false) eq(w.go("MissingCatch", "SpiritWolfThief"), "EncounterUnavailable")
		local c = world(function() error("boom") end) State.accept(c.data.a, "MissingCatch", T0) eq(c.go("MissingCatch", "SpiritWolfThief"), "EncounterFailed")
		eq(c.data.a.npcQuestsV2.quests.MissingCatch.attempts, 0) eq(c.enc:active(1), nil) eq(w.data.a.npcQuestsV2.quests.MissingCatch.attempts, 0)
	end)
	test("fights: a loss can be retried, a late or repeated result does nothing", function()
		local w = world(function() return true end) State.accept(w.data.a, "MissingCatch", T0) eq(w.go("MissingCatch", "SpiritWolfThief"), "EncounterStarted")
		eq(w.go("MissingCatch", "SpiritWolfThief"), "AlreadyOpen") local first, done = w.spec, w.done done(w.result(first, "Defeat"))
		eq(State.status(w.data.a, "MissingCatch"), "Active") done(w.result(first, "Victory")) eq(State.status(w.data.a, "MissingCatch"), "Active")
		eq(w.go("MissingCatch", "SpiritWolfThief"), "EncounterStarted") w.done(w.result(w.spec, "Victory", { ownerUserId = 2 })) eq(State.status(w.data.a, "MissingCatch"), "Active")
		w.done(w.result(w.spec, "Victory")) eq(State.status(w.data.a, "MissingCatch"), "ReadyToClaim")
	end)
	test("fights: an unusable or missing report never locks the player out", function()
		for _, bad in { { outcome = "Fled" }, "nonsense", {} } do
			local w = world(function() return true end) State.accept(w.data.a, "FrozenTrial", T0) eq(w.go("FrozenTrial", "FrozenTrial"), "EncounterStarted")
			w.done(bad) eq(State.status(w.data.a, "FrozenTrial"), "Active") eq(w.enc:active(1), nil) eq(w.go("FrozenTrial", "FrozenTrial"), "EncounterStarted")
		end
		local w = world(function() return true end) State.accept(w.data.a, "FrozenTrial", T0) local clock = T0 w.enc.deps = { now = function() return clock end, newId = w.enc.deps.newId }
		w.go("FrozenTrial", "FrozenTrial") local first, done = w.spec, w.done clock += 59 eq(w.go("FrozenTrial", "FrozenTrial"), "AlreadyOpen")
		clock += 1 eq(w.go("FrozenTrial", "FrozenTrial"), "EncounterStarted") done(w.result(first, "Victory")) eq(State.status(w.data.a, "FrozenTrial"), "Active")
		w.done(w.result(w.spec, "Escape")) eq(State.status(w.data.a, "FrozenTrial"), "Active") w.go("FrozenTrial", "FrozenTrial") w.done(w.result(w.spec, "Victory")) eq(State.status(w.data.a, "FrozenTrial"), "ReadyToClaim")
	end)
	test("fights: distance and battle state are checked, the profile leaving mid-fight is safe", function()
		local w = world(function() return true end) State.accept(w.data.a, "MissingCatch", T0) w.near2 = false eq(w.go("MissingCatch", "SpiritWolfThief"), "TooFar") w.near2 = true
		w.battle = true eq(w.go("MissingCatch", "SpiritWolfThief"), "InBattle") w.battle = false w.go("MissingCatch", "SpiritWolfThief")
		local kept = w.data.a w.data[w.pa] = nil w.done(w.result(w.spec, "Victory")) eq(State.status(kept, "MissingCatch"), "Active") eq(w.enc:active(1), nil)
	end)
	test("tracker counts clues without naming them; the Quests panel gets its old shape", function()
		local w = world(wins) State.accept(w.data.a, "LastDrop", T0) eq(w.go("LastDrop", "AbandonedCloth"), "Found")
		local v = State.current(w.data.a)[1] eq(v.progress, 1) eq(v.goal, 3) assert(not Http:JSONEncode(v):find("Footprints"))
		local p = State.panel(w.data.a) eq(p.Thirsty.stage, "active") eq(p.Thirsty.progress, 0) eq(p.Thirsty.goal, 3) eq(p.Fisher.stage, "offer")
		w.finish("b", 2, "LastDrop") eq(State.panel(w.data.b).Thirsty.stage, "ready")
	end)
	test("migration run: codes, no partial writes, doors never lock anyone out", function()
		local d = profile() d.npcMet = { Fisher = true } eq(Migration.run(d, unapproved, T0), "NotApproved") eq(d.npcQuestsV2, nil)
		eq(Migration.canEnter(d, "Cabin"), true) eq(Migration.canEnter(d, "Igloo"), false) eq(Migration.canEnter(d, "Nowhere"), false)
		eq(Migration.run(d, approved, 0 / 0), "Failed") eq(d.npcQuestsV2, nil) eq(Migration.run(d, approved, T0), "Migrated") eq(Migration.run(d, approved, T0), "AlreadyDone") eq(Migration.canEnter(d, "Cabin"), true) eq(Migration.canEnter(d, "Igloo"), false)
		local n = profile() n.npcQuestsV2 = { version = 9 } eq(Migration.run(n, approved, T0), "UnsupportedSave") eq(n.npcQuestsV2.version, 9)
		local half = profile() State.accept(half, "RoyalRelic", T0) half.npcQuests = { Fisher = { state = "active", progress = 0 } }
		local bad = table.clone(approved) bad.ActiveOld = nil setmetatable(bad, { __index = function(_, k) if k == "ActiveOld" then error("policy") end end })
		local before = half.npcQuestsV2 eq(Migration.run(half, bad, T0), "Failed") eq(half.npcQuestsV2, before) eq(before.quests.MissingCatch, nil)
		eq(Migration.run(half, approved, T0), "Migrated") eq(half.npcQuestsV2.quests.RoyalRelic.state, "Active") eq(half.npcQuestsV2.quests.MissingCatch.state, "Active")
	end)
	test("generated text matches the live lines plus the changes", function()
		local lines = liveLines(compile)
		for id, want in lines do local have = require(P.QuestLines)[id]
			for k, v in want do if k == "story" then for i, t in v do eq(have.story[i], t) end eq(#have.story, #v) else eq(have[k], v) end end
			for k in have do assert(want[k] ~= nil, "extra line " .. k) end
		end
	end)
	test("doors after migration follow the policy, not the old conversation", function()
		local strict = table.clone(approved) strict.keepInteriorAccess = false local d = profile() d.npcMet = { Fisher = true }
		eq(Migration.run(d, strict, T0), "Migrated") eq(Migration.canEnter(d, "Cabin"), false)
	end)
	test("every flag is on since the owner's approval, and with runtime off nothing starts", function()
		for name, on in require(P.Phase18Flags) do assert(on == true, name) end
		eq(require(P.Runtime).start({ flags = { runtime = false } }), nil) eq(game:GetService("ReplicatedStorage"):FindFirstChild("Phase18"), nil)
	end)
	-- Transcribed from the owner's message of 2026-12-22, not from the modules.
	test("the owner's final quest table is the one configured", function()
		local tune = require(P.QuestTuning) eq(table.concat(Registry.pending(), ","), "")
		for id, want in { SpiritWolfThief = "SpiritWolf 10", CanteenThief = "SandWyrm 20", FrozenTrial = "Valkyra 25", RelicGuardian = "PhantomSteed 30" } do local e = tune.encounters[id] eq(e.speciesId .. " " .. e.level, want) end
		for id, want in { MissingCatch = "2500 250 Forest", LastDrop = "10000 500 Desert", FrozenTrial = "25000 1000 FrozenTundra", RoyalRelic = "75000 2000 Royal" } do local r = tune.rewards[id] eq(`{r.cash} {r.playerXp} {r.capsule}`, want) end
		local freeze = tune.encounters.FrozenTrial.startingStatuses eq(#freeze, 1) eq(`{freeze[1].target} {freeze[1].status} {freeze[1].turns}`, "playerActive Freeze 1")
		eq(Registry.encounters.FrozenTrial.allowBag, false) eq(Registry.encounters.FrozenTrial.allowCapture, false) eq(Registry.encounters.FrozenTrial.allowRetry, true)
		eq(Proposal.approved, true) eq(Proposal.version, 4) eq(Proposal.confirmFrom, 2000) -- accepted 2026-12-22
	end)
	test("the real battle engine accepts every quest fight at its spec level", function()
		local top = require(game.ReplicatedStorage.Shared.Config).Progression.pet.maxLevel
		for n, id in Registry.order do
			local w = quests() State.accept(w.data.a, id, T0)
			while State.stage(w.data.a, id).kind ~= "encounter" do for _, point in State.stage(w.data.a, id).points do assert(State.discover(w.data.a, id, point, T0)) end end
			local spec = assert(w.enc:open(930000 + n, w.data.a, id)) eq(spec.level, require(P.QuestTuning).encounters[spec.definitionId].level) assert(spec.level <= top)
			local fight = Wild.open("lvl" .. n, 930000 + n, { { id = "p" .. n, speciesId = "SpiritWolf", level = 10 } }, { id = "e" .. n, speciesId = spec.speciesId, level = spec.level, state = "Wild" }, 0, 30, function() return 0.5 end)
			assert(fight, id .. " cannot open") Wild.close(fight, "ran")
		end
	end)
	test("official merchant lines and fallback messages", function()
		for id, want in { GnomBert = "Well, well! Another adventurer! Come take a look at GnomBert's finest supplies.|Hehehe! A fine choice indeed!", Zahir = "Every traveler needs supplies. Every treasure has its price.|A wise investment, traveler.",
			Mori = "The cold doesn't forgive mistakes. Make sure you're prepared.|Good choice. Stay safe out there.", Sebastian = "Welcome to the Royal Treasury. I trust you have an appreciation for quality.|An impeccable selection, naturally." } do
			eq(Merchants.byId[id].intro .. "|" .. Merchants.byId[id].thanks, want) end
		local w = shop() w.enter("a") w.data.a.cash = 0 local r = w.buy("a", "Capsule.Basic") eq(r.message, "You don't have enough Cash.") local m = Merchants.messages
		eq(m.SOLD_OUT, "This item is sold out.") eq(m.UNAVAILABLE, "This item is unavailable until a future restock.") eq(m.InventoryFull, "Your inventory is full.")
	end)
	test("every quest object has a place, and every place belongs to a quest", function()
		local at, n = require(P.QuestPlacements).at, 0 for _, p in Objectives.allPoints() do assert(at[p.questId .. "." .. p.pointId], p.pointId) n += 1 end
		local m = 0 for _ in at do m += 1 end eq(m, n) eq(n, 8)
	end)
	test("quest props: Claude 1's models stand on their spots, the prompt on the model's own Prompt point", function()
		local Placements, tag = require(P.QuestPlacements), game:GetService("CollectionService")
		eq(#tag:GetTagged("Phase18QuestPoint"), 0)
		local folder = Placements.build(Objectives.allPoints())
		local ok, why = pcall(function()
			eq(#folder:GetChildren(), 8) eq(#tag:GetTagged("Phase18QuestPoint"), 8)
			for name, want in { AbandonedCloth = 1, Canteen = 1, Relic = 1, Footprints = 7, CanteenThief = 0, SpiritWolfThief = 0, FrozenTrial = 0, RelicGuardian = 0 } do
				local n, holder = 0, folder[name] for _, c in holder:GetChildren() do if c:IsA("Model") then n += 1 end end eq(n, want)
				local prompt = holder:FindFirstChild("Prompt", true) if prompt then assert((prompt.WorldPosition - holder.Point.Position).Magnitude < 0.01, name) end
				if want > 0 then
					local ground, low = Placements.at[(if name == "Relic" then "RoyalRelic." else "LastDrop.") .. name].position.Y, math.huge
					for _, p in holder:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 1 then assert(p.Anchored and not p.CanCollide, p:GetFullName())
						local c, s = p.CFrame, p.Size low = math.min(low, p.Position.Y - (math.abs(c.XVector.Y) * s.X + math.abs(c.YVector.Y) * s.Y + math.abs(c.ZVector.Y) * s.Z) / 2) end end
					assert(math.abs(low - ground) < 0.02, name .. " floats by " .. low - ground)
				end
			end
		end)
		folder:Destroy() assert(ok, why)
	end)
	test("a picked up canteen or relic is reported to its owner, never before", function()
		local w = quests() local d = w.data.a eq(next(State.taken(d)), nil)
		State.accept(d, "LastDrop", T0) for _, p in { "AbandonedCloth", "Footprints", "Canteen" } do State.discover(d, "LastDrop", p, T0) end
		eq(State.taken(d)["LastDrop.Canteen"], nil) w.win("a", 1, "LastDrop") eq(State.taken(d)["LastDrop.Canteen"], nil)
		State.discover(d, "LastDrop", "Canteen", T0) eq(State.taken(d)["LastDrop.Canteen"], true) eq(State.taken(d)["LastDrop.Footprints"], nil)
		w.finish("a", 1, "RoyalRelic") eq(State.taken(d)["RoyalRelic.Relic"], true) eq(next(State.taken(w.data.b)), nil)
	end)
	test("every merchant has camera views, a greeting and a thank-you of its own", function()
		local Scene, Poses, seen = require(P.ShopScene), require(P.MerchantPoses), {}
		for _, id in Merchants.order do local m = Merchants.byId[id] assert(Scene.SHOTS[id].wide and Scene.SHOTS[id].close, id) local c = Poses.clips[m.mood]
			assert(c.greet.seconds <= 2.4 and c.thanks.seconds <= 2.5 and not seen[c], id) seen[c] = true for t = 0, c.thanks.seconds, 0.1 do assert(type(c.thanks.pose(t)) == "table") end end
	end)
	test("every merchant has a stance, three habits, and a head that follows the player", function()
		local Poses, seen = require(P.MerchantPoses), {}
		local function sane(p)
			for name, v in p do local n = if typeof(v) == "Vector3" then v.Magnitude else math.abs(v) assert(n == n and n <= 200, name) end
			for _, cf in Poses.solve(p, CFrame.identity, 1) do assert(cf == cf and math.abs(cf.LookVector.Magnitude - 1) < 0.01 and cf.Position.Magnitude < 1.5) end
		end
		for _, id in Merchants.order do
			local m, own = Merchants.byId[id], Poses.MERCHANTS[id]
			eq(own.near, m.near) eq(own.mood, m.mood)
			local idle = Poses.idles[m.mood]
			assert(not seen[idle] and #idle.habits == 3, id) seen[idle] = true
			local low, high = math.huge, -math.huge
			for t = 0, 30, 0.05 do local p = idle.rest(t) sane(p) local n = p.head.X + (p.bow or 0) + (p.roll or 0) low, high = math.min(low, n), math.max(high, n) end
			assert(high - low > 1, id .. " stands like a statue")
			for _, h in idle.habits do assert(h.seconds <= 3) for t = 0, h.seconds, 0.05 do sane(h.pose(t)) end end
			for _, kind in { "greet", "thanks" } do local c = Poses.clips[m.mood][kind] for t = 0, c.seconds, 0.05 do sane(c.pose(t)) end end
		end
		local yaw, pitch = Poses.aim(Vector3.new(0, 0, -10)) eq(math.abs(yaw) < 1e-6 and math.abs(pitch) < 1e-6, true)
		yaw = Poses.aim(Vector3.new(-5, 0, -5)) eq(math.round(math.deg(yaw)), 45) -- to its left
		yaw, pitch = Poses.aim(Vector3.new(-10, 90, 0)) eq(math.round(math.deg(yaw)), 70) eq(math.round(math.deg(pitch)), 30) -- never further than a neck turns
		yaw, pitch = Poses.aim(Vector3.new(0, 0, 10)) eq(yaw, 0) eq(pitch, 0) -- behind: looks ahead
		-- the feet stay where they are when the body leans
		local s = Poses.solve({ bow = 30, roll = 8 })
		eq((s.root * Vector3.new(0, -1, 0) - Vector3.new(0, -1, 0)).Magnitude < 1e-4, true)
		eq((s.root * s.rightLeg).UpVector:Dot(Vector3.yAxis) > 0.9999, true)
		local half = Poses.mix({ right = Vector3.new(10, 0, 0), bow = 4 }, {}, 0.5) eq(half.right.X, 5) eq(half.bow, 2)
	end)
	test("a quest level above the pet maximum stops loading instead of being lowered", function()
		local copyOf = P:Clone() copyOf.QuestTuning.Source = copyOf.QuestTuning.Source:gsub("level = 30", "level = 31")
		local ok, why = pcall(require, copyOf.QuestEncounters) eq(ok, false) copyOf:Destroy()
	end)
	test("physical shelves: their order is used, stock and prices stay the server's", function()
		local D = require(P.ShopDisplays)
		local himself, shelves = Instance.new("Model"), Instance.new("Model") -- the merchant carries the shop's attribute too
		himself:SetAttribute("MerchantId", "QaMerchant") himself.Parent = workspace
		eq(D.find("QaMerchant", "Nowhere"), nil)
		shelves:SetAttribute("MerchantId", "QaMerchant") Instance.new("Folder", shelves).Name = "Sections" shelves.Parent = workspace
		eq(D.find("QaMerchant", "Nowhere"), shelves) himself:Destroy() shelves:Destroy()
		local function build(list)
			local m = Instance.new("Model") for _, n in { "Sections", "Products" } do local f = Instance.new("Folder") f.Name, f.Parent = n, m end
			for i, id in list do local a, b = Instance.new("Part"), Instance.new("Model") a.Name, b.Name = "Slot" .. i, "Slot" .. i a:SetAttribute("order", i) a:SetAttribute("defaultProductId", id) b.Parent = m.Products
				local f = Instance.new("Folder") f.Parent = m.Sections a.Parent = f end
			return m
		end
		local w = shop() local view = w.enter("a")
		local names = {} for _, p in view.products do table.insert(names, p.registryId) end
		local back = {} for i = #names, 1, -1 do table.insert(back, names[i]) end
		local out, problems = D.arrange(view, build(back)) eq(#problems, 0) eq(#out.products, #names)
		for i, p in out.products do eq(p.registryId, back[i]) eq(p.displayOrder, i) eq(p.display.Name, "Slot" .. i) assert(p.displayModel) end
		local source = {} for _, p in view.products do source[p.productId] = p end
		for _, p in out.products do for _, k in { "price", "stock", "status", "owned", "requiresConfirmation" } do eq(p[k], source[p.productId][k]) end end
		eq(view.products[1].registryId, names[1]) eq(view.products[1].display, nil)
		-- wrong, double and missing displays: every product is still there exactly once
		out, problems = D.arrange(view, build({ names[2], names[2], "Royal" })) eq(#out.products, #names) eq(out.products[1].registryId, names[2]) eq(#problems, 2 + #names - 1)
		out, problems = D.arrange(view, nil) eq(#problems, 0) for i, p in out.products do eq(p.registryId, names[i]) end
	end)
	test("a registry id names one product per shop, so shelves can use it", function()
		for _, m in Merchants.order do local seen = {} for _, p in compiled.byCatalogue[Merchants.byId[m].catalogueId].list do assert(not seen[p.registryId]) seen[p.registryId] = true end end
	end)
	test("each clue has its own text", function()
		for _, id in Registry.order do for _, stage in Registry.byId[id].stages do if stage.kind == "trail" then for _, point in stage.points do assert(#stage.clues[point] > 0) end end end end
	end)
	test("Quests panel text: name, objective, reward for every quest; no hidden ids", function()
		local w = quests() State.accept(w.data.a, "LastDrop", 1) local p = State.panel(w.data.a)
		eq(p.Thirsty.name, "The Last Drop") eq(p.Thirsty.objective, "Find the missing canteen.") eq(p.Fisher.objective, nil)
		eq(p.OldMan.reward.cash, 75000) eq(p.OldMan.reward.capsule, "Royal") eq(p.IceFisher.reward.playerXp, 1000)
		assert(not Http:JSONEncode(p):find("AbandonedCloth"))
	end)
	test("tracker list: ready to hand in first, then quest order, with the panel's key", function()
		local w = quests() State.accept(w.data.a, "MissingCatch", 1) State.accept(w.data.a, "LastDrop", 1) w.finish("a", 4, "RoyalRelic")
		local list = State.current(w.data.a) eq(#list, 3) eq(list[1].key, "OldMan") eq(list[2].key, "Fisher") eq(list[3].key, "Thirsty")
	end)
	test("countdown text", function()
		local f = require(P.ClientMain).countdown eq(f(7200), "02:00:00") eq(f(59.2), "00:01:00") eq(f(-5), "00:00:00") eq(f(3661), "01:01:01")
	end)
	test("product facts: every product has its real effect and its limits, taken from the live rules", function()
		local Facts = require(P.ProductFacts)
		local Capsules, Items = require(game.ReplicatedStorage.Shared.Combat.Capsules), require(game.ReplicatedStorage.Shared.Combat.BattleItems)
		local tuning = require(Server.Combat.Capture).tuning
		for _, d in Capsules.ordered do local f = Facts.of("Capsule", d.id) assert(#f.effects >= 1 and #f.restrictions >= 2, d.id) end
		for _, d in Items.ordered do local f = Facts.of("BattleItem", d.id)
			assert(f.effects[1] == d.description and f.restrictions[2]:find(`Up to {d.limit} per battle`, 1, true), d.id)
		end
		assert(Facts.of("Capsule", "Ultra").effects[1]:find("x" .. tuning.higher, 1, true)) assert(Facts.of("Capsule", "Royal").restrictions[1]:find("Forgotten Kingdom", 1, true))
		assert(Facts.of("Capsule", "Master").restrictions[2]:find("Mythic", 1, true)) assert(Facts.of("BattleItem", "Revive").restrictions[1]:find("fainted", 1, true))
		for _, id in { "Forest", "Desert", "FrozenTundra", "Royal" } do assert(Facts.of("Capsule", id).note, id .. ": buyers must be told its battles are not open yet") end
		eq(Facts.of("Capsule", "Basic").note, nil) eq(Facts.of("BattleItem", "Potion").note, nil)
		local seen = shop().enter("a").products
		for _, p in seen do assert(#p.effects >= 1 and #p.restrictions >= 2, p.productId) assert(p.probability == nil and p.availability == nil, "chances are not for clients") end
	end)
	test("biome capsules and the Master Capsule always ask first, whatever they cost", function()
		local asked = {}
		for _, list in Proposal.catalogues do for _, p in list do
			if p.requiresConfirmation then asked[p.registryId] = true end
			eq(p.requiresConfirmation, p.price >= Proposal.confirmFrom or asked[p.registryId] == true)
		end end
		for _, id in { "Forest", "Desert", "FrozenTundra", "Royal", "Master" } do eq(asked[id], true) end
		eq(asked.Potion, nil) eq(asked.Basic, nil)
	end)
	test("Sounds: quest news from two tracker lists, silent without the audio system", function()
		local C = require(P.SoundCue)
		local q = { key = "a", objective = "Find it", progress = 0 }
		eq(C.questNews(nil, { q }), nil) eq(C.questNews({ q }, { q }), nil) eq(C.questNews({}, { q }), nil) -- NpcQuestClient sounds for this one
		eq(C.questNews({ q }, { { key = "a", objective = "Find it", progress = 1 } }), "update")
		eq(C.questNews({ q }, { { key = "a", objective = "Find it", progress = 0, returnToNpc = true } }), nil)
		eq(C.questNews({ q }, {}), "complete") eq(C.questNews({ q }, { { key = "b" } }), "complete")
		eq(C.play("merchant.open"), false)
	end)
	test("Quest card, glow and gestures: only what the server said, only what is close", function()
		local icons = { cash = "c", star = "s", capsule = "p", release = "r" }
		local rows = require(P.QuestCard).rows({ cash = 75000, xp = 2000, capsule = { name = "Royal Capsule", icon = "i" }, unlocked = "The Castle" }, icons)
		eq(#rows, 4) eq(rows[1][2], "$75,000") eq(rows[2][2], "2000 EXP") eq(rows[3][1], "i") eq(rows[4][2], "The Castle unlocked")
		eq(#require(P.QuestCard).rows({ cash = 0, xp = 0 }, icons), 0)
		local Guide = require(P.QuestGuide)
		local function object(id, x, seen)
			local holder, point = Instance.new("Model"), Instance.new("Part")
			point:SetAttribute("QuestId", "Q") point:SetAttribute("PointId", id)
			point.Position, point.Parent = Vector3.new(x, 0, 0), holder
			if seen then Instance.new("Part").Parent = holder end
			return point
		end
		local near, far, bare = object("near", 20, true), object("far", 60, true), object("bare", 5, false)
		local all = { near, far, bare }
		eq(Guide.pick(all, { ["Q.near"] = "", ["Q.far"] = "", ["Q.bare"] = "" }, Vector3.zero), near.Parent)
		eq(Guide.pick(all, { ["Q.far"] = "" }, Vector3.zero), nil) eq(Guide.pick(all, {}, Vector3.zero), nil)
		local G = require(P.NpcGestures)
		eq(G.of("offer"), "offer") eq(G.of("accepted", "what"), "accepted") eq(G.of("menu", "ready"), "thanks") eq(G.of("menu"), nil) eq(G.of("story", "menu"), nil)
		for _, id in require(P.QuestRegistry).order do
			local clips = G.clips[require(P.QuestRegistry).byId[id].npc]
			for _, kind in { "offer", "accepted", "thanks" } do assert(clips[kind].seconds <= 3 and clips[kind].pose(0.5), id .. kind) end
		end
	end)
	test("start-up scripts do nothing while Phase 18 is switched off", function()
		local off = P:Clone() off.Phase18Flags.Source = off.Phase18Flags.Source:gsub("= true,", "= false,")
		local before = #game.ReplicatedStorage:GetChildren()
		local run = compile((P.ServerBoot.Source:gsub("script%.Parent", "(...)"))) run(off)
		eq(#game.ReplicatedStorage:GetChildren(), before) eq(game.ReplicatedStorage:FindFirstChild("Phase18Client"), nil)
		for _, name in require(P.ClientMain).MODULES do assert(P:FindFirstChild(name), name) end
	end)
	test("shop model check: a correct model passes, each mistake is named", function()
		local Check = require(P.ShopModelCheck)
		local function model()
			local m = Instance.new("Model") m:SetAttribute("MerchantId", "GnomBert")
			local function part(name, parent) local p = Instance.new("Part") p.Name, p.Anchored, p.CanCollide, p.CanTouch, p.Transparency, p.Parent = name, true, false, false, 1, parent return p end
			for _, n in Check.PARTS do part(n, m) end local f = Instance.new("Folder") f.Name, f.Parent = "Displays", m
			for i, p in Proposal.catalogues.Woodland do part("D" .. i, f):SetAttribute("ProductId", p.productId) end return m
		end
		eq(table.concat(Check.run(model()), ";"), "") local m = model() m.Displays.D1:Destroy() m.RestockSign:Destroy() m.Displays.D2.Anchored = false eq(#Check.run(m), 3)
		m = model() m:SetAttribute("MerchantId", "x") eq(#Check.run(m), 1)
	end)

	-- SAVE COMPATIBILITY with the game's REAL ProfileMigration ----------------------------
	test("live ProfileMigration accepts and preserves the new save keys", function()
		local w = quests() for _, id in Registry.order do w.finish("a", 1, id) Rewards.claim(w.deps, "a", id) end
		local s = shop({ a = w.data.a }) s.enter("a") s.buy("a", "BattleItem.Potion")
		local prepared = LiveMigration.Prepare(copy(w.data.a), T0)
		eq(prepared.npcQuestsV2.quests.RoyalRelic.state, "Claimed") eq(prepared.npcQuestsV2.interiors.Castle, true)
		eq(prepared.npcShop.bought.GnomBert["BattleItem.Potion"], 1) eq(#prepared.npcShop.receipts, 1)
		eq(Rewards.claim(w.deps, "a", "RoyalRelic").code, "AlreadyClaimed")
	end)
	return { passed = passed, failed = failed, lines = lines }
end
