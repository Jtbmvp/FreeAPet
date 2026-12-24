--!nonstrict
-- STUDIO TEST ONLY. Two clients, the game's REAL services and Studio store, two servers one after the other:
-- run(1) plays, saves and closes; run(2) is a new server that the same two test players (ids -1, -2) join again.
-- Their whole profile is copied first and put back at the end. Fights are simulated. Launcher: NPC_TEST_RESULTS.md.
assert(game:GetService("RunService"):IsStudio(), "Studio only")
local Http = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Test = {}

function Test.run(phase: number, carried: any?): any
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local PlayerData = require(Services.PlayerDataService)
	local passed, failed, lines, notes = 0, 0, {}, {}
	local function check(name, ok, detail)
		if ok then passed += 1 else failed += 1 end
		table.insert(lines, (if ok then "PASS " else "FAIL ") .. name .. (if ok then "" else " :: " .. tostring(detail)))
	end
	local function until_(seconds, test) local t = os.clock() while os.clock() - t < seconds do if test() then return true end task.wait(0.25) end return test() end
	local function start()
		return require(script.Parent.Runtime).start({
			flags = { runtime = true, quests = true, shops = true, encounters = true, migration = true, doors = true }, presentation = true,
			notify = function(p, text) table.insert(notes, p.Name .. ": " .. text) end,
			combat = { available = function() return true end, start = function(_, spec, done)
				task.delay(0.5, done, { encounterId = spec.encounterId, questId = spec.questId, ownerUserId = spec.ownerUserId, speciesId = spec.speciesId, outcome = "Victory" })
				return true
			end },
		})
	end
	local run = if phase == 2 then start() else nil -- second server: running before anyone has joined
	assert(until_(120, function()
		local n = 0
		for _, p in Players:GetPlayers() do if PlayerData.IsReady(p) and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then n += 1 end end
		return n >= 2
	end), "players did not load")
	local list = Players:GetPlayers()
	table.sort(list, function(x, y) return x.UserId > y.UserId end)
	local a, b = list[1], list[2]
	assert(a.UserId == -1 and b.UserId == -2, "only for Studio test players")
	task.wait(4)
	local out = { backup = {}, expect = {} }
	if phase == 1 then
		for _, p in list do
			local d = PlayerData.Get(p)
			out.backup[p.Name] = Http:JSONEncode(d)
			d.npcQuestsV2, d.npcShop, d.fisherman, d.oldMan, d.thirstyMan = nil, nil, nil, nil, nil
			d.npcQuests, d.npcMet, d.cash = {}, {}, 200000
			d.starters = { choices = { "Spoutle" }, capsulesGranted = true } -- without a first pet nobody talks to them
		end
		PlayerData.Get(a).npcQuests = { OldMan = { state = "done", progress = 1, claimedAt = 5 } }
		PlayerData.Get(b).npcQuests = { Thirsty = { state = "active", progress = 0 } }
		run = start() -- first server: players were already loaded
	end
	local folder = Instance.new("Folder")
	folder.Name = "Phase18TestClient"
	for _, name in require(script.Parent.ClientMain).MODULES do script.Parent[name]:Clone().Parent = folder end
	script.Parent.TwoPlayerTest:Clone().Parent = folder
	local cmd, ready = Instance.new("RemoteFunction"), Instance.new("RemoteEvent")
	cmd.Name, ready.Name, cmd.Parent, ready.Parent = "Cmd", "Ready", folder, folder
	local up = 0
	ready.OnServerEvent:Connect(function() up += 1 end)
	folder.Parent = ReplicatedStorage
	for _, p in list do local s = script.Parent.TwoPlayerTest.Boot:Clone() s.Enabled = true s.Parent = p.PlayerGui end
	assert(until_(60, function() return up == 2 end), "clients did not start")
	task.wait(2)

	local function go(p, part, offset) p.Character:PivotTo(CFrame.lookAt(part.Position + offset, part.Position)) task.wait(3) end
	local function ask(p, action, body) return cmd:InvokeClient(p, "ask", action, body) end
	local function talk(p, npc)
		local r = run.roots[npc]
		go(p, r, r.CFrame.LookVector * 5 + r.CFrame.RightVector * (if p == a then 1.5 else -1.5) + Vector3.new(0, 1, 0))
		return cmd:InvokeClient(p, "trigger", r, "Phase18Talk")
	end
	local function v2(p) return PlayerData.Get(p).npcQuestsV2 end
	local function items(p) return PlayerData.Get(p).inventory.items.SmallPotion or 0 end
	local Stock = require(script.Parent.Stock)
	local function capsules(p, id) return Stock.count(PlayerData.Get(p), "Capsule", id) end
	local function shopOf(p) local page = talk(p, "GnomBert") return ask(p, "Choose", { sessionId = page.sessionId, option = "browse" }).shop end
	local function stockOf(shop) for _, x in shop.products do if x.productId == "BattleItem.SmallPotion" then return x.stock end end end

	if phase == 1 then
		check("migration on the real profile: A stays claimed with a capsule owed, B on the new objective", v2(a).quests.RoyalRelic.owedCapsule == true and v2(b).quests.LastDrop.state == "Active", Http:JSONEncode(v2(a)))
		local cloth, wolf = run.points["LastDrop.AbandonedCloth"], run.points["MissingCatch.SpiritWolfThief"]
		go(b, cloth, Vector3.new(4, 1.5, 2))
		cmd:InvokeClient(b, "trigger", cloth, "Phase18Point")
		check("B finds the first clue", #v2(b).quests.LastDrop.found == 1 or next(v2(b).quests.LastDrop.found) ~= nil, Http:JSONEncode(v2(b)))
		local page = talk(a, "Fisherman")
		ask(a, "Choose", { sessionId = page.sessionId, option = "accept" }) ask(a, "Close", { sessionId = page.sessionId })
		go(a, wolf, Vector3.new(-2, 0, 5))
		cmd:InvokeClient(a, "trigger", wolf, "Phase18Point") task.wait(1.5)
		local xp, forest = PlayerData.Get(a).playerTotalXp, capsules(a, "Forest")
		page = talk(a, "Fisherman")
		ask(a, "Choose", { sessionId = page.sessionId, option = "claim" }) ask(a, "Close", { sessionId = page.sessionId })
		check("A claims through the real services", v2(a).quests.MissingCatch.state == "Claimed" and capsules(a, "Forest") == forest + 1 and PlayerData.Get(a).playerTotalXp == xp + 250, table.concat(notes, " / "))
		local sa, sb = shopOf(a), shopOf(b)
		local start = stockOf(sa)
		local before = { [a] = items(a), [b] = items(b) }
		local codes, done = {}, 0
		for _, p in list do task.spawn(function()
			local shop = if p == a then sa else sb
			codes[p] = ask(p, "Buy", { sessionId = shop.sessionId, productId = "BattleItem.SmallPotion", rotationKey = shop.rotationKey, requestId = "persist-1" }).code
			done += 1
		end) end
		until_(20, function() return done == 2 end)
		check("both buy at the same moment, one each", codes[a] == "Purchased" and codes[b] == "Purchased" and items(a) == before[a] + 1 and items(b) == before[b] + 1, `{codes[a]} {codes[b]}`)
		ask(a, "Buy", { sessionId = sa.sessionId, productId = "BattleItem.SmallPotion", rotationKey = sa.rotationKey, requestId = "persist-2" })
		check("both purchases reach the saved profile", until_(30, function()
			local n = 0
			for _, p in list do
				local saved = PlayerData.GetCommitted(p)
				for _, r in saved and saved.npcShop and saved.npcShop.receipts or {} do if r.id == (if p == a then "persist-2" else "persist-1") then n += 1 end end
			end
			return n == 2
		end))
		for _, p in list do out.expect[p.Name] = { items = items(p), xp = PlayerData.Get(p).playerTotalXp, forest = capsules(p, "Forest"), cash = PlayerData.Get(p).cash } end
		out.expect.start, out.expect.rotation, out.expect.migratedAt = start, sa.rotationKey, v2(a).migration.at
	else
		local e = carried.expect
		for _, p in list do
			local x = e[p.Name]
			check(p.Name .. ": items, XP, capsules and Cash came back", items(p) == x.items and PlayerData.Get(p).playerTotalXp == x.xp and capsules(p, "Forest") == x.forest and PlayerData.Get(p).cash >= x.cash,
				`{items(p)}/{x.items} {PlayerData.Get(p).playerTotalXp}/{x.xp} {capsules(p, "Forest")}/{x.forest} {PlayerData.Get(p).cash}/{x.cash}`)
		end
		check("A's quest is still claimed, B's clue is still found", v2(a).quests.MissingCatch.state == "Claimed" and next(v2(b).quests.LastDrop.found) ~= nil and v2(b).quests.MissingCatch == nil, Http:JSONEncode(v2(b)))
		check("migration did not run again", v2(a).migration.at == e.migratedAt)
		check("A cannot be paid twice", run.adapter.rewardDeps ~= nil and require(script.Parent.QuestRewards).claim(run.adapter.rewardDeps, a, "MissingCatch").ok == false)
		check("doors: A keeps Cabin and Castle, B only Pyramid", a:GetAttribute("InteriorAccess_Fisher") == true and a:GetAttribute("InteriorAccess_OldMan") == true and b:GetAttribute("InteriorAccess_Fisher") == false and b:GetAttribute("InteriorAccess_Thirsty") == true)
		local card = cmd:InvokeClient(b, "card")
		check("B's tracker is back after joining", card.shown and card.text:find("1/3", 1, true) ~= nil, card.text)
		check("A sees no tracker", not cmd:InvokeClient(a, "card").shown)
		local foot = run.points["LastDrop.Footprints"]
		go(b, foot, Vector3.new(4, 1.5, 2)) -- the clues are streamed out until B is near them
		until_(20, function() return #cmd:InvokeClient(b, "prompts") > 0 end)
		local prompts = cmd:InvokeClient(b, "prompts")
		check("only the next clue is offered to B", #prompts == 1 and prompts[1] == foot.Name, table.concat(prompts, ","))
		cmd:InvokeClient(b, "trigger", foot, "Phase18Point")
		check("B carries on where they stopped", cmd:InvokeClient(b, "card").text:find("2/3", 1, true) ~= nil)
		local sa, sb = shopOf(a), shopOf(b)
		if sa.rotationKey == e.rotation then
			check("each player's own stock is remembered: A two fewer, B one fewer", stockOf(sa) == e.start - 2 and stockOf(sb) == e.start - 1, `{stockOf(sa)} {stockOf(sb)} of {e.start}`)
			local count = items(a)
			local again = ask(a, "Buy", { sessionId = sa.sessionId, productId = "BattleItem.SmallPotion", rotationKey = sa.rotationKey, requestId = "persist-2" })
			check("repeating an old request after rejoining buys nothing", again.duplicate == true and items(a) == count, Http:JSONEncode(again))
		else
			table.insert(lines, "INFO the shop restocked between the two servers; stock not compared")
		end
	end
	run.stop()
	if phase == 2 then -- put both test profiles back
		for _, p in list do
			local d, old = PlayerData.Get(p), Http:JSONDecode(carried.backup[p.Name])
			for key in table.clone(d) do if old[key] == nil then d[key] = nil end end
			for key, value in old do d[key] = value end
			PlayerData.SaveNow(p)
		end
		task.wait(8)
		check("test profiles put back", PlayerData.GetCommitted(a).npcQuestsV2 == nil or Http:JSONDecode(carried.backup[a.Name]).npcQuestsV2 ~= nil)
	end
	out.passed, out.failed, out.lines = passed, failed, lines
	return out
end

return Test
