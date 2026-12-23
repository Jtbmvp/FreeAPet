--!nonstrict
-- OFFLINE economy model (Studio, Edit mode): run(folder) -> { passed, failed, lines, report }. The game's own income,
-- catch, level and offline formulas and the real shop code, with pretend players and a pretend clock. No save is touched.
local RS, Http = game:GetService("ReplicatedStorage"), game:GetService("HttpService")
return function(P)
	local Config, AnimalMath, BattleMath = require(RS.Shared.Config), require(RS.Shared.AnimalMath), require(RS.Shared.BattleMath)
	local Migration = require(game:GetService("ServerScriptService").Server.Services.ProfileMigration)
	local Now, Before, Tuning = require(P.MerchantCatalogues), require(P.EconomyProposal), require(P.QuestTuning)
	local Rotation, Rules, Merchants = require(P.StockRotation), require(P.CatalogueRules), require(P.MerchantRegistry)
	local Shop, Sessions = require(P.MerchantShop), require(P.InteractionSessions)
	local r = { passed = 0, failed = 0, lines = {}, report = {} }
	local function check(name, ok, detail)
		if ok then r.passed += 1 else r.failed += 1 table.insert(r.lines, `FAIL {name} {detail or ""}`) end
	end
	local function say(...) table.insert(r.report, string.format(...)) end
	local sets = { current = Before.apply(Now), proposed = Now } -- current = the prices before Phase 20
	local compiled = { current = Rotation.compile(sets.current), proposed = Rotation.compile(sets.proposed) }
	local T0 = 1797948000 -- a restock moment
	assert(T0 % Rotation.SECONDS == 0)

	-- PLAYERS -------------------------------------------------------------------------------------------
	local byBiome = {}
	for _, s in Config.Species do
		if s.biome and s.spawnWeight > 0 then
			byBiome[s.biome] = byBiome[s.biome] or {}
			table.insert(byBiome[s.biome], s)
		end
	end
	for _, list in byBiome do table.sort(list, function(a, b) return a.spawnWeight > b.spawnWeight end) end
	-- Cash per second of the ten best of `catches` pets caught in one biome at 20% health; average of 300 players.
	local function income(biome, catches, extraLevels)
		local list, rng, total, sum = byBiome[biome], Random.new(11), 0, 0
		for _, s in list do total += s.spawnWeight end
		for _ = 1, 300 do
			local values = {}
			for i = 1, catches do
				local s
				repeat
					local x = rng:NextNumber() * total
					for _, c in list do s = c x -= c.spawnWeight if x <= 0 then break end end
				until rng:NextNumber() < BattleMath.CaptureChance(s.rarity, 0.2)
				local low, high = BattleMath.WildLevelRange(s.id)
				values[i] = AnimalMath.ValuePerSecond(s.id, 1, math.min(30, (low + high) / 2 + extraLevels))
			end
			table.sort(values, function(a, b) return a > b end)
			for i = 1, math.min(Config.Economy.baseStartingSlots, catches) do sum += values[i] end
		end
		return sum / 300
	end
	local order = { "Forest", "Desert", "Ice", "Kingdom" }
	local early, settled, late = {}, {}, {}
	for _, b in order do early[b], settled[b], late[b] = income(b, 5, 0), income(b, 30, 3), income(b, 100, 12) end
	say("INCOME biome | first 5 catches | settled (30 catches, +3 levels) | long-time (100 catches, +12 levels), Cash per second")
	for _, b in order do say("%s | %.0f | %.0f | %.0f", b, early[b], settled[b], late[b]) end

	-- SHOP ----------------------------------------------------------------------------------------------
	local requests = 0 -- never repeats, also not between two pretend servers
	local function profile(cash) return { cash = cash, capsules = 3, capsuleStock = {}, inventory = { version = 1, items = {}, cosmetics = {} } } end
	local function world(set, data, now)
		local w = { t = now or T0, c = 0, n = 0, data = data }
		local function id() w.n += 1 return "id" .. w.n end
		w.sessions = Sessions.new({ now = function() return w.c end, newId = id, reachable = function() return true end, onClosed = function() end })
		w.shop = Shop.new({ now = function() return w.t end, clock = function() return w.c end, newId = id, isReady = function() return true end,
			isBusy = function() return false end, get = function() return w.data end, freeSlots = function() return 20 end,
			trySpend = function(_, n) if w.data.cash < n then return false end w.data.cash -= n return true end,
			refund = function(_, n) w.data.cash += n end, save = function() end, accepted = function() end }, w.sessions, compiled[set])
		function w.enter(m) w.session = assert(w.shop:open("p", m)) return w.shop:view("p", w.session.id) end
		function w.buy(product, key)
			w.c += 1
			requests += 1
			local body = { sessionId = w.session.id, productId = product, rotationKey = key or w.shop:restock().rotationKey, requestId = "q" .. requests }
			local a = w.shop:buy("p", body)
			if a.code == "ConfirmationRequired" then w.c += 1 body.confirmation = a.confirmation a = w.shop:buy("p", body) end
			return a
		end
		-- buys everything it can; returns units and Cash
		function w.sweep(m)
			local units, before = 0, w.data.cash
			for _, p in w.enter(m).products do while w.buy(p.productId).ok do units += 1 end end
			return units, before - w.data.cash
		end
		return w
	end
	local home = {}
	for _, id in Merchants.order do home[Merchants.byId[id].biome] = id end
	local function list(set, biome) return sets[set].catalogues[Merchants.byId[home[biome]].catalogueId] end

	-- RULES AND CHANCES -----------------------------------------------------------------------------------
	for name, set in sets do check(name .. " prices keep every catalogue rule", #Rules.check(set) == 0, table.concat(Rules.check(set), "; ")) end
	for _, b in order do
		local top, own = 0, nil
		for i, p in list("proposed", b) do
			if p.probability == 0.05 and p.kind == "Capsule" then own = p else top = math.max(top, p.price) end
			check(`{b} {p.registryId}: same product, chance and stock as today`, p.productId == list("current", b)[i].productId and p.probability == list("current", b)[i].probability and p.maximum == list("current", b)[i].maximum)
		end
		check(b .. " capsule is the dearest in its shop", own and own.price > top)
	end
	local priceOf = {}
	for _, b in order do for _, p in list("proposed", b) do
		check(`{p.registryId} costs the same in every shop`, (priceOf[p.registryId] or p.price) == p.price)
		priceOf[p.registryId] = p.price
	end end
	say("CHANCE product | set to | seen in 12,000 restocks | on average every | 95 in 100 sure after")
	local seen = {}
	for _, b in order do for _, p in list("current", b) do
		if p.probability < 1 and not seen[p.availability] or p.registryId == "Master" then
			seen[p.availability] = true
			local hits = 0
			for i = 1, 12000 do if Rotation.initial(compiled.current, home[b], compiled.current.byCatalogue[Merchants.byId[home[b]].catalogueId].byId[p.productId], 240000 + i) > 0 then hits += 1 end end
			local rate = hits / 12000
			check(`{p.registryId} appears as often as configured`, math.abs(rate - p.probability) < 4 * math.sqrt(p.probability * (1 - p.probability) / 12000), rate)
			say("%s (%s) | %g%% | %.2f%% | %.1f h | %.1f h", p.registryId, p.availability, p.probability * 100, rate * 100, 2 / p.probability, 2 * math.log(0.05) / math.log(1 - p.probability))
		end
	end end

	-- 1 NEW PLAYER: starter only, tutorial and first daily reward
	local start = 250 + 100
	local w = world("proposed", profile(start))
	w.enter("GnomBert")
	check("1 new player buys a potion and a capsule at once", w.buy("BattleItem.Potion").ok ~= nil and w.buy("BattleItem.SmallPotion").ok and w.buy("Capsule.Basic").ok and w.data.cash >= start - 180)
	local starter = AnimalMath.ValuePerSecond("Spoutle", 1, 1)
	say("NEW PLAYER %d Cash after tutorial and first day, %.0f Cash/s: small potion %.0f s, basic capsule %.0f s, Forest Capsule now %.0f min, proposed %.0f min", start, starter, 40 / starter, 50 / starter, 400 / starter / 60, priceOf.Forest / starter / 60)
	-- 2-5 EACH BIOME: seven days, two hours a day, buying everything each restock
	say("BIOME product | price now | seconds of income now | proposed | seconds of income proposed (settled player)")
	for n, b in order do
		for i, p in list("current", b) do
			local new = list("proposed", b)[i].price
			say("%s %s | %d | %.0f | %d | %.0f", b, p.registryId, p.price, p.price / settled[b], new, new / settled[b])
		end
		local own = list("proposed", b)[#list("proposed", b)]
		local minutes = own.price / settled[b] / 60
		check(`{n + 1} {b}: its capsule is worth saving for, not out of reach`, minutes >= 5 and minutes <= 30, minutes)
		for _, set in { "current", "proposed" } do
			local x = world(set, profile(0))
			local units, spent, earned, broke = 0, 0, 0, 0
			for day = 0, 6 do
				x.t = T0 + day * 86400
				x.data.cash += settled[b] * 7200
				earned += settled[b] * 7200
				local u, c = x.sweep(home[b])
				units += u
				spent += c
				if x.data.cash < 0 then broke += 1 end
			end
			check(`{n + 1} {b} {set}: a week of buying everything never goes below zero`, broke == 0)
			say("WEEK %s %s | %d units | spent %d of %d earned in play (%.1f%%)", b, set, units, spent, earned, spent / earned * 100)
		end
	end
	-- 6 RETURNING: away for a month; old purchases no longer count, the old receipt is still recognised
	w = world("proposed", profile(1e6))
	w.sweep("GnomBert")
	local lastReceipt = w.data.npcShop.receipts[#w.data.npcShop.receipts].id
	local back = world("proposed", Http:JSONDecode(Http:JSONEncode(w.data)), T0 + 30 * 86400)
	check("6 returning player finds a fresh shelf", back.enter("GnomBert").products[1].stock >= 3)
	back.buy("BattleItem.SmallPotion")
	check("6 and keeps the old receipts", back.data.npcShop.receipts[#back.data.npcShop.receipts - 1].id == lastReceipt)
	-- 7 OFFLINE EARNINGS: the live formula, a Kingdom player away for three days
	local pets = {}
	for i = 1, 10 do pets["pet" .. i] = { id = "pet" .. i, speciesId = "NightCrow", size = 1, level = 10, xp = 0, location = "Base" } end
	local perSecond = 10 * AnimalMath.ValuePerSecond("NightCrow", 1, 10)
	local full = perSecond * Config.Economy.offlineIncomePercent * Config.Economy.offlineIncomeMaxHours * 3600
	local Balance = require(RS.Shared.Config.BalanceTuning)
	local source = Http:JSONDecode(Http:JSONEncode({ schemaVersion = Migration.VERSION, cash = 0, animals = pets, lastOnlineAt = T0 - 3 * 86400, economyVersion = Balance.economyVersion }))
	local ok, prepared = pcall(Migration.Prepare, source, T0)
	check("7 offline income stops at the cap", ok and math.abs((prepared.offlinePending or 0) - full) < 1, ok and `{prepared.offlinePending} expected {full}` or prepared)
	-- The first load after the change pays the time away at the old rates, once; the pets and the pile are kept.
	source.economyVersion, source.offlinePending, source.cash = nil, 777, 1234
	local oldNight = 0
	for _, p in pets do oldNight += AnimalMath.ValuePerSecond(p.speciesId, 1, 10) * Balance.originalRatio("Kingdom", "Uncommon") end
	oldNight *= Balance.original.offlinePercent * Balance.original.offlineHours * 3600
	local first = Migration.Prepare(source, T0)
	check("7 time away before the change is paid at the old rate", math.abs(first.offlinePending - 777 - oldNight) < 1 and oldNight > full, `{first.offlinePending} expected {oldNight + 777}`)
	check("7 Cash and pets are untouched", first.cash == 1234 and first.animals.pet1.level == 10 and first.economyVersion == Balance.economyVersion)
	local again = Migration.Prepare(first, T0)
	check("7 loading again at once pays nothing more", again.offlinePending == first.offlinePending)
	check("7 a clock that went back pays nothing", Migration.Prepare(first, T0 - 5000).offlinePending == first.offlinePending)
	local farmed = first
	for i = 1, 20 do farmed = Migration.Prepare(farmed, T0 + i * 50) end
	check("7 rejoining every 50 seconds earns nothing", farmed.offlinePending == first.offlinePending)
	local night2 = Migration.Prepare(first, T0 + 86400)
	check("7 the next night is paid at the new rate", math.abs(night2.offlinePending - first.offlinePending - full) < 1)
	say("OFFLINE settled player, one full night (%d h at %d%%)", Config.Economy.offlineIncomeMaxHours, Config.Economy.offlineIncomePercent * 100)
	local quest = { Forest = "MissingCatch", Desert = "LastDrop", Ice = "FrozenTrial", Kingdom = "RoyalRelic" }
	for _, b in order do
		local night, reward = settled[b] * Config.Economy.offlineIncomePercent * Config.Economy.offlineIncomeMaxHours * 3600, Tuning.rewards[quest[b]].cash
		say("%s | night %d | quest reward %d = %.1f min of play | night / quest %.1f", b, night, reward, reward / settled[b] / 60, night / reward)
		check(`{b}: its biome capsule costs more than the quest pays`, priceOf[Tuning.rewards[quest[b]].capsule] > reward)
	end
	-- 8 EXCESSIVE PURCHASES
	w = world("proposed", profile(1e9))
	for _, m in Merchants.order do
		local limit = 0
		for _, p in w.enter(m).products do limit += p.stock end
		local bought = w.sweep(m)
		for _ = 1, 40 do for _, p in w.shop:view("p", w.session.id).products do if w.buy(p.productId).ok then bought += 1 end end end
		check(`8 {m}: never more than the shelf held`, bought == limit, `{bought} of {limit}`)
	end
	w = world("proposed", profile(100))
	w.enter("Sebastian")
	for _ = 1, 30 do w.buy("BattleItem.Potion") end
	check("8 Cash never goes below zero", w.data.cash == 10, w.data.cash)
	-- 9 SERVER CHANGE in the middle of a rotation
	w = world("proposed", profile(1e6))
	w.enter("Mori")
	w.buy("BattleItem.Potion")
	local left = w.shop:view("p", w.session.id).products[1].stock
	local other = world("proposed", Http:JSONDecode(Http:JSONEncode(w.data)), T0 + 600)
	check("9 another server shows the same remaining stock", other.enter("Mori").products[1].stock == left)
	-- 10 JUST BEFORE THE RESTOCK
	w = world("proposed", profile(1e6), T0 + Rotation.SECONDS - 1)
	w.enter("GnomBert")
	local oldKey, before = w.shop:restock().rotationKey, w.sweep("GnomBert")
	w.t += 1
	w.enter("GnomBert")
	check("10 the old shelf cannot be bought after the restock", w.buy("BattleItem.SmallPotion", oldKey).code == "RotationChanged")
	check("10 the new shelf is full again", w.enter("GnomBert").products[1].stock >= 3 and before > 0)
	return r
end
