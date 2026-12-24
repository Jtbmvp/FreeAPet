--!nonstrict
-- STUDIO TEST ONLY. The four quest fights in the REAL battle system (Combat.QuestBattle + CombatAdapter): real
-- services, real clients, the Studio test save.
-- run(count, only?) from a server SCRIPT (the console has its own copy of every service); count = players to wait for,
-- only = one quest id. Returns { passed, failed, lines }.
assert(game:GetService("RunService"):IsStudio(), "Studio only")
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Test = {}

function Test.client()
	local folder = ReplicatedStorage:WaitForChild("Phase18TestClient")
	local me = Players.LocalPlayer
	require(folder.ClientMain).start({ open = function() end, close = function() end })
	local Remotes = require(ReplicatedStorage.Shared.Remotes)
	local send = Remotes.Get("BattleAction")
	local view, count, log = nil, 0, {}
	Remotes.Get("Battle").OnClientEvent:Connect(function(v)
		view = v count += 1
		for _, e in v.events or {} do table.insert(log, (e.effect or "-") .. ":" .. tostring(e.text)) end
	end)
	local function bag()
		for _, gui in me.PlayerGui:GetDescendants() do
			if gui.Name == "QuestLock" then
				local b = gui.Parent
				return { lock = gui.Visible, grey = b.Skin.BackgroundColor3 ~= Color3.new(1, 1, 1), shown = b.Visible }
			end
		end
		return {}
	end
	local function act(action)
		action.session, action.turn = view.session, view.turn
		send:FireServer(action)
	end
	folder.Cmd.OnClientInvoke = function(cmd, a)
		if cmd == "reset" then view, count = nil, 0 table.clear(log) return true end
		if cmd == "view" then
			return view and { turn = view.turn, prompt = view.prompt, result = view.result, count = count, bagLocked = view.bagLocked, log = log,
				foe = view.wild.level, foeId = view.wild.speciesId, foeHp = view.wild.hp, foeMax = view.wild.maxHp, bag = bag(), items = view.battleItems }
		end
		if cmd == "send" then act(a) return true end
		if cmd == "creatures" then
			local out = {}
			for _, m in Workspace.Animals:GetChildren() do
				if m:GetAttribute("QuestTarget") then table.insert(out, `{m:GetAttribute("SpeciesId")}:{m:GetAttribute("PetLevel")}:{m:GetAttribute("QuestTarget") == me.UserId}`) end
			end
			return out
		end
		if cmd == "fight" then -- plays moves until the fight ends
			local stop = os.clock() + (a or 170)
			while os.clock() < stop do
				if view and view.result then task.wait(1) return view.result end
				if view and view.turn then
					local seen = count
					if view.prompt == "act" then
						local best
						for i, m in view.mine.moves do if m.enabled and (not best or (m.power or 0) > (view.mine.moves[best].power or 0)) then best = i end end
						act(if best then { kind = "move", index = best } else { kind = "pass" })
					elseif view.prompt == "pass" then act({ kind = "pass" })
					else
						for i, pet in view.team do if pet.hp > 0 and pet.id ~= view.mine.id then act({ kind = "switch", index = i }) break end end
					end
					local t = os.clock()
					while count == seen and os.clock() - t < 3 do task.wait(0.1) end
					task.wait(4) -- the screen plays the turn
				else task.wait(0.2) end
			end
			return "no end"
		end
		return nil
	end
	folder.Ready:FireServer()
end

local function copy(v) if type(v) ~= "table" then return v end local t = {} for k, x in v do t[k] = copy(x) end return t end

-- Everything the test changes in the test save, except the pets, goes back; test pets made here are removed.
local function run(count: number, undo: { () -> () }, only: string?): any
	local passed, failed, lines = 0, 0, {}
	local function check(name, ok, detail)
		if ok then passed += 1 else failed += 1 end
		local line = (if ok then "PASS " else "FAIL ") .. name .. (if ok then "" else " :: " .. tostring(detail))
		table.insert(lines, line) print("[QF] " .. line)
	end
	local Services = game:GetService("ServerScriptService").Server.Services
	local Animals, Home, Team, Data, Battle = require(Services.AnimalService), require(Services.HomeService), require(Services.TeamService), require(Services.PlayerDataService), require(Services.BattleService)
	local State, Registry = require(script.Parent.QuestState), require(script.Parent.QuestRegistry)
	local Shared = ReplicatedStorage.Shared
	local Capsules = require(Shared.Combat.Capsules)
	local began = os.clock()
	while #Players:GetPlayers() < count and os.clock() - began < 120 do task.wait(0.5) end
	local list = Players:GetPlayers()
	table.sort(list, function(x, y) return x.Name < y.Name end)
	assert(#list == count, "clients: " .. #list)
	for _, p in list do
		while (not p.Character or not p.Character:FindFirstChild("HumanoidRootPart") or not Data.IsReady(p)) and os.clock() - began < 150 do task.wait(0.5) end
	end
	task.wait(5)
	local pets = {}
	for _, p in list do -- the Studio test save: start clean, with a weak and a strong team
		local d = Data.Get(p)
		local kept, team, made = {}, table.clone(Team.GetTeam(p)), {}
		for k, v in d do if k ~= "animals" then kept[k] = copy(v) end end
		table.insert(undo, function()
			if Data.Get(p) ~= d then return end -- left, or another save was loaded
			local since = os.clock()
			while Battle.IsBusy(p) and os.clock() - since < 60 do task.wait(0.25) end -- a team cannot change during a fight
			task.wait(1)
			Team.Replace(p, team)
			for _, r in made do if Home.GiveAway(p, r) then Animals.Remove(r) else warn("[QF] test pet left in the save: " .. r.speciesId) end end
			for k in d do if k ~= "animals" and kept[k] == nil then d[k] = nil end end
			for k, v in kept do d[k] = v end
			Home.RefreshIncome(p)
			Data.SaveNow(p)
		end)
		d[Registry.saveKey], d.npcQuests, d.npcMet = nil, nil, nil -- old progress would be migrated as "already done"
		for _, id in Registry.order do d[Registry.byId[id].giftKey] = nil end
		if #d.starters.choices == 0 then d.starters.choices[1], d.starters.capsulesGranted = "Spoutle", true end
		local function own(species, biome, level)
			for id, saved in d.animals do
				local r = Animals.Get(id)
				if r and saved.speciesId == species and r.level == level then return r end
			end
			assert(Home.CanAcquire(p), "no room for a test pet")
			local r = assert(Animals.SpawnQuestTarget(species, p.Character.HumanoidRootPart.Position - Vector3.new(0, 2.5, 0), p.UserId, 1), "no test pet " .. species)
			r.questTarget, r.hp = nil, nil -- from here an ordinary pet
			r.model:SetAttribute("QuestTarget", nil)
			r.level = level r.origin = { ownerUserId = p.UserId, ownerName = p.DisplayName, capturedAt = os.time(), place = "Debug" }
			Animals.Rescale(r)
			assert(Home.Receive(p, r), "not received") Home.SaveCaught(p, r)
			table.insert(made, r)
			return r
		end
		pets[p] = { weak = { own("AcornSquirrel", "Forest", 1) }, strong = { own("PhantomSteed", "Kingdom", 30), own("SaberTooth", "Ice", 30), own("SandWyrm", "Desert", 30) } }
	end
	local run = require(script.Parent.Runtime).start({ flags = { runtime = true, quests = true, shops = true, encounters = true, migration = true }, presentation = true })
	local folder = Instance.new("Folder")
	folder.Name = "Phase18TestClient"
	for _, name in require(script.Parent.ClientMain).MODULES do script.Parent[name]:Clone().Parent = folder end
	local copy = script:Clone() copy.Name = "TwoPlayerTest" copy.Parent = folder -- the name the client starter looks for
	local cmd, ready = Instance.new("RemoteFunction"), Instance.new("RemoteEvent")
	cmd.Name, ready.Name, cmd.Parent, ready.Parent = "Cmd", "Ready", folder, folder
	local up = 0
	ready.OnServerEvent:Connect(function() up += 1 end)
	folder.Parent = ReplicatedStorage
	for _, p in list do
		local s = script.Parent.TwoPlayerTest.Boot:Clone()
		s.Enabled = true s.Parent = p.PlayerGui
	end
	local handed = os.clock()
	while up < count and os.clock() - handed < 45 do task.wait(0.25) end
	assert(up == count, "client drivers did not start: " .. up)

	local side = {} for i, p in list do side[p] = if i == 1 then -3 else 3 end
	local function go(p, at, back) p.Character:PivotTo(CFrame.lookAt(at + back, at)) task.wait(2.5) end
	local function entry(p, id) return State.entry(Data.Get(p), id) end
	local function mine(p, key)
		for _, r in Animals.All() do if r.questTarget == p.UserId and r.speciesId == key then return r end end
		return nil
	end
	local function free(p) local t = os.clock() while Battle.IsBusy(p) and os.clock() - t < 40 do task.wait(0.25) end task.wait(1) end
	local function start(p, id, enc)
		cmd:InvokeClient(p, "reset")
		local point = run.points[id .. "." .. enc].Position
		local look = require(script.Parent.QuestPlacements).at[id .. "." .. enc].look.Unit
		go(p, point, look * 8 + Vector3.new(side[p], 1.5, 0))
		local target, near = mine(p, require(script.Parent.QuestRegistry).encounters[enc].speciesId), p.Character.HumanoidRootPart
		local facts = `opponent {target and target.state} at {target and target.model.PrimaryPart and (target.model.PrimaryPart.Position - near.Position).Magnitude} studs, height {near.Position.Y - point.Y}, point {(near.Position - point).Magnitude}, busy {Battle.IsBusy(p)}, team {#Team.GetTeam(p)} {Team.GetTeam(p)[1] and Team.GetTeam(p)[1].state}`
		local ok, code = run.adapter.objectives:interact(p, id, enc)
		return ok, if ok then code else `{code}: {facts}`
	end
	local function view(p) return cmd:InvokeClient(p, "view") end

	local function quest(p, id, short)
		local def = Registry.byId[id]
		local who = p.Name .. " " .. id .. ": "
		go(p, run.roots[def.npc].Position, run.roots[def.npc].CFrame.LookVector * 6 + Vector3.new(side[p] / 2, 1, 0))
		local page = run.adapter.talk:open(p, id)
		if not page then check(who .. "the NPC talks", false, "no page") return end
		local answer = run.adapter.gateway:handle(p, "Choose", { sessionId = page.sessionId, option = "accept" })
		check(who .. "accepted", answer.ok == true, `{answer.code}, {(p.Character.HumanoidRootPart.Position - run.roots[def.npc].Position).Magnitude} studs away, state {entry(p, id) and entry(p, id).state}`)
		if not answer.ok then return end
		run.adapter.sessions:close(p, "Test")
		local enc
		while not enc do
			local stage = State.stage(Data.Get(p), id)
			if stage.kind == "encounter" then enc = stage.encounter break end
			for _, point in stage.points do
				go(p, run.points[id .. "." .. point].Position, Vector3.new(4, 1.5, 2))
				local ok, code = run.adapter.objectives:interact(p, id, point)
				if not ok then check(who .. point, false, code) return end
			end
		end
		local e = Registry.encounters[enc]
		task.wait(1)
		local target = mine(p, e.speciesId)
		check(who .. "the opponent waits there", target and target.level == e.level and target.state == "Quest" and target.model.PrimaryPart.Anchored, target and target.state)
		if not target then return end
		check(who .. "it cannot be fought as a wild pet", (Battle.Begin(p, target) or true) and not Battle.IsBattling(p) and target.state == "Quest")
		if not short then
			-- LOSE
			-- A frozen level 1 pet dies in the opening, so the Frozen Trial is first looked at with a strong team.
			local frozen = #e.startingStatuses > 0
			local team = if frozen then pets[p].strong else pets[p].weak
			Team.Replace(p, team)
			local ok, code = start(p, id, enc)
			check(who .. "the fight starts", ok, code) if not ok then return end
			task.wait(6)
			local v = view(p)
			if not e.allowBag then -- the menu comes back when the opening has played
				local since = os.clock()
				while not v.bag.lock and os.clock() - since < 40 do task.wait(0.5) v = view(p) end
				task.wait(3)
			end
			check(who .. "right opponent", v and v.foeId == e.speciesId and v.foe == e.level, v and `{v.foeId} {v.foe}`)
			check(who .. "Bag " .. (if e.allowBag then "open" else "locked"), v.bagLocked == not e.allowBag and v.bag.shown == true and v.bag.lock == not e.allowBag and v.bag.grey == not e.allowBag, `{v.bagLocked} {v.bag.shown} {v.bag.lock} {v.bag.grey}`)
			local data = Data.Get(p)
			if #e.startingStatuses > 0 then
				local text = table.concat(v.log, " | ")
				check(who .. "starts frozen, loses one turn, then may act", v.result == "lost" or (v.turn == 2 and v.prompt == "act"), text)
				table.insert(lines, "INFO opening: " .. text)
			end
			if not v.result then
				data.capsuleItems = data.capsuleItems
				local basic, potions = data.capsules, data.inventory.items.SmallPotion
				data.capsules = math.max(3, data.capsules) data.inventory.items.SmallPotion = 2
				cmd:InvokeClient(p, "send", { kind = "capsule", capsuleId = "Basic", targetId = target.id })
				task.wait(2)
				check(who .. "a capsule is refused and kept", data.capsules == math.max(3, basic) and target.ownerUserId == nil and entry(p, id).state == "Active")
				if not e.allowBag then
					cmd:InvokeClient(p, "send", { kind = "item", itemId = "SmallPotion", index = 1, targetId = team[1].id })
					task.wait(2)
					check(who .. "an item is refused and kept", data.inventory.items.SmallPotion == 2 and view(p).turn == v.turn)
				end
				data.capsules, data.inventory.items.SmallPotion = basic, potions
			end
			if frozen then
				cmd:InvokeClient(p, "send", { kind = "run" }) task.wait(2)
				check(who .. "running ends it without a win", view(p).result == "ran" and entry(p, id).state == "Active", view(p).result)
				free(p) task.wait(2)
				Team.Replace(p, pets[p].weak)
				ok, code = start(p, id, enc)
				check(who .. "a fight lost in the opening still counts as a fight", ok, code) if not ok then return end
			end
			local result = cmd:InvokeClient(p, "fight")
			check(who .. "a weak team loses", result == "lost", result)
			check(who .. "a loss changes nothing", entry(p, id).state == "Active")
			free(p) task.wait(2)
			target = mine(p, e.speciesId)
			check(who .. "the opponent is back", target and target.state == "Quest" and target.hp == nil)
			-- RUN
			if not frozen then ok, code = start(p, id, enc) task.wait(5) end
			if frozen then -- done above
			elseif ok and not view(p).result then
				cmd:InvokeClient(p, "send", { kind = "run" }) task.wait(2)
				check(who .. "running ends it without a win", view(p).result == "ran" and entry(p, id).state == "Active", view(p).result)
			else table.insert(lines, `INFO {who} run test skipped: {code}`) end
			free(p)
		end
		-- WIN
		Team.Replace(p, pets[p].strong)
		local before = Data.Get(p).playerTotalXp
		local ok, code = start(p, id, enc)
		check(who .. "retry starts", ok, code) if not ok then return end
		local result = cmd:InvokeClient(p, "fight")
		check(who .. "a strong team wins", result == "won", result)
		local stage = State.stage(Data.Get(p), id)
		check(who .. "the win counts", stage == nil or stage.kind ~= "encounter", stage and stage.kind)
		free(p) task.wait(2.5)
		check(who .. "the opponent is gone", mine(p, e.speciesId) == nil)
		check(who .. "no second fight", run.adapter.objectives:interact(p, id, enc) == false)
		check(who .. "the player moves again", p.Character.HumanoidRootPart.Anchored == false and p.Character.Humanoid.WalkSpeed > 0)
		while stage and stage.kind ~= "encounter" do -- pick up what the opponent guarded
			for _, point in stage.points do
				go(p, run.points[id .. "." .. point].Position, Vector3.new(4, 1.5, 2))
				local got, why = run.adapter.objectives:interact(p, id, point)
				if not got then check(who .. "picks up " .. point, false, why) return end
			end
			stage = State.stage(Data.Get(p), id)
		end
		check(who .. "ready to claim", State.status(Data.Get(p), id) == "ReadyToClaim", State.status(Data.Get(p), id))
		table.insert(lines, `INFO {who} attempts {entry(p, id).attempts}, battle XP {Data.Get(p).playerTotalXp - before}`)
		-- REWARD
		go(p, run.roots[def.npc].Position, run.roots[def.npc].CFrame.LookVector * 6 + Vector3.new(side[p] / 2, 1, 0))
		local d = Data.Get(p)
		d.playerTotalXp = math.min(d.playerTotalXp, 5000) -- at the top level the game gives no XP; run() restores the save
		local cash, xp, caps = d.cash, d.playerTotalXp, Capsules.count(d, def.reward.capsule)
		page = run.adapter.talk:open(p, id)
		local body = { sessionId = page and page.sessionId, option = "claim" }
		local first = run.adapter.gateway:handle(p, "Choose", body)
		run.adapter.gateway:handle(p, "Choose", body)
		local gain = d.cash - cash
		check(who .. "paid once", first.ok == true and gain >= def.reward.cash and gain < def.reward.cash * 1.5 and d.playerTotalXp - xp == def.reward.playerXp and Capsules.count(d, def.reward.capsule) == caps + 1, `{first.ok} cash {gain} xp {d.playerTotalXp - xp} capsules {Capsules.count(d, def.reward.capsule) - caps}`)
		check(who .. "claimed", entry(p, id).state == "Claimed" and State.interiorUnlocked(d, def.interior))
		run.adapter.sessions:close(p, "Test")
	end

	if count == 1 then
		for _, id in if only then { only } else Registry.order do
			local ok, err = xpcall(quest, debug.traceback, list[1], id)
			if not ok then check(id .. " ran to the end", false, err) free(list[1]) end
		end
	else
		local done = 0
		for _, p in list do
			task.spawn(function()
				for _, id in { "RoyalRelic", "FrozenTrial" } do
					local ok, err = xpcall(quest, debug.traceback, p, id, true)
					if not ok then check(p.Name .. id .. " ran to the end", false, err) end
				end
				done += 1
			end)
		end
		local most = {}
		while done < count do -- each client may only ever see its own opponent waiting
			for _, p in list do
				local seen = {} local ok, r = pcall(cmd.InvokeClient, cmd, p, "creatures") if ok then seen = r end
				for _, s in seen do most[p.Name .. " " .. s] = true end
			end
			task.wait(2)
		end
		local seen = {} for s in most do table.insert(seen, s) end table.sort(seen)
		table.insert(lines, "INFO seen by the clients: " .. table.concat(seen, ", "))
	end
	run.stop()
	return { passed = passed, failed = failed, lines = lines }
end

function Test.run(count: number, only: string?): any
	local undo = {}
	local ok, result = xpcall(run, debug.traceback, count, undo, only)
	for _, f in undo do local fine, why = pcall(f) if not fine then warn("[QF] could not restore the test save: " .. tostring(why)) end end
	if not ok then error(result, 0) end
	return result
end

return Test
