--!nonstrict
-- STUDIO TEST ONLY. Two real clients at Claude 1's four real shops, in-memory profiles. Every product is put in
-- stock (only the chance is overridden), so all 32 can be bought. The last part moves
-- the shop service's clock across a restock. Launcher: NPC_TEST_RESULTS.md.
assert(game:GetService("RunService"):IsStudio(), "Studio only")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Test = {}

function Test.client()
	local folder = ReplicatedStorage:WaitForChild("Phase18TestClient")
	local request = ReplicatedStorage:WaitForChild("Phase18"):WaitForChild("Request")
	local player, view, restocked, closed = Players.LocalPlayer, nil, nil, nil
	require(folder.ClientMain).start({ open = function(v) view = v end, restocked = function(v) restocked = v end, close = function(r) closed = r end })
	folder.Cmd.OnClientInvoke = function(cmd, a, b)
		if cmd == "ask" then return request:InvokeServer(a, b) end
		if cmd == "sign" then
			local t = workspace[a].RestockSign:FindFirstChild("Timer", true)
			return t and t.Text
		end
		if cmd == "restocked" then return restocked and restocked.rotationKey end
		if cmd == "closed" then return closed end
		if cmd == "open" then -- a = merchant root: real prompt, then the real shelf arrangement on this client
			if view then request:InvokeServer("Close", { sessionId = view.sessionId }) task.wait(0.5) end
			view, closed = nil, nil
			local p, at = a:WaitForChild("Phase18Talk", 5), player.Character:GetPivot().Position
			if not p then return { problem = "no prompt" } end
			workspace.CurrentCamera.CFrame = CFrame.lookAt(at + (at - a.Position).Unit * 6 + Vector3.new(0, 4, 0), a.Position)
			task.wait(0.7)
			p:InputHoldBegin() task.wait(0.1) p:InputHoldEnd()
			local t = os.clock()
			while not view and os.clock() - t < 8 do task.wait(0.1) end
			if not view then return { problem = "shop did not open", distance = (at - a.Position).Magnitude } end
			local shelf, anchors, problems = {}, 0, {}
			for i, x in view.products do
				shelf[i] = x.registryId
				if x.display and x.displayModel and x.camera and x.look then anchors += 1 else table.insert(problems, x.registryId) end
			end
			return { view = view, shelf = shelf, anchors = anchors, problems = problems, distance = (at - a.Position).Magnitude }
		end
		return nil
	end
	folder.Ready:FireServer()
end

function Test.run(): any
	local passed, failed, lines, notes = 0, 0, {}, {}
	local function check(name, ok, detail)
		if ok then passed += 1 else failed += 1 end
		table.insert(lines, (if ok then "PASS " else "FAIL ") .. name .. (if ok then "" else " :: " .. tostring(detail)))
	end
	local began = os.clock()
	local function ready_(p) return p.Character and p.Character:FindFirstChild("HumanoidRootPart") and p:GetAttribute("DataLoaded") end
	while os.clock() - began < 120 do
		local n = 0
		for _, p in Players:GetPlayers() do if ready_(p) then n += 1 end end
		if n >= 2 then break end
		task.wait(0.5)
	end
	local list = Players:GetPlayers()
	table.sort(list, function(x, y) return x.UserId > y.UserId end)
	local a, b = list[1], list[2]
	assert(b, "only one client joined")
	task.wait(4)
	local M, Displays = require(script.Parent.MerchantRegistry), require(script.Parent.ShopDisplays)
	local Catalogue, Rotation, Stock = require(script.Parent.MerchantCatalogues), require(script.Parent.StockRotation), require(script.Parent.Stock)
	local f = require(script.Parent.PlayFixture).build()
	for _, p in list do f.get(p).cash = 2000000 end
	local run = require(script.Parent.Runtime).start({ flags = { runtime = true, shops = true }, services = f.services, combat = f.combat,
		notify = function(_, text) table.insert(notes, text) end, presentation = true })
	local always = table.clone(Catalogue)
	always.catalogues = {}
	for id, rows in Catalogue.catalogues do
		always.catalogues[id] = {}
		for i, r in rows do local c = table.clone(r) c.probability = 1 always.catalogues[id][i] = c end
	end
	local shop = run.adapter.shop
	shop.compiled = Rotation.compile(always)
	local folder = Instance.new("Folder")
	folder.Name = "Phase18TestClient"
	for _, name in require(script.Parent.ClientMain).MODULES do script.Parent[name]:Clone().Parent = folder end
	local mine = script:Clone()
	mine.Name = "TwoPlayerTest" -- the name Boot requires
	mine.Parent = folder
	local cmd, ready = Instance.new("RemoteFunction"), Instance.new("RemoteEvent")
	cmd.Name, ready.Name, cmd.Parent, ready.Parent = "Cmd", "Ready", folder, folder
	local up = 0
	ready.OnServerEvent:Connect(function() up += 1 end)
	-- The real client code runs, but this stand-in dialogue picks the first answer ("Show me what you have.").
	ReplicatedStorage.CinematicDialogue.Name = "CinematicDialogue_Real"
	local auto = script.AutoDialogue:Clone()
	auto.Name = "CinematicDialogue"
	auto.Parent = ReplicatedStorage
	folder.Parent = ReplicatedStorage
	for _, p in list do local s = script.Parent.TwoPlayerTest.Boot:Clone() s.Enabled = true s.Parent = p.PlayerGui end
	local handed = os.clock()
	while up < 2 and os.clock() - handed < 45 do task.wait(0.25) end
	assert(up == 2, "client drivers did not start: " .. up)

	local function ask(p, action, body) return cmd:InvokeClient(p, "ask", action, body) end
	local function both(fn) -- on both clients at the same moment
		local out, done = {}, 0
		for _, p in list do task.spawn(function() out[p] = fn(p) done += 1 end) end
		local t = os.clock()
		while done < 2 and os.clock() - t < 60 do task.wait(0.05) end
		return out[a], out[b]
	end
	local function visit(id)
		local r = run.roots[id]
		for _, p in list do
			local at = r.Position + r.CFrame.LookVector * 6 + r.CFrame.RightVector * (if p == a then 1.5 else -1.5) + Vector3.new(0, 1.5, 0)
			p.Character:PivotTo(CFrame.lookAt(at, Vector3.new(r.Position.X, at.Y, r.Position.Z)))
		end
		task.wait(5)
		return both(function(p) return cmd:InvokeClient(p, "open", r) end)
	end
	local total, keys, serial = 0, {}, 0
	local function buy(p, view, product, confirmation, key, id)
		serial += 1
		return ask(p, "Buy", { sessionId = view.sessionId, productId = product.productId, rotationKey = key or view.rotationKey, requestId = id or ("r" .. serial), confirmation = confirmation })
	end
	local function buyFully(p, view, product)
		local got = buy(p, view, product)
		if got.code == "ConfirmationRequired" then
			if not product.requiresConfirmation then return { code = "unexpected confirmation" } end
			task.wait(0.4)
			got = buy(p, view, product, got.confirmation)
		elseif product.requiresConfirmation then
			return { code = "bought without confirmation" }
		end
		return got
	end
	for _, id in M.order do
		local merchant = M.byId[id]
		local A, B = visit(id)
		check(`{id}: both clients open it with the real prompt`, A.view and B.view and A.view.sessionId ~= B.view.sessionId, `{A.problem} {A.distance} / {B.problem} {B.distance}`)
		if not (A.view and B.view) then continue end
		local model, want, rows = Displays.find(id, merchant.biome), {}, Catalogue.catalogues[merchant.catalogueId]
		for i, d in Displays.read(model) do want[i] = d.id end
		check(`{id}: {#rows} products in shelf order, each with model and camera anchors, on both clients`,
			#A.shelf == #rows and table.concat(A.shelf, ",") == table.concat(want, ",") and table.concat(B.shelf, ",") == table.concat(want, ",")
				and A.anchors == #rows and B.anchors == #rows and #A.problems + #B.problems == 0,
			`{table.concat(A.shelf, ",")} anchors {A.anchors}/{B.anchors} {table.concat(A.problems, ";")}`)
		local official = {}
		for _, r in rows do official[r.productId] = r end
		local catalogueOk = true
		for _, x in A.view.products do
			local r = official[x.productId]
			if not r or x.price ~= r.price or x.stock < r.minimum or x.stock > r.maximum or x.requiresConfirmation ~= r.requiresConfirmation or x.name ~= Stock.definition(r.kind, r.registryId).name then catalogueOk = false end
		end
		check(`{id}: prices, names and quantities are the catalogue's`, catalogueOk and #A.view.products == #rows)
		local same = true
		for i, x in A.view.products do if B.view.products[i].stock ~= x.stock then same = false end end
		check(`{id}: same rotation and starting stock for both`, same and A.view.rotationKey == B.view.rotationKey and A.view.nextRestockAt == B.view.nextRestockAt)
		keys[A.view.rotationKey .. "@" .. A.view.nextRestockAt] = true
		local sa, sb = both(function(p) return cmd:InvokeClient(p, "sign", model.Name) end)
		local left = A.view.nextRestockAt - workspace:GetServerTimeNow()
		local function near(text) local h, m, s = tostring(text):match("^(%d+):(%d%d):(%d%d)$") return h and math.abs(h * 3600 + m * 60 + s - left) <= 3 end
		check(`{id}: the sign counts down to the restock on both screens`, near(sa) and near(sb), `{sa} {sb} expected {left}`)
		local bad = {}
		for i, x in A.view.products do -- both buy one of everything
			local cash, owned = { f.get(a).cash, f.get(b).cash }, { Stock.count(f.get(a), x.kind, x.registryId), Stock.count(f.get(b), x.kind, x.registryId) }
			local ra, rb = both(function(p) return buyFully(p, if p == a then A.view else B.view, x) end)
			local good = ra.code == "Purchased" and rb.code == "Purchased" and ra.stock == x.stock - 1 and rb.stock == x.stock - 1
			for n, p in list do good = good and f.get(p).cash == cash[n] - x.price and Stock.count(f.get(p), x.kind, x.registryId) == owned[n] + 1 end
			if good then total += 1 else table.insert(bad, `{x.productId} {ra.code} {rb.code}`) end
			task.wait(1)
		end
		check(`{id}: every product bought by both at the same moment, each charged once`, #bad == 0, table.concat(bad, "; "))
		local first = A.view.products[1] -- A empties one shelf
		for _ = 2, first.stock do buyFully(a, A.view, first) task.wait(0.5) end
		local cash, gone = f.get(a).cash, buy(a, A.view, first)
		local after = ask(b, "ShopView", { sessionId = B.view.sessionId }).view.products[1]
		check(`{id}: A sells out {first.registryId}, B's shelf is untouched`, gone.code == "SOLD_OUT" and f.get(a).cash == cash and after.stock == first.stock - 1, `{gone.code} B {after.stock}/{first.stock}`)
		check(`{id}: B cannot buy through A's shop`, buy(b, A.view, first).ok ~= true)
	end
	check("all 32 products bought", total == 32, total)
	local n = 0
	for _ in keys do n += 1 end
	check("one global rotation and restock time for the four shops", n == 1, n)

	-- Restock with Sebastian's shop open on both clients. The shop service's clock is moved to just after the
	-- boundary; everything else (remotes, signs, open shops) is the normal code.
	local A = visit("Sebastian")
	local old, now = A.view, shop.deps.now
	local ahead = old.nextRestockAt - workspace:GetServerTimeNow() + 1
	shop.deps.now = function() return math.floor(workspace:GetServerTimeNow() + ahead) end
	local cash = f.get(a).cash
	local stale = buy(a, old, old.products[1])
	check("restock: a purchase from the old rotation is refused, nothing charged", stale.code == "RotationChanged" and f.get(a).cash == cash, stale.code)
	local ka, kb, t = nil, nil, os.clock()
	repeat task.wait(1) ka, kb = both(function(p) return cmd:InvokeClient(p, "restocked") end) until (ka and kb) or os.clock() - t > 45
	local new = shop:restock()
	check("restock: a new rotation two hours long, sent to both open shops", new.rotationKey ~= old.rotationKey and new.nextRestockAt == old.nextRestockAt + 7200 and ka == new.rotationKey and kb == ka, `{ka} {kb} {new.rotationKey}`)
	local fresh = ask(a, "ShopView", { sessionId = old.sessionId })
	check("restock: A's emptied shelf is full again", old.products[1].stock == 0 and fresh.ok and fresh.view.products[1].stock >= 1, fresh.code)
	check("restock: A can buy from it", fresh.ok and buyFully(a, fresh.view, fresh.view.products[1]).code == "Purchased")
	for _, id in M.order do
		visit(id)
		local sa, sb = both(function(p) return cmd:InvokeClient(p, "sign", Displays.find(id, M.byId[id].biome).Name) end)
		local want = new.nextRestockAt - workspace:GetServerTimeNow()
		local function near(text) local h, min, sec = tostring(text):match("^(%d+):(%d%d):(%d%d)$") return h and math.abs(h * 3600 + min * 60 + sec - want) <= 3 end
		check(`restock: {id}'s sign counts to the next one`, near(sa) and near(sb), `{sa} {sb} expected {want}`)
	end
	shop.deps.now = now
	run.stop()
	return { passed = passed, failed = failed, lines = lines }
end

return Test
