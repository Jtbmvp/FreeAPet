--!nonstrict
-- Wild levels and capture chances through the LIVE formulas: run() -> { passed, failed, lines, report }. Touches no save.
-- Best in a Play server (Edit keeps old copies of modules): there it also checks the pets that are walking around.
local RS, SSS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService")
return function(samples: number?)
	local N = samples or 4000
	local Config, BattleMath = require(RS.Shared.Config), require(RS.Shared.BattleMath)
	local Capture, Combat = require(SSS.Server.Combat.Capture), require(SSS.Server.Combat.Combat)
	local Encounter, Effects = require(SSS.Server.Combat.WildEncounter), require(SSS.Server.Combat.Effects)
	local Capsules = require(RS.Shared.Combat.Capsules)
	local r = { passed = 0, failed = 0, lines = {}, report = {} }
	local function check(name, ok, detail)
		if ok then r.passed += 1 else r.failed += 1 table.insert(r.lines, `FAIL {name} {detail or ""}`) end
	end
	local function say(...) table.insert(r.report, string.format(...)) end
	local rng = Random.new(20261222)
	local function roll() return rng:NextNumber() end
	local rarities = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Exotic", "Ancient" }
	local biomes = { "Forest", "Desert", "Ice", "Kingdom" }
	local speciesOf = {}
	for id, s in Config.Species do if s.biome then speciesOf[s.biome .. s.rarity] = id end end

	-- LEVELS
	local cap = Config.Progression.pet.maxLevel
	say("LEVELS biome rarity species | set | seen in %d | average", N)
	for bi, b in biomes do
		local lastLow, lastHigh = 0, 0
		for ri, rarity in rarities do
			local id = speciesOf[b .. rarity]
			check(`{b} {rarity} has a species`, id ~= nil)
			if not id then continue end
			local row = Config.Battle.wildLevels[b][rarity]
			check(`{b} {rarity} has its own level row`, row ~= nil)
			local low, high, sum = 99, 0, 0
			for _ = 1, N do
				local level = rng:NextInteger(BattleMath.WildLevelRange(id)) -- the line AnimalService.SpawnWild uses
				low, high, sum = math.min(low, level), math.max(high, level), sum + level
			end
			check(`{id} levels reach exactly the set range`, low == row[1] and high == row[2], `{low}-{high}`)
			check(`{id} is within 1 and {cap}`, low >= 1 and high <= cap)
			check(`{id} is not below a more common pet of its biome`, row[1] >= lastLow and row[2] >= lastHigh)
			if bi > 1 then
				local before = Config.Battle.wildLevels[biomes[bi - 1]][rarity]
				check(`{id} is stronger than the same rarity one biome earlier`, row[1] > before[1] and row[2] >= before[2])
			end
			lastLow, lastHigh = row[1], row[2]
			say("%s %s %s | %d-%d | %d-%d | %.1f", b, rarity, id, row[1], row[2], low, high, sum / N)
			-- the same level reaches the battle and its stats
			local e = Encounter.open("bt" .. b .. ri, 1, { { id = "m" .. b .. ri, speciesId = "Spoutle", level = 5 } }, { id = "w" .. b .. ri, speciesId = id, level = high, state = "Wild" }, 0, 60, roll)
			local pet = e and Combat.active(e.wild)
			check(`{id} fights at the level it shows`, pet and Combat.view(pet).level == high and pet.stats.maxHp == BattleMath.Stats(id, high).hp)
			if e then Encounter.close(e, "ran") end
		end
	end
	local animals = workspace:FindFirstChild("Animals")
	if game:GetService("RunService"):IsRunning() and animals then
		local n = 0 -- read from the models: what players see
		for _, model in animals:GetChildren() do
			local id, level = model:GetAttribute("SpeciesId"), model:GetAttribute("PetLevel")
			if model:GetAttribute("State") ~= "Wild" or model:GetAttribute("OwnerUserId") or model:GetAttribute("QuestTarget") then continue end
			n += 1
			local low, high = BattleMath.WildLevelRange(id)
			check(`live {id} level {level}`, level >= low and level <= high)
		end
		check("live wild pets were found", n > 0, n)
		say("LIVE %d wild pets in the world checked", n)
	end

	-- CAPTURE
	local function target(species, hp, options)
		local o = options or {}
		return { kind = "wild", species = species, hp = hp * 100, maxHp = 100, quest = false, rounds = o.rounds or 0,
			negative = o.negative or 0, energy = o.energy or 100, maxEnergy = 100 }
	end
	local health = { { "full", 1 }, { "half", 0.5 }, { "low", 0.25 }, { "under 10%", 0.05 } }
	local worst = 0
	local function measure(capsule, species, hp, options)
		local t = target(species, hp, options)
		local chance, special = Capture.chance(capsule, t)
		local theory = special + (1 - special) * chance
		if not Capture.eligible(capsule, t) then return nil end
		local hits = 0
		for _ = 1, N do if Capture.resolve(capsule, t, roll) then hits += 1 end end
		local seen = hits / N
		local z = math.abs(seen - theory) / math.sqrt(math.max(theory * (1 - theory), 1e-9) / N)
		if theory < 1 then worst = math.max(worst, z) end
		return theory, seen, theory >= 1 and seen == 1 or z < 4.8
	end
	say("CAPTURE Basic Capsule, %d throws each: set / seen | %s", N, "full, half, low (25%), under 10%")
	for _, rarity in rarities do
		local cells = {}
		for _, h in health do
			local theory, seen, ok = measure("Basic", speciesOf["Forest" .. rarity], h[2])
			check(`Basic on {rarity} at {h[1]} health does what it says`, ok, `{theory} seen {seen}`)
			table.insert(cells, string.format("%.1f%% / %.1f%%", theory * 100, seen * 100))
		end
		say("%s | %s", rarity, table.concat(cells, " | "))
	end
	for _, h in health do
		local last = 1
		for _, rarity in rarities do
			local chance = Capture.chance("Basic", target(speciesOf["Kingdom" .. rarity], h[2]))
			check(`{rarity} is harder than the rarity before it at {h[1]} health`, chance < last, chance)
			check(`{rarity} is never impossible`, chance >= 0.01)
			last = chance
		end
	end
	local best = { Quick = {}, Time = { rounds = 10 }, Combo = { negative = 4 }, Energy = { energy = 0 } }
	say("CAPSULES each in its best situation, target under 10%% health: Common, Rare, Legendary, Exotic, Ancient")
	for _, def in Capsules.ordered do
		local cells = {}
		for _, rarity in { "Common", "Rare", "Legendary", "Exotic", "Ancient" } do
			local theory, seen, ok = measure(def.id, speciesOf["Desert" .. rarity], 0.05, best[def.id])
			if theory then
				check(`{def.id} on {rarity}`, ok, `{theory} seen {seen}`)
				table.insert(cells, string.format("%.0f%%", theory * 100))
			else
				table.insert(cells, "refused")
			end
		end
		check(`{def.id} works on wild pets exactly when it is not a biome capsule`, (cells[1] == "refused") == (def.biome ~= nil))
		say("%s | %s", def.id, table.concat(cells, " | "))
	end
	-- each special capsule still does its own thing
	local rare = speciesOf.IceRare
	local function chance(id, hp, o) local c, s = Capture.chance(id, target(rare, hp, o)) return s + (1 - s) * c end
	check("Quick only helps in the first round", chance("Quick", 0.5) > chance("Basic", 0.5) and chance("Quick", 0.5, { rounds = 1 }) == chance("Basic", 0.5))
	check("Time grows with the rounds", chance("Time", 0.5) == chance("Basic", 0.5) and chance("Time", 0.5, { rounds = 3 }) < chance("Time", 0.5, { rounds = 8 }))
	check("Last Chance only helps under 10% health", chance("LastChance", 0.05) > chance("Basic", 0.05) and chance("LastChance", 0.1) == chance("Basic", 0.1))
	check("Combo grows with the statuses", chance("Combo", 0.5) == chance("Basic", 0.5) and chance("Combo", 0.5, { negative = 1 }) < chance("Combo", 0.5, { negative = 3 }))
	check("Energy grows as the target tires", chance("Energy", 0.5) == chance("Basic", 0.5) and chance("Energy", 0.5, { energy = 60 }) < chance("Energy", 0.5, { energy = 10 }))
	check("Ultra always helps, Critical can catch at once, Master never fails", chance("Ultra", 1) > chance("Basic", 1) and chance("Critical", 1) > chance("Basic", 1) and chance("Master", 1) == 1)
	for _, def in Capsules.ordered do
		check(`{def.id} never catches Krampus, an owned pet or a boss`, Capture.chance(def.id, setmetatable({ species = "Krampus" }, { __index = target(rare, 0.05) })) == 0
			and Capture.chance(def.id, setmetatable({ owned = true }, { __index = target(rare, 0.05) })) == 0
			and Capture.chance(def.id, setmetatable({ boss = true }, { __index = target(rare, 0.05) })) == 0)
	end
	-- the number on screen is the number that is rolled
	local mismatch = 0
	for _, rarity in rarities do for _, h in health do for _, rounds in { 0, 5 } do
		local pet = Combat.pet("t", speciesOf["Desert" .. rarity], 20, false)
		pet.hp = math.max(1, math.floor(pet.stats.maxHp * h[2]))
		pet.energyPct = 40
		Effects.apply(pet, { kind = "status", status = "Poison", turns = 2, chance = 100 }, function() return 0 end, {})
		local data = { capsules = 5, capsuleStock = {} }
		for _, def in Capsules.ordered do data.capsuleStock[def.storage] = 5 end
		for _, row in Capture.view(data, pet, true, rounds, false, nil) do
			local rate, special = Capture.chance(row.id, Capture.state(pet, rounds, false))
			local real = special + (1 - special) * rate
			if row.eligible and math.abs(row.probability - real) > 1e-9 or not row.eligible and real > 0 then mismatch += 1 end
		end
	end end end
	check("the chance shown is the chance used, for every capsule and situation", mismatch == 0, mismatch)
	say("Largest gap between set and seen: %.1f standard deviations", worst)
	-- how many throws a patient player needs with the target nearly beaten
	say("THROWS needed under 10%% health for a 50%% / 90%% chance to have caught it: Basic, Last Chance")
	for _, rarity in rarities do
		local id = speciesOf["Forest" .. rarity]
		local cells = {}
		for _, capsule in { "Basic", "LastChance" } do
			local c = Capture.chance(capsule, target(id, 0.05))
			table.insert(cells, if c > 0 then string.format("%d / %d", math.ceil(math.log(0.5) / math.log(1 - c)), math.ceil(math.log(0.1) / math.log(1 - c))) else "refused")
		end
		say("%s | %s", rarity, table.concat(cells, " | "))
	end
	return r
end
