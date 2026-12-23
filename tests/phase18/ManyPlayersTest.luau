--!nonstrict
-- STUDIO TEST ONLY. Three or more clients shopping together, the game's REAL services and Studio store.
-- run(1, count) plays and saves; run(2, count, carried) is a new server with the same test players.
-- Every product is put in stock (only the chance is overridden). Profiles are copied first and put back at the end.
assert(game:GetService("RunService"):IsStudio(), "Studio only")
local Http = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Test = {}

function Test.client()
	local folder = ReplicatedStorage:WaitForChild("Phase18TestClient")
	local request = ReplicatedStorage:WaitForChild("Phase18"):WaitForChild("Request")
	local view, me = nil, Players.LocalPlayer
	require(folder.ClientMain).start({ open = function(v) view = v end, close = function() view = nil end })
	folder.Cmd.OnClientInvoke = function(cmd, a, b)
		if cmd == "ask" then return request:InvokeServer(a, b) end
		if cmd == "talk" then
			if view then request:InvokeServer("Close", { sessionId = view.sessionId }) task.wait(0.5) end
			view = nil
			local p = a:WaitForChild("Phase18Talk", 8)
			if not p then return { problem = "no prompt" } end
			local at = me.Character:GetPivot().Position
			workspace.CurrentCamera.CFrame = CFrame.lookAt(at + (at - a.Position).Unit * 6 + Vector3.new(0, 4, 0), a.Position)
			task.wait(0.7)
			p:InputHoldBegin() task.wait(0.1) p:InputHoldEnd()
			local t = os.clock()
			while not view and os.clock() - t < 8 do task.wait(0.1) end
			return { view = view, problem = if view then nil else "the shop did not open" }
		end
		if cmd == "walk" then -- a = direction, b = seconds: leans into whoever is in the way
			local h, t = me.Character.Humanoid, os.clock()
			while os.clock() - t < b do h:Move(a) game:GetService("RunService").PreSimulation:Wait() end
			h:Move(Vector3.zero)
			return true
		end
		return nil
	end
	folder.Ready:FireServer()
end

function Test.run(phase: number, count: number, carried: any?): any
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local PlayerData, Inventory = require(Services.PlayerDataService), require(Services.InventoryService)
	local Config = require(ReplicatedStorage.Shared.Config)
	local P = script.Parent
	local M, Catalogue, Rotation, Stock = require(P.MerchantRegistry), require(P.MerchantCatalogues), require(P.StockRotation), require(P.Stock)
	local passed, failed, lines = 0, 0, {}
	local function check(name, ok, detail)
		if ok then passed += 1 else failed += 1 end
		table.insert(lines, (if ok then "PASS " else "FAIL ") .. name .. (if ok then "" else " :: " .. tostring(detail)))
	end
	local function until_(seconds, test) local t = os.clock() while os.clock() - t < seconds do if test() then return true end task.wait(0.25) end return test() end
	assert(until_(150, function()
		local n = 0
		for _, p in Players:GetPlayers() do if PlayerData.IsReady(p) and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then n += 1 end end
		return n >= count
	end), "players did not load: " .. #Players:GetPlayers())
	local list = Players:GetPlayers()
	table.sort(list, function(x, y) return x.UserId > y.UserId end)
	for _, p in list do assert(p.UserId < 0, "only for Studio test players") end
	task.wait(3)
	local out = { backup = {}, expect = {} }
	if phase == 1 then
		for _, p in list do
			local d = PlayerData.Get(p)
			out.backup[p.Name] = Http:JSONEncode(d)
			d.npcShop, d.npcQuestsV2, d.cash = nil, nil, 5000000
			d.starters = { choices = { "Spoutle" }, capsulesGranted = true }
		end
	end
	local run = require(P.Runtime).start({ flags = { runtime = true, shops = true }, presentation = true, notify = function() end })
	local always = table.clone(Catalogue)
	always.catalogues = {}
	for id, rows in Catalogue.catalogues do
		always.catalogues[id] = {}
		for i, r in rows do local c = table.clone(r) c.probability = 1 always.catalogues[id][i] = c end
	end
	run.adapter.shop.compiled = Rotation.compile(always)
	local folder = Instance.new("Folder")
	folder.Name = "Phase18TestClient"
	for _, name in require(P.ClientMain).MODULES do P[name]:Clone().Parent = folder end
	local mine = script:Clone()
	mine.Name, mine.Parent = "TwoPlayerTest", folder -- the name Boot requires
	local cmd, ready = Instance.new("RemoteFunction"), Instance.new("RemoteEvent")
	cmd.Name, ready.Name, cmd.Parent, ready.Parent = "Cmd", "Ready", folder, folder
	local up = 0
	ready.OnServerEvent:Connect(function() up += 1 end)
	-- the real client code runs; this stand-in dialogue picks the first answer ("Show me what you have.")
	ReplicatedStorage.CinematicDialogue.Name = "CinematicDialogue_Real"
	local auto = P.FourShopsTest.AutoDialogue:Clone()
	auto.Name, auto.Parent = "CinematicDialogue", ReplicatedStorage
	folder.Parent = ReplicatedStorage
	for _, p in list do local s = P.TwoPlayerTest.Boot:Clone() s.Enabled = true s.Parent = p.PlayerGui end
	assert(until_(60, function() return up == count end), "clients did not start: " .. up)

	local function all(fn) -- on every client at the same moment
		local got, done = {}, 0
		for i, p in list do task.spawn(function() local ok, r = pcall(fn, p, i) got[i] = if ok then r else { problem = tostring(r) } done += 1 end) end
		until_(60, function() return done == #list end)
		return got
	end
	local function ask(p, action, body) return cmd:InvokeClient(p, "ask", action, body) end
	local serial = 0
	local function buy(p, view, product, id)
		serial += 1
		local body = { sessionId = view.sessionId, productId = product.productId, rotationKey = view.rotationKey, requestId = id or `m{phase}-{serial}` }
		local r = ask(p, "Buy", body)
		if r.code == "ConfirmationRequired" then task.wait(0.4) body.confirmation = r.confirmation r = ask(p, "Buy", body) end
		return r
	end
	local function stand(p, i, id)
		local r = run.roots[id]
		local side = (i - (count + 1) / 2) * 3
		local at = r.Position + r.CFrame.LookVector * 6 + r.CFrame.RightVector * side + Vector3.new(0, 1.5, 0)
		p.Character:PivotTo(CFrame.lookAt(at, Vector3.new(r.Position.X, at.Y, r.Position.Z)))
	end
	local function open(p, id)
		local r = cmd:InvokeClient(p, "talk", run.roots[id])
		if not r.view then table.insert(lines, `INFO {p.Name} at {id}: {r.problem}, {math.round((p.Character:GetPivot().Position - run.roots[id].Position).Magnitude)} studs away`) end
		return r.view
	end
	local function visit(where) -- where(i) = merchant
		for i, p in list do stand(p, i, where(i)) end
		task.wait(3.5)
		return all(function(p, i) return open(p, where(i)) end)
	end
	local function flat(t) local keys = {} for m, row in t do for id, n in row do table.insert(keys, `{m}/{id}={n}`) end end table.sort(keys) return table.concat(keys, ",") end
	local function own(p, x) return Stock.count(PlayerData.Get(p), x.kind, x.registryId) end

	local function putBack(backup)
		for _, p in list do
			local d, old = PlayerData.Get(p), Http:JSONDecode(backup[p.Name])
			for key in table.clone(d) do if old[key] == nil then d[key] = nil end end
			for key, value in old do d[key] = value end
			PlayerData.SaveNow(p)
		end
		task.wait(8)
	end
	local ranThrough, problem = xpcall(function()
	if phase == 1 then
		for m, id in M.order do
			local shops = visit(function() return id end)
			local opened, ids = 0, {}
			for i in list do local s = shops[i] if s and s.products then opened += 1 ids[s.sessionId] = true end end
			local distinct = 0 for _ in ids do distinct += 1 end
			check(`{id}: {count} players open it at once, each with their own session`, opened == count and distinct == count, `{opened} {distinct}`)
			if opened < count then continue end
			local same = true
			for i = 2, count do for k, x in shops[1].products do local y = shops[i].products[k] same = same and y.productId == x.productId and y.stock == x.stock and y.price == x.price end end
			check(`{id}: everyone starts with the same shelf`, same)
			-- one of everything, everyone at the same moment
			local bad = {}
			for _, x in shops[1].products do
				local cash, had = {}, {}
				for i, p in list do cash[i], had[i] = PlayerData.Get(p).cash, own(p, x) end
				local r = all(function(p, i) return buy(p, shops[i], x) end)
				for i, p in list do
					local paid = cash[i] - PlayerData.Get(p).cash
					if r[i].code ~= "Purchased" or r[i].stock ~= x.stock - 1 or own(p, x) ~= had[i] + 1 or paid > x.price or paid < x.price - 50 then table.insert(bad, `{x.registryId} {p.Name} {r[i].code or r[i].problem} {r[i].stock}/{x.stock} paid {paid}/{x.price}`) end
				end
				task.wait(0.4)
			end
			check(`{id}: all {#shops[1].products} products bought by all {count} at the same moment, one unit and one charge each`, #bad == 0, table.concat(bad, "; "))
			-- player m empties the first shelf; the others keep theirs
			local first, buyer = shops[1].products[1], list[(m - 1) % count + 1]
			local bi = (m - 1) % count + 1
			for _ = 2, first.stock do buy(buyer, shops[bi], first) task.wait(0.4) end
			local gone = buy(buyer, shops[bi], first)
			local left = {}
			for i, p in list do left[i] = ask(p, "ShopView", { sessionId = shops[i].sessionId }).view.products[1].stock end
			local fine = gone.code == "SOLD_OUT"
			for i in list do fine = fine and left[i] == (if i == bi then 0 else first.stock - 1) end
			check(`{id}: one player sells it out, the other {count - 1} keep their stock`, fine, `{gone.code} {table.concat(left, ",")} of {first.stock}`)
			local other = list[bi % count + 1]
			local cash = PlayerData.Get(buyer).cash
			check(`{id}: nobody buys through another player's shop`, buy(other, shops[bi], first).ok ~= true and PlayerData.Get(buyer).cash >= cash)
		end
		-- everyone in a different shop at the same time
		local apart = visit(function(i) return M.order[(i - 1) % #M.order + 1] end)
		local before = {}
		for i, p in list do before[i] = if apart[i] and apart[i].products then own(p, apart[i].products[2]) else -1 end
		local r = all(function(p, i) return buy(p, apart[i], apart[i].products[2]) end)
		local fine = true
		for i, p in list do fine = fine and (r[i].code == "Purchased" and own(p, apart[i].products[2]) == before[i] + 1 or r[i].code == "SOLD_OUT" and own(p, apart[i].products[2]) == before[i]) end
		check("everyone in a different shop at the same time", fine, Http:JSONEncode(r))

		-- the 48 places, with the real inventory: a full bag refuses a new kind, never a known one
		local p1 = list[1]
		local d, view = PlayerData.Get(p1), Inventory.Get(p1, "All")
		check("the real inventory has 48 places and holds every product of the four shops", view.capacity == 48 and view.usedSlots >= 23 and view.freeSlots == 48 - view.usedSlots, `{view.usedSlots}/{view.capacity}`)
		table.insert(lines, `INFO {p1.Name} owns {view.usedSlots} kinds`)
		local shop = visit(function() return "Mori" end)[1]
		local a, b = shop.products[2], shop.products[6]
		local store = d.inventory.items
		check("a product to test with", a.kind == "BattleItem" and a.stock > 0, `{a.registryId} {a.stock}`)
		local kept = store[a.registryId]
		store[a.registryId] = nil
		local real = Config.Inventory.capacity
		local full = pcall(function() Config.Inventory.capacity = Inventory.Get(p1, "All").usedSlots end)
		if full then
			local cash = d.cash
			local no = buy(p1, shop, a)
			check("full bag: a new kind is refused, nothing charged", no.code == "InventoryFull" and d.cash >= cash and store[a.registryId] == nil, no.code)
			local n = own(p1, b)
			local yes = buy(p1, shop, b)
			check("full bag: one more of a known kind still fits", yes.code == "Purchased" and own(p1, b) == n + 1 or b.stock == 0, `{b.registryId} {yes.code}`)
			Config.Inventory.capacity = real
		else table.insert(lines, "INFO the configuration is frozen: full bag not simulated here") end
		store[a.registryId] = kept

		-- can another player push a shopper out of reach?
		local root = run.roots.Mori
		stand(list[1], (count + 1) / 2, "Mori") task.wait(1.5)
		local victim = open(list[1], "Mori")
		local from = p1.Character:GetPivot().Position
		local dir = (Vector3.new(from.X, 0, from.Z) - Vector3.new(root.Position.X, 0, root.Position.Z)).Unit
		list[2].Character:PivotTo(CFrame.lookAt(from - dir * 3, from)) task.wait(0.5)
		cmd:InvokeClient(list[2], "walk", dir, 6)
		task.wait(1.5)
		local moved = (p1.Character:GetPivot().Position - from).Magnitude
		local still = run.adapter.sessions.byPlayer[p1] ~= nil
		table.insert(lines, `INFO pushed for 6 s by another player: moved {math.round(moved * 10) / 10} studs, shop open {still}, was open {victim ~= nil}`)

		for i, p in list do
			local e = { cash = PlayerData.Get(p).cash, bought = Http:JSONEncode(PlayerData.Get(p).npcShop.bought), kinds = Inventory.Get(p, "All").usedSlots }
			out.expect[p.Name] = e
		end
		local saved = until_(40, function()
			for _, p in list do local c = PlayerData.GetCommitted(p) if not (c and c.npcShop and flat(c.npcShop.bought) == flat(Http:JSONDecode(out.expect[p.Name].bought))) then return false end end
			return true
		end)
		check(`all {count} profiles are saved with their purchases`, saved)
		out.expect.rotation = run.adapter.shop:restock().rotationKey
		out.expect.last = { id = "again", product = nil }
	else
		local e = carried.expect
		for _, p in list do
			local x, d = e[p.Name], PlayerData.Get(p)
			check(p.Name .. ": stock used, Cash and items came back on the new server", d.npcShop ~= nil and flat(d.npcShop.bought) == flat(Http:JSONDecode(x.bought)) and d.cash >= x.cash and Inventory.Get(p, "All").usedSlots == x.kinds, `{d.cash}/{x.cash} {Inventory.Get(p, "All").usedSlots}/{x.kinds}`)
		end
		if run.adapter.shop:restock().rotationKey == e.rotation then
			local shops = visit(function() return "GnomBert" end)
			local left = {}
			for i in list do left[i] = shops[i] and shops[i].products and shops[i].products[1].stock or -1 end
			check("rejoining does not refill a personal shelf: player 1 still sold out, the others not", left[1] == 0 and left[2] > 0 and left[2] == left[count], table.concat(left, ","))
			local cash = PlayerData.Get(list[1]).cash
			check("and buys nothing", buy(list[1], shops[1], shops[1].products[1]).code == "SOLD_OUT" and PlayerData.Get(list[1]).cash >= cash)
		else table.insert(lines, "INFO the shops restocked between the two servers; stock not compared") end
	end
	end, debug.traceback)
	run.stop()
	if not ranThrough then
		check("ran to the end", false, problem)
		putBack(if phase == 1 then out.backup else carried.backup)
		out.backup = nil
	elseif phase == 2 then
		putBack(carried.backup)
		local back = true
		for _, p in list do back = back and (PlayerData.GetCommitted(p).npcShop ~= nil) == (Http:JSONDecode(carried.backup[p.Name]).npcShop ~= nil) end
		check("test profiles put back", back)
	end
	out.passed, out.failed, out.lines = passed, failed, lines
	return out
end

return Test
