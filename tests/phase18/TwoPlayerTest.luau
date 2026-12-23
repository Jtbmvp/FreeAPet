--!nonstrict
-- STUDIO TEST ONLY. Two real clients on one server, in-memory profiles (PlayFixture), stub fights.
-- Started by TwoPlayerTest.run() from a temporary server script inside StudioTestService:ExecuteMultiplayerTestAsync(2, "Phase18MP").
-- Drives both clients through a RemoteFunction and returns { passed, failed, lines }.
assert(game:GetService("RunService"):IsStudio(), "Studio only")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Test = {}

-- Runs on each client (required by a LocalScript the server hands out).
function Test.client()
	local folder = ReplicatedStorage:WaitForChild("Phase18TestClient")
	local request = ReplicatedStorage:WaitForChild("Phase18"):WaitForChild("Request")
	local pages, player = {}, Players.LocalPlayer
	ReplicatedStorage.Phase18.Push.OnClientEvent:Connect(function(kind, body) if kind == "Page" then pages[#pages + 1] = body.page end end)
	local main = require(folder.ClientMain).start({ open = function() end, close = function() end })
	folder.Cmd.OnClientInvoke = function(cmd, a, b)
		if cmd == "ask" then return request:InvokeServer(a, b) end
		if cmd == "card" then return { shown = main.tracker.card.Visible, text = main.tracker.card.Title.Text .. " / " .. main.tracker.card.Objective.Text } end
		if cmd == "prompts" then
			local out = {}
			for _, part in game:GetService("CollectionService"):GetTagged("Phase18QuestPoint") do
				local p = part:FindFirstChild("Phase18Point")
				if p and p.Enabled then table.insert(out, part.Name) end
			end
			return out
		end
		if cmd == "trigger" then -- a = part, b = prompt name. Enables it locally first, as an exploiter could.
			local p = a and a:FindFirstChild(b)
			if not p then return "no prompt" end
			p.Enabled = true
			local at = player.Character:GetPivot().Position
			workspace.CurrentCamera.CFrame = CFrame.lookAt(at + (at - a.Position).Unit * 6 + Vector3.new(0, 4, 0), a.Position)
			task.wait(0.7)
			local before = #pages
			p:InputHoldBegin() task.wait(0.1) p:InputHoldEnd() task.wait(1.5)
			return if #pages > before then pages[#pages] else "triggered"
		end
		return nil
	end
	folder.Ready:FireServer()
end

function Test.run(): any
	local passed, failed, lines = 0, 0, {}
	local function check(name, ok, detail)
		if ok then passed += 1 else failed += 1 end
		table.insert(lines, (if ok then "PASS " else "FAIL ") .. name .. (if ok then "" else " :: " .. tostring(detail)))
	end
	local began = os.clock()
	while #Players:GetPlayers() < 2 and os.clock() - began < 90 do task.wait(0.5) end
	local list = Players:GetPlayers()
	table.sort(list, function(x, y) return x.Name < y.Name end)
	local a, b = list[1], list[2]
	assert(b, "only one client joined")
	for _, p in list do
		while (not p.Character or not p.Character:FindFirstChild("HumanoidRootPart") or not p:GetAttribute("DataLoaded")) and os.clock() - began < 120 do task.wait(0.5) end
	end
	task.wait(5)
	table.insert(lines, `INFO players {a.Name} ({a.UserId}), {b.Name} ({b.UserId})`)

	local Fixture = require(script.Parent.PlayFixture)
	local f, outcome = Fixture.build(), {}
	f.combat.start = function(player, spec, done)
		task.delay(0.5, done, { encounterId = spec.encounterId, questId = spec.questId, ownerUserId = spec.ownerUserId, speciesId = spec.speciesId, outcome = outcome[player] })
		return true
	end
	local run = require(script.Parent.Runtime).start({ flags = { runtime = true, quests = true, shops = true, encounters = true },
		services = f.services, combat = f.combat, notify = f.notify, presentation = true })
	local folder = Instance.new("Folder")
	folder.Name = "Phase18TestClient"
	for _, name in require(script.Parent.ClientMain).MODULES do script.Parent[name]:Clone().Parent = folder end
	script:Clone().Parent = folder
	local cmd, ready = Instance.new("RemoteFunction"), Instance.new("RemoteEvent")
	cmd.Name, ready.Name, cmd.Parent, ready.Parent = "Cmd", "Ready", folder, folder
	local up = 0
	ready.OnServerEvent:Connect(function() up += 1 end)
	folder.Parent = ReplicatedStorage
	for _, p in list do
		local s = script.Boot:Clone()
		s.Enabled = true
		s.Parent = p.PlayerGui
	end
	local handed = os.clock()
	while up < 2 and os.clock() - handed < 45 do task.wait(0.25) end
	assert(up == 2, "client drivers did not start: " .. up)

	local function go(p, part, offset) p.Character:PivotTo(CFrame.lookAt(part.Position + offset, part.Position)) task.wait(3) end
	local function talk(p, npc) go(p, run.roots[npc], Vector3.new(if p == a then -2 else 2, 1, -5)) return cmd:InvokeClient(p, "trigger", run.roots[npc], "Phase18Talk") end
	local function ask(p, action, body) return cmd:InvokeClient(p, "ask", action, body) end
	local function status(p, id) local q = f.get(p).npcQuestsV2 local e = q and q.quests[id] return e and e.state end

	local pageA = talk(a, "Fisherman")
	check("A opens a dialogue with a real prompt", type(pageA) == "table", pageA)
	check("B cannot answer in A's conversation", ask(b, "Choose", { sessionId = pageA.sessionId, option = "accept" }).ok ~= true)
	check("nobody has the quest yet", not status(a, "MissingCatch") and not status(b, "MissingCatch"))
	check("A accepts", ask(a, "Choose", { sessionId = pageA.sessionId, option = "accept" }).ok == true)
	ask(a, "Close", { sessionId = pageA.sessionId })
	task.wait(2)
	check("only A has the quest", status(a, "MissingCatch") == "Active" and status(b, "MissingCatch") == nil)
	local cardA, cardB = cmd:InvokeClient(a, "card"), cmd:InvokeClient(b, "card")
	check("only A sees the tracker", cardA.shown and not cardB.shown, cardA.text .. tostring(cardB.shown))
	local wolf = run.points["MissingCatch.SpiritWolfThief"]
	outcome[a], outcome[b] = "Victory", "Defeat"
	go(a, wolf, Vector3.new(-2, 0, 5)) go(b, wolf, Vector3.new(2, 0, 5))
	check("only A is offered the fight", #cmd:InvokeClient(a, "prompts") == 1 and #cmd:InvokeClient(b, "prompts") == 0)
	cmd:InvokeClient(b, "trigger", wolf, "Phase18Point")
	check("B forcing A's prompt starts nothing", status(b, "MissingCatch") == nil and status(a, "MissingCatch") == "Active")

	local pageB = talk(b, "Fisherman")
	ask(b, "Choose", { sessionId = pageB.sessionId, option = "accept" })
	ask(b, "Close", { sessionId = pageB.sessionId })
	go(a, wolf, Vector3.new(-2, 0, 5)) go(b, wolf, Vector3.new(2, 0, 5))
	local done = 0
	for _, p in list do task.spawn(function() cmd:InvokeClient(p, "trigger", wolf, "Phase18Point") done += 1 end) end
	while done < 2 do task.wait(0.1) end
	task.wait(1.5)
	check("fights at the same time: A wins, B loses", status(a, "MissingCatch") == "ObjectiveCompleted" and status(b, "MissingCatch") == "Active", tostring(status(a, "MissingCatch")) .. " " .. tostring(status(b, "MissingCatch")))
	pageA = talk(a, "Fisherman")
	ask(a, "Choose", { sessionId = pageA.sessionId, option = "claim" })
	check("A is paid once, B gets nothing", f.get(a).cash == 7500 and f.get(b).cash == 5000 and f.get(b).playerTotalXp == 0, f.get(a).cash .. " " .. f.get(b).cash)
	ask(a, "Close", { sessionId = pageA.sessionId })
	task.wait(1.5)
	check("A's tracker is gone after the claim, B's stays", not cmd:InvokeClient(a, "card").shown and cmd:InvokeClient(b, "card").shown)

	pageA, pageB = talk(a, "GnomBert"), talk(b, "GnomBert")
	local shopA = ask(a, "Choose", { sessionId = pageA.sessionId, option = "browse" }).shop
	local shopB = ask(b, "Choose", { sessionId = pageB.sessionId, option = "browse" }).shop
	local same = shopA.rotationKey == shopB.rotationKey and #shopA.products == 6
	for i, p in shopA.products do same = same and p.stock == shopB.products[i].stock and p.productId == shopB.products[i].productId end
	check("both see the same rotation and starting stock", same)
	local start = shopA.products[1].stock
	local function buy(p, shop, id, session) return ask(p, "Buy", { sessionId = session or shop.sessionId, productId = "BattleItem.SmallPotion", rotationKey = shop.rotationKey, requestId = id }) end
	check("A buys one", buy(a, shopA, "same-id").code == "Purchased")
	task.wait(0.5)
	check("B's stock did not change", ask(b, "ShopView", { sessionId = shopB.sessionId }).view.products[1].stock == start)
	check("B cannot buy through A's shop", buy(b, shopB, "x1", shopA.sessionId).ok ~= true and f.get(b).cash == 5000)
	check("the same request id from B is B's own purchase", buy(b, shopB, "same-id").duplicate ~= true and f.get(b).cash == 4960)
	task.wait(0.5)
	done = 0
	local codes = {}
	for i, p in list do task.spawn(function() codes[i] = buy(p, if p == a then shopA else shopB, "both").code done += 1 end) end
	while done < 2 do task.wait(0.05) end
	check("buying at the same time charges each player once", codes[1] == "Purchased" and codes[2] == "Purchased" and f.get(a).cash == 7420 and f.get(b).cash == 4920 and f.get(a).inventory.items.SmallPotion == 2 and f.get(b).inventory.items.SmallPotion == 2,
		`{codes[1]} {codes[2]} {f.get(a).cash} {f.get(b).cash}`)
	local bData = f.get(b)
	b:Kick("test")
	task.wait(3)
	check("B leaves: B's shop closes, A's stays open", run.adapter.sessions.byPlayer[b] == nil and ask(a, "ShopView", { sessionId = shopA.sessionId }).ok == true)
	check("B's purchases stay in B's profile only", bData.npcShop.bought.GnomBert["BattleItem.SmallPotion"] == 2 and f.get(a).npcShop.bought.GnomBert["BattleItem.SmallPotion"] == 2)
	run.stop()
	return { passed = passed, failed = failed, lines = lines }
end

return Test
