--!nonstrict
-- STUDIO TEST ONLY. One player in Play: the real client presentation at the four real shops, in-memory profile.
-- Server: MerchantSceneTest.server(). Then on the client: MerchantSceneTest.client() -> { passed, failed, lines }.
-- Presses go through the scene's own InputActions; the dialogue is the real one, its first answer picked by code.
assert(game:GetService("RunService"):IsStudio(), "Studio only")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Test = {}

function Test.server(): any
	local P = script.Parent
	local player = Players:GetPlayers()[1]
	local f = require(P.PlayFixture).build()
	local flags = { runtime = true, quests = true, shops = true, encounters = true }
	local run = require(P.Runtime).start({ flags = flags, services = f.services, combat = f.combat, notify = f.notify, presentation = true })
	local Rotation, Catalogue = require(P.StockRotation), require(P.MerchantCatalogues)
	local shop, normal = run.adapter.shop, run.adapter.shop.compiled
	local folder = Instance.new("Folder")
	folder.Name = "Phase18TestClient"
	for _, name in require(P.ClientMain).MODULES do P[name]:Clone().Parent = folder end
	script:Clone().Parent = folder
	local cmd = Instance.new("RemoteFunction")
	cmd.Name, cmd.Parent, folder.Parent = "Cmd", folder, ReplicatedStorage
	local clock = shop.deps.now
	cmd.OnServerInvoke = function(_, what, a)
		local data = f.get(player)
		if what == "visit" then
			local r = run.roots[a]
			local at = r.Position + r.CFrame.LookVector * 7 + Vector3.new(0, 1.5, 0)
			player.Character:PivotTo(CFrame.lookAt(at, Vector3.new(r.Position.X, at.Y, r.Position.Z)))
			return r
		elseif what == "stock" then -- "all": every product in stock; "none": nothing; else the real chances
			local copy = table.clone(Catalogue)
			copy.catalogues = {}
			for id, rows in Catalogue.catalogues do
				copy.catalogues[id] = {}
				for i, row in rows do local c = table.clone(row) c.probability = if a == "all" then 1 else 0 if a == "none" then c.guaranteed = false end copy.catalogues[id][i] = c end
			end
			shop.compiled = if a == "all" or a == "none" then Rotation.compile(copy) else normal
		elseif what == "cash" then data.cash = a
		elseif what == "starter" then data.starters = if a == false then { choices = {}, capsulesGranted = false } else nil return #f.notes > 0 and f.notes[#f.notes]
		elseif what == "profile" then
			local n = 0
			for _, c in data.inventory.items do n += c end
			for _, c in data.capsuleInventory or {} do n += if type(c) == "number" then c else 0 end
			return { cash = data.cash, items = n, session = run.adapter.sessions.byPlayer[player] ~= nil }
		elseif what == "far" then player.Character:PivotTo(player.Character:GetPivot() + player.Character:GetPivot().LookVector * -60 + Vector3.new(0, 5, 0))
		elseif what == "die" then player.Character.Humanoid.Health = 0
		elseif what == "battle" then player:SetAttribute("InBattle", a) f.busy = a == true
		elseif what == "restock" then
			local ahead = shop:restock().nextRestockAt - Workspace:GetServerTimeNow() + 1
			shop.deps.now = if a then function() return math.floor(Workspace:GetServerTimeNow() + ahead) end else clock
		end
		return true
	end
	return { run = run, fixture = f }
end

function Test.client(only: { string }?, part: string?): any
	local folder = ReplicatedStorage:WaitForChild("Phase18TestClient")
	local cmd, player, prompts = folder:WaitForChild("Cmd"), Players.LocalPlayer, game:GetService("ProximityPromptService")
	local camera = Workspace.CurrentCamera
	local passed, failed, lines = 0, 0, {}
	local function check(name, ok, detail)
		if ok then passed += 1 else failed += 1 end
		table.insert(lines, (if ok then "PASS " else "FAIL ") .. name .. (if ok then "" else " :: " .. tostring(detail)))
	end
	local Cinematic, current = require(ReplicatedStorage.CinematicDialogue), nil
	local open = Cinematic.open
	Cinematic.open = function(options) current = open(options) return current end
	local scene = require(folder.ShopScene).new()
	local main = require(folder.ClientMain).start(scene)
	local function wait(seconds, fn)
		local t = os.clock()
		while os.clock() - t < seconds do
			local r = fn()
			if r then return r end
			task.wait()
		end
		return fn()
	end
	local function still() return wait(5, function() local s = scene.state() return s and s.browsing and not s.moving and not s.busy and not s.visiting end) end
	local function press(name)
		local gui = player.PlayerGui:FindFirstChild("Phase18Shop")
		if not gui then return end
		local action = gui.Phase18ShopInput[name]
		action:Fire(true) task.wait(0.05)
		if action.Parent then action:Fire(false) end
	end
	local function text(name) local g = player.PlayerGui:FindFirstChild("Phase18Shop") local l = g and g:FindFirstChild(name, true) return l and l.Text or "" end
	local function said() local g = player.PlayerGui:FindFirstChild("Phase18Shop") return g and g.Line:FindFirstChild("Text").Text or "" end
	local function world()
		local guis = {}
		for _, g in player.PlayerGui:GetChildren() do if g:IsA("ScreenGui") and g.Enabled and g.Name ~= "ProximityPrompts" and g.Name ~= "TouchGui" then table.insert(guis, g.Name) end end
		table.sort(guis)
		local character = player.Character
		local seen = character and character:FindFirstChild("Head") and character.Head.LocalTransparencyModifier < 0.5
		return `{camera.CameraType.Name} fov {math.round(camera.FieldOfView)} prompts {prompts.MaxPromptsVisible} talk {player:GetAttribute("InDialog")} visible {seen} hud {table.concat(guis, ",")}`
	end
	local function normal(e) return world() == e.before and e.before:find("^Custom fov 70 prompts 16") ~= nil end
	local function enter(id): any
		current = nil
		local root = cmd:InvokeServer("visit", id)
		task.wait(2.5)
		root = root or error("not streamed in")
		local p = root:WaitForChild("Phase18Talk", 10)
		local at = player.Character:GetPivot().Position
		camera.CFrame = CFrame.lookAt(at + (at - root.Position).Unit * 6 + Vector3.new(0, 4, 0), root.Position)
		task.wait(0.7)
		local before, began = world(), os.clock()
		p:InputHoldBegin() task.wait(0.1) p:InputHoldEnd()
		return { before = before, root = root, began = began }
	end
	local function browse(): boolean
		return wait(12, function() return current and current.waiting end) and (function() current:_pick(1) return wait(8, still) end)()
	end
	local M = require(folder.MerchantRegistry)
	local Poses = require(ReplicatedStorage:FindFirstChild("MerchantPoses") or folder.MerchantPoses)
	-- Run from Studio's console this is a second copy of the module, and MerchantIdle's copy would move the same joints.
	-- Run from a LocalScript, as in the game, both share one.
	local other = Players.LocalPlayer:WaitForChild("PlayerScripts"):FindFirstChild("MerchantIdle")
	if other and not Poses.started then other.Enabled = false end

	for _, id in only or M.order do
		cmd:InvokeServer("stock", "all") cmd:InvokeServer("cash", 1000000)
		local e = enter(id)
		local s = wait(2, function() return scene.state() end)
		local bodyHidden = wait(1, function() return player.Character.Head.LocalTransparencyModifier == 1 end)
		check(`{id}: introduction starts, player and HUD out of sight`, s and not s.browsing and bodyHidden and prompts.MaxPromptsVisible == 0, s)
		local model = e.root.Parent
		local shoulder = model:FindFirstChild("Right Shoulder", true)
		local function posed() return Poses.doing(model) end
		local waved = wait(3, function() return posed() == "greet" end)
		local rest = shoulder.Transform
		check(`{id}: greets in person, and the arm really moves`, waved and wait(1.5, function() return select(2, (rest:Inverse() * shoulder.Transform):ToAxisAngle()) > math.rad(25) end))
		wait(6, function() return current end)
		local took = os.clock() - e.began
		check(`{id}: introduction is short ({math.floor(took * 10) / 10} s) and hands over to the dialogue`, current ~= nil and took < 4.5, took)
		check(`{id}: the greeting ends and the stance comes back`, wait(3, function() return not posed() end))
		check(`{id}: dialogue shows the official line`, current and wait(8, function() return current.waiting end) and current.line.Text == M.byId[id].intro, current and current.line.Text)
		current:_pick(1)
		if not wait(8, still) then check(`{id}: shelves open`, false, "never") continue end
		s = scene.state()
		local places = {}
		for i, p in s.view.products do places[i] = p.displayModel:GetPivot() end
		local bad, cuts = {}, s.cuts
		for i, p in s.view.products do
			if i > 1 then press("Next") wait(0.3, function() return scene.state().moving end) wait(3, still) end
			s = scene.state()
			local params = RaycastParams.new()
			params.FilterDescendantsInstances = { player.Character, s.view.shop.Blockers }
			local a, b = camera.CFrame.Position, p.look.WorldPosition
			local hit = Workspace:Raycast(a, (b - a) * 1.3, params)
			while hit and (hit.Instance.Transparency >= 1 or hit.Instance.LocalTransparencyModifier >= 1) do -- not on screen (a wild pet walking by is hidden too)
				params:AddToFilter(hit.Instance)
				hit = Workspace:Raycast(a, (b - a) * 1.3, params)
			end
			if s.index ~= i or (a - p.camera.WorldPosition).Magnitude > 0.05 or camera.CFrame.LookVector:Dot((b - a).Unit) < (if camera.ViewportSize.Y < 700 then 0.985 else 0.999) then table.insert(bad, i .. " framing") end
			if hit and not hit.Instance:IsDescendantOf(p.displayModel) and hit.Distance < (b - a).Magnitude - 1.2 then table.insert(bad, i .. " hidden by " .. hit.Instance:GetFullName()) end
			local about = player.PlayerGui.Phase18Shop.Product.Description
			local low, buyTop = about.AbsolutePosition.Y + about.AbsoluteSize.Y, about.Parent.Buy.AbsolutePosition.Y
			if not about.Visible or #p.description < 6 or about.Text ~= p.description .. (if p.note then " " .. p.note else "") or not about.TextFits or low > buyTop then table.insert(bad, `{i} description "{about.Text}" fits {about.TextFits}`) end
			if text("Title") ~= p.name or not text("Status"):find(`{p.stock} in stock`, 1, true) or not text("Status"):gsub("[,$]", ""):find(tostring(p.price), 1, true) then table.insert(bad, i .. " text " .. text("Title") .. text("Status")) end
		end
		check(`{id}: arrows visit all {#s.view.products} products; name, price, stock and description always shown; nothing in the way`, #bad == 0, table.concat(bad, "; "))
		check(`{id}: every move glides, none jumps`, s.cuts == cuts, s.cuts)
		press("Next") task.wait(0.2)
		check(`{id}: stops at the last product`, scene.state().index == #s.view.products and not scene.state().moving)
		press("Previous") wait(0.3, function() return scene.state().moving end) wait(3, still)
		check(`{id}: back works`, scene.state().index == #s.view.products - 1)
		local moved = false
		for i, p in s.view.products do if places[i] ~= p.displayModel:GetPivot() then moved = true end end
		check(`{id}: no product moved`, not moved)
		local product = player.PlayerGui.Phase18Shop.Product
		press("Cancel") task.wait(0.1) -- nothing to cancel: nothing may happen
		check(`{id}: no Inspect button, and Cancel only when a price is asked`, not product:FindFirstChild("Inspect") and not product.Cancel.Visible and not scene.state().offer and scene.state().browsing)
		local before = text("Restock") task.wait(1.2)
		check(`{id}: time to the next restock is always shown and runs`, before:find("^NEXT RESTOCK %d%d:%d%d:%d%d$") ~= nil and text("Restock") ~= before, before .. text("Restock"))

		-- cheapest without confirmation, then the dearest with it
		local cheap, dear
		for i, p in s.view.products do
			if not p.requiresConfirmation and (not cheap or p.price < s.view.products[cheap].price) then cheap = i end
			if p.requiresConfirmation and (not dear or p.price > s.view.products[dear].price) then dear = i end
		end
		local function goto_(i) while scene.state().index ~= i do press(if scene.state().index < i then "Next" else "Previous") wait(0.3, function() return scene.state().moving end) wait(3, still) end end
		if cheap then
			goto_(cheap)
			local p, was = scene.state().view.products[cheap], cmd:InvokeServer("profile")
			press("Buy")
			local thanked = wait(3, function() return said():find(M.byId[id].thanks, 1, true) end)
			local pose = wait(3, posed)
			check(`{id}: buying gives the merchant's own thank-you and gesture`, thanked and pose and scene.state().visiting, said())
			wait(6, still)
			local now, q = cmd:InvokeServer("profile"), scene.state().view.products[cheap]
			check(`{id}: one unit, charged once, shelf and Cash updated, back at the product`, now.cash == was.cash - p.price and now.items == was.items + 1 and q.stock == p.stock - 1 and scene.state().index == cheap
				and text("Cash"):gsub("[,$]", "") == tostring(now.cash), `{was.cash} {now.cash} {was.items} {now.items} {q.stock}/{p.stock}`)
			check(`{id}: gesture over`, wait(3, function() return not posed() end))
		end
		if dear then
			goto_(dear)
			local p, was = scene.state().view.products[dear], cmd:InvokeServer("profile")
			press("Buy") wait(3, function() return scene.state().offer end)
			check(`{id}: an expensive product asks first, with its real price`, scene.state().offer and text("Status"):gsub("[,$]", ""):find(tostring(p.price), 1, true) and cmd:InvokeServer("profile").cash == was.cash, text("Status"))
			check(`{id}: Confirm and Cancel side by side`, product.Cancel.Visible and product.Buy.AbsolutePosition.X + product.Buy.AbsoluteSize.X <= product.Cancel.AbsolutePosition.X)
			press("Cancel") task.wait(0.1)
			check(`{id}: Cancel buys nothing`, not scene.state().offer and cmd:InvokeServer("profile").cash == was.cash)
			press("Buy") wait(3, function() return scene.state().offer end)
			press("Buy") task.wait(0.2) -- a double press is not a confirmation
			local early = cmd:InvokeServer("profile").cash
			task.wait(0.7)
			press("Buy") wait(3, function() return cmd:InvokeServer("profile").cash ~= was.cash end)
			check(`{id}: confirmed once, bought once`, early == was.cash and cmd:InvokeServer("profile").cash == was.cash - p.price, cmd:InvokeServer("profile").cash)
			wait(6, still)
		end
		cmd:InvokeServer("cash", 0) task.wait(1.5)
		goto_(cheap or 1) press("Buy")
		check(`{id}: without Cash: the shared message, nothing bought`, wait(3, function() return said() == M.messages.InsufficientCash end) and cmd:InvokeServer("profile").cash == 0, said())
		cmd:InvokeServer("cash", 1000000)
		press("Close")
		wait(3, function() return not scene.state() end) task.wait(0.8)
		check(`{id}: Close Shop puts everything back`, normal(e) and not cmd:InvokeServer("profile").session, `{e.before} >>> {world()}`)
	end

	if part == "soak" then -- many visits: nothing may pile up
		local function count()
			local n = 0
			for _, root in { player.PlayerGui, camera, game:GetService("SoundService"), game:GetService("Lighting"), player.PlayerScripts } do n += #root:GetDescendants() end
			return n
		end
		local e = enter("Mori") browse() press("Close") wait(3, function() return not scene.state() end) task.wait(1.5)
		local before, memory = count(), gcinfo()
		for i = 1, 10 do
			enter("Mori")
			local ok = browse()
			for _ = 1, 4 do press("Next") wait(1.5, still) end
			press("Close")
			wait(3, function() return not scene.state() end)
			if not ok then check("visit " .. i, false) end
		end
		task.wait(1.5)
		local after = count()
		check("ten more visits leave no objects behind", math.abs(after - before) <= 5, `{before} -> {after}`)
		check("and everything is as before", normal(e) and not cmd:InvokeServer("profile").session, world())
		table.insert(lines, `INFO objects {before} -> {after}, script memory {memory} -> {gcinfo()} KB`)
	elseif part ~= "shops" then
		cmd:InvokeServer("starter", false)
		local alone = enter("Mori")
		task.wait(2)
		check("no first pet yet: nothing opens, and the player is told why", current == nil and scene.state() == nil and normal(alone) and cmd:InvokeServer("starter", false) == "Choose your first pet first.", world())
		cmd:InvokeServer("starter", true)
		-- Every way a visit can be cut short, at Mori's.
		local first = scene.state
		cmd:InvokeServer("stock", "none")
		local e = enter("Mori")
		task.wait(0.3)
		local again = wait(2, function() return Poses.doing(e.root.Parent) == "greet" and scene.state() ~= nil end)
		wait(6, function() return current end)
		local took = os.clock() - e.began
		check("second visit: greeted again, with a shorter introduction", again and current ~= nil and took < 2.8, `{again} {took}`)
		browse()
		local s = scene.state()
		press("Buy") task.wait(0.2)
		check("unavailable: stays on the shelf, says so, cannot be bought", s.view.products[1].status == "UNAVAILABLE" and s.view.products[1].displayModel.Parent ~= nil and text("Status"):find("UNAVAILABLE") and said() == M.messages.UNAVAILABLE, text("Status") .. said())
		cmd:InvokeServer("stock", "all")
		cmd:InvokeServer("restock", true)
		local key = s.view.rotationKey
		check("restock while browsing: shelves refresh by themselves, with a notice", wait(45, function() return scene.state().view.rotationKey ~= key end) and said():find("New stock") and text("Status"):find("in stock"), said())
		local p = scene.state().view.products[1]
		for _ = 1, p.stock do
			press("Buy") task.wait(0.4)
			if scene.state().offer then task.wait(0.7) press("Buy") end
			wait(6, still) task.wait(0.6)
		end
		press("Buy") task.wait(0.2)
		check("sold out: stays on the shelf, says so, cannot be bought", scene.state().view.products[1].status == "SOLD_OUT" and text("Status"):find("SOLD OUT") and said() == M.messages.SOLD_OUT, text("Status") .. said())
		cmd:InvokeServer("restock", false)
		cmd:InvokeServer("far")
		wait(6, function() return not scene.state() end) task.wait(1)
		check("moved away: the server closes it and the view is back", scene.state() == nil and normal(e), world())

		e = enter("Mori") browse()
		cmd:InvokeServer("battle", true)
		wait(4, function() return not scene.state() end)
		-- The game's battle camera takes over on the InBattle attribute, so the camera type is its business now.
		check("battle: closed at once, controls and field of view given back", scene.state() == nil and prompts.MaxPromptsVisible > 0 and math.round(camera.FieldOfView) == 70, world())
		cmd:InvokeServer("battle", nil) task.wait(2.5)
		check("after the battle the normal camera is back", camera.CameraType == Enum.CameraType.Custom and math.round(camera.FieldOfView) == 70, world())

		e = enter("Mori") browse()
		press("Next") task.wait(0.15) -- in the middle of a move
		cmd:InvokeServer("die")
		wait(4, function() return not scene.state() end)
		check("death in the middle of a move: closed", scene.state() == nil and player.PlayerGui:FindFirstChild("Phase18Shop") == nil)
		local old = player.Character
		wait(12, function() return player.Character and player.Character ~= old and player.Character:FindFirstChild("Head") end) task.wait(2)
		check("after the respawn everything is normal", normal(e), `{e.before} >>> {world()}`)

		e = enter("Zahir") wait(1.5, function() return current end) wait(8, function() return current and current.waiting end)
		if current then current:_pick(2) end -- Goodbye
		task.wait(1.5)
		check("Goodbye: no shop, view back", scene.state() == nil and normal(e), `{e.before} >>> {world()}`)

		e = enter("Mori") browse()
		press("Close") press("Close") press("Buy") press("Next")
		wait(3, function() return not scene.state() end) task.wait(0.8)
		check("hammering the buttons while closing is harmless", normal(e), world())
		e = enter("Mori") browse()
		scene.close("Interrupted") scene.close("Interrupted") scene.close()
		task.wait(1)
		check("closing twice is harmless", scene.state() == nil and normal(e) and not cmd:InvokeServer("profile").session, world())
	end
	main.stop()
	Cinematic.open = open
	return { passed = passed, failed = failed, lines = lines }
end

return Test
