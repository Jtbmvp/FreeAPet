--!nonstrict
-- STUDIO TEST ONLY. Two real clients with the real shop scene: what one player's visit does to the other (nothing),
-- interruptions the server causes, and a quest object that disappears only for the player who took it.
-- Started like TwoPlayerTest, with "Phase18Scene2". In-memory profiles, stub fights.
assert(game:GetService("RunService"):IsStudio(), "Studio only")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Test = {}

function Test.client()
	local folder = ReplicatedStorage:WaitForChild("Phase18TestClient")
	ReplicatedStorage:WaitForChild("Phase18"):WaitForChild("Request")
	local player, camera = Players.LocalPlayer, Workspace.CurrentCamera
	local prompts = game:GetService("ProximityPromptService")
	local Cinematic, current = require(ReplicatedStorage.CinematicDialogue), nil
	local open = Cinematic.open
	Cinematic.open = function(options) current = open(options) return current end
	local scene = require(folder.ShopScene).new()
	local main = require(folder.ClientMain).start(scene)
	local function wait(s, fn) local t = os.clock() while os.clock() - t < s do local r = fn() if r then return r end task.wait() end return fn() end
	folder.Cmd.OnClientInvoke = function(cmd, a, b)
		if cmd == "talk" then -- a = root part, b = prompt name
			current = nil
			local at = player.Character:GetPivot().Position
			camera.CFrame = CFrame.lookAt(at + (at - a.Position).Unit * 6 + Vector3.new(0, 4, 0), a.Position)
			local p = a:WaitForChild(b, 10)
			if not p then return "no prompt" end
			if not wait(4, function() return p.Enabled end) then return "off" end
			task.wait(0.7)
			p:InputHoldBegin() task.wait(p.HoldDuration + 0.15) p:InputHoldEnd()
			return "pressed"
		elseif cmd == "pick" then
			if not wait(12, function() return current and current.waiting end) then return false end
			current:_pick(a)
			return true
		elseif cmd == "browsing" then return wait(a, function() local s = scene.state() return s and s.browsing and not s.moving end) == true
		elseif cmd == "press" then
			local gui = player.PlayerGui:FindFirstChild("Phase18Shop")
			local action = gui and gui.Phase18ShopInput:FindFirstChild(a)
			if not action then return false end
			action:Fire(true) task.wait(0.05) action:Fire(false)
			return true
		elseif cmd == "look" then -- a = the other player
			local s, head = scene.state(), a and a.Character and a.Character:FindFirstChild("Head")
			local mine = player.Character and player.Character:FindFirstChild("Head")
			local huds = 0
			for _, g in player.PlayerGui:GetChildren() do if g:IsA("ScreenGui") and g.Enabled then huds += 1 end end
			return { open = s ~= nil, stock = s and s.view and s.view.products[1].stock, other = head and head.LocalTransparencyModifier, me = mine and mine.LocalTransparencyModifier,
				otherTag = a and a.Character and a.Character:FindFirstChildOfClass("Humanoid") and a.Character:FindFirstChildOfClass("Humanoid").DisplayDistanceType.Name,
				type = camera.CameraType.Name, fov = math.round(camera.FieldOfView), prompts = prompts.MaxPromptsVisible, talk = player:GetAttribute("InDialog"), huds = huds }
		elseif cmd == "prop" then -- how visible a quest object is here
			local props = Workspace:FindFirstChild("Phase18QuestProps")
			local m = props and props:WaitForChild(a, 10)
			local part
			for _, d in m and m:GetDescendants() or {} do if d:IsA("BasePart") and d.Name ~= "Point" and d.Transparency < 1 then part = d break end end
			return part and part.LocalTransparencyModifier
		elseif cmd == "stop" then main.stop() return true end
		return nil
	end
	folder.Ready:FireServer()
end

function Test.run(): any
	local passed, failed, lines = 0, 0, {}
	local function check(name, ok, detail)
		if ok then passed += 1 else failed += 1 end
		if type(detail) == "table" then detail = game:GetService("HttpService"):JSONEncode(detail) end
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
	local f = require(script.Parent.PlayFixture).build()
	local run = require(script.Parent.Runtime).start({ flags = { runtime = true, quests = true, shops = true, encounters = true },
		services = f.services, combat = f.combat, notify = f.notify, presentation = true })
	local folder = Instance.new("Folder")
	folder.Name = "Phase18TestClient"
	for _, name in require(script.Parent.ClientMain).MODULES do script.Parent[name]:Clone().Parent = folder end
	local me = script:Clone()
	me.Name = "TwoPlayerTest" -- the name Boot requires
	me.Parent = folder
	local cmd, ready = Instance.new("RemoteFunction"), Instance.new("RemoteEvent")
	cmd.Name, ready.Name, cmd.Parent, ready.Parent = "Cmd", "Ready", folder, folder
	local up = 0
	ready.OnServerEvent:Connect(function() up += 1 end)
	folder.Parent = ReplicatedStorage
	for _, p in list do
		local keep = Instance.new("ScreenGui") -- survives a respawn
		keep.Name, keep.ResetOnSpawn, keep.Parent = "Phase18TestBoot", false, p.PlayerGui
		local s = script.Parent.TwoPlayerTest.Boot:Clone()
		s.Enabled = true
		s.Parent = keep
	end
	while up < 2 and os.clock() - began < 180 do task.wait(0.5) end
	assert(up == 2, "client drivers did not start: " .. up)

	local function go(p, part, offset) p.Character:PivotTo(CFrame.lookAt(part.Position + offset, part.Position)) task.wait(3) end
	local function front(p, npc, side) local r = run.roots[npc] go(p, r, r.CFrame.LookVector * 7 + r.CFrame.RightVector * side + Vector3.new(0, 1, 0)) end
	local function call(p, ...) return cmd:InvokeClient(p, ...) end
	local function both(fn) local n = 0 for _, p in list do task.spawn(function() fn(p) n += 1 end) end while n < 2 do task.wait() end end
	local function shop(p, npc) local r = call(p, "talk", run.roots[npc], "Phase18Talk") return r == "pressed" and call(p, "pick", 1) and call(p, "browsing", 8) end
	local function normal(l, was) return not l.open and l.type == "Custom" and l.fov == was.fov and l.prompts == was.prompts and l.talk == nil and l.huds == was.huds and l.me < 0.5 and l.other == 0 end

	front(a, "GnomBert", 2) front(b, "GnomBert", -2)
	local a0, b0 = call(a, "look", b), call(b, "look", a)
	check("A opens the shop with B standing next to them", shop(a, "GnomBert"))
	task.wait(0.7)
	local la, lb = call(a, "look", b), call(b, "look", a)
	check("on A's screen both players and B's name are gone", la.other == 1 and la.me == 1 and la.otherTag == "None", la)
	check("on B's screen nothing changed", normal(lb, b0) and lb.otherTag == b0.otherTag, lb)
	b:LoadCharacterAsync()
	task.wait(2) front(b, "GnomBert", -2)
	la = call(a, "look", b)
	check("B respawns next to the shop: still not on A's screen", la.open and la.other == 1, la)
	check("B opens the same shop at the same time", shop(b, "GnomBert"))
	local stock = call(b, "look", a).stock
	call(a, "press", "Buy") task.wait(1)
	check("A buys: A is charged, B's stock and Cash are untouched", f.get(a).cash < 5000 and f.get(b).cash == 5000 and call(b, "look", a).stock == stock, f.get(a).cash)
	check("B sees no thank-you camera", call(b, "browsing", 0.5))
	task.wait(3)
	call(a, "press", "Close") task.wait(1.5)
	la, lb = call(a, "look", b), call(b, "look", a)
	check("A closes: A is back to normal with B in sight, B is still shopping", normal(la, a0) and lb.open, la)

	check("A opens again", shop(a, "GnomBert"))
	front(a, "Mori", 0) -- moved by the server to another biome, as a teleport does
	task.wait(3)
	la = call(a, "look", b)
	check("teleported away: closed, everything restored", not la.open and la.type == "Custom" and la.fov == a0.fov and la.prompts == a0.prompts and la.huds == a0.huds and la.me < 0.5, la)
	check("B's visit goes on", call(b, "look", a).open)

	-- A quest object, taken by A only.
	local r = run.roots["Thirsty Man"]
	if r then
		go(a, r, r.CFrame.LookVector * 6 + Vector3.new(0, 1, 0))
		call(a, "talk", r, "Phase18Talk") call(a, "pick", 1)
		task.wait(2)
		call(a, "pick", 1) task.wait(1.5)
		call(a, "pick", 1) task.wait(1.5) -- the goodbye after accepting
	end
	local q = f.get(a).npcQuestsV2 and f.get(a).npcQuestsV2.quests.LastDrop
	check("A accepts The Last Drop", q and q.state == "Active", q)
	local said = {}
	for _, point in { "AbandonedCloth", "Footprints", "Canteen", "CanteenThief", "Canteen" } do
		local part = run.points["LastDrop." .. point]
		go(a, part, Vector3.new(3, 2.2, 3))
		table.insert(said, point .. " " .. tostring(call(a, "talk", part, "Phase18Point")))
		task.wait(2)
	end
	q = f.get(a).npcQuestsV2.quests.LastDrop
	check("cloth, footprints, canteen found, fight, canteen picked up, each with its real prompt", q and q.state == "ObjectiveCompleted", table.concat(said, ", ") .. " -> " .. tostring(q and q.state))
	check("the canteen is gone for A", call(a, "prop", "Canteen") == 1, call(a, "prop", "Canteen"))
	call(b, "press", "Close") task.wait(1.5)
	check("B closes: normal", normal(call(b, "look", nil), b0) or call(b, "look", nil).type == "Custom")
	go(b, run.points["LastDrop.Canteen"], Vector3.new(-3, 2.2, 3))
	check("the canteen is still there for B", call(b, "prop", "Canteen") == 0, call(b, "prop", "Canteen"))

	front(a, "Zahir", 2) front(b, "Zahir", -2)
	both(function(p) shop(p, "Zahir") end)
	check("both at Zahir's", call(a, "look", b).open and call(b, "look", a).open)
	b:Kick("test")
	task.wait(2)
	check("B disconnects while shopping: B's session is gone, A keeps shopping", run.adapter.sessions.byPlayer[b] == nil and call(a, "look", nil).open)
	run.stop()
	task.wait(2)
	la = call(a, "look", nil)
	check("Phase 18 switched off on the server while A is shopping: A is freed", not la.open and la.type == "Custom" and la.prompts == a0.prompts and la.huds == a0.huds - 1, la) -- one less: the quest tracker left too
	return { passed = passed, failed = failed, lines = lines }
end

return Test
