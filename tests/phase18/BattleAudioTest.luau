--!nonstrict
-- STUDIO TEST ONLY. One ordinary wild battle through the game's own battle system, with every switch of our audio on
-- next to Claude 1's battle sounds: each attack must be heard once. Test player only; pets and progress are put back.
-- Server: run() -> { passed, failed, lines }. Needs Shared.Audio (the launcher copies the staging there first).
assert(game:GetService("RunService"):IsStudio(), "Studio only")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Test = {}

function Test.client()
	local folder = ReplicatedStorage:WaitForChild("Phase18TestClient")
	local me = Players.LocalPlayer
	local Shared = ReplicatedStorage.Shared
	-- what the IslandMusic patch does: the old player steps aside
	local old = me:WaitForChild("PlayerScripts"):WaitForChild("IslandMusic") old.Enabled = false
	for _, t in SoundService:GetChildren() do if t:IsA("Sound") and string.find(t.Name, "^Music_") then t:Destroy() end end
	local audio = require(Shared.Audio.AudioStart).start()
	local Remotes = require(Shared.Remotes)
	local send, view, count = Remotes.Get("BattleAction"), nil, 0
	Remotes.Get("Battle").OnClientEvent:Connect(function(v) view = v count += 1 end)
	local Director = require(me:WaitForChild("PlayerScripts"):WaitForChild("Client"):WaitForChild("Battle"):WaitForChild("CinematicDirector"))
	local Capsule = require(me.PlayerScripts.Client.Battle.CapsulePresentation)
	local acts, phases, capsules, ours, groups = {}, {}, {}, 0, {}
	local now = nil
	-- every sound that starts, by name, while an action runs
	local function watch(s)
		if not s:IsA("Sound") then return end
		local last = 0
		local function started()
			if os.clock() - last < 0.05 then return end -- told twice about the same start
			last = os.clock()
			local name = s.Name
			if string.find(name, "^sfx%.") or string.find(name, "^battle%.") then
				groups[s.SoundGroup and s.SoundGroup.Name or "none"] = true
				if now then now.heard[name] = (now.heard[name] or 0) + 1 end
				table.insert(phases, name)
			end
		end
		s.Played:Connect(started)
		if s.IsPlaying then started() end -- it began before we could listen
	end
	for _, s in SoundService:GetDescendants() do watch(s) end
	SoundService.DescendantAdded:Connect(watch)
	Director.Cue:Connect(function(_, _, phase, e)
		if phase == "ActionStart" and type(e) == "table" then now = { id = e.abilityId, heard = {} } if e.move and e.abilityId then table.insert(acts, now) end end
		ours = math.max(ours, audio.voices:Count("battle/ability"))
	end)
	Capsule.Cue:Connect(function(_, name) table.insert(capsules, name) end)
	local function act(a) a.session, a.turn = view.session, view.turn send:FireServer(a) end
	folder.Cmd.OnClientInvoke = function(cmd, a)
		if cmd == "fight" then
			local stop, thrown, turns = os.clock() + a, false, 0
			while os.clock() < stop do
				if view and view.result then break end
				if view and view.turn then
					local seen = count
					if view.prompt == "act" and turns >= 3 and not thrown then
						thrown = true
						act({ kind = "capsule", capsuleId = "Basic", targetId = view.wild.id })
					elseif view.prompt == "act" then
						local usable = {}
						for i, m in view.mine.moves do if m.enabled then table.insert(usable, i) end end
						act(if #usable > 0 then { kind = "move", index = usable[turns % #usable + 1] } else { kind = "pass" })
						turns += 1
					else act({ kind = "pass" }) end
					local t = os.clock()
					while count == seen and os.clock() - t < 3 do task.wait(0.1) end
					task.wait(5)
				else task.wait(0.2) end
			end
			task.wait(2)
			local list = {}
			for _, x in acts do local h = {} for n, k in x.heard do h[n] = k end table.insert(list, { id = x.id, heard = h }) end
			return { result = view and view.result, acts = list, ours = ours, groups = groups, capsules = capsules, names = phases, thrown = thrown, turns = turns }
		end
		if cmd == "music" then local out = {} for _, s in SoundService:GetDescendants() do if s:IsA("Sound") and s.IsPlaying and string.find(s.Name, "^Music_") then table.insert(out, s.Name) end end return out end
		if cmd == "mute" then
			local Sfx = require(Shared.Sfx)
			local g = Sfx.Group("SFX") g.Volume = 0 task.wait(0.2)
			local same = SoundService.SFX == g and SoundService.UI.Volume == 0
			g.Volume = 0.8
			return same
		end
		return nil
	end
	folder.Ready:FireServer()
end

local function copy(v) if type(v) ~= "table" then return v end local t = {} for k, x in v do t[k] = copy(x) end return t end

function Test.run(): any
	local passed, failed, lines = 0, 0, {}
	local function check(name, ok, detail)
		if ok then passed += 1 else failed += 1 end
		table.insert(lines, (if ok then "PASS " else "FAIL ") .. name .. (if ok then "" else " :: " .. tostring(detail)))
	end
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local Animals, Home, Team, Data, Battle = require(Services.AnimalService), require(Services.HomeService), require(Services.TeamService), require(Services.PlayerDataService), require(Services.BattleService)
	local t = os.clock()
	local p
	repeat task.wait(0.5) p = Players:GetPlayers()[1] until p and Data.IsReady(p) and p.Character and p.Character:FindFirstChild("HumanoidRootPart") or os.clock() - t > 120
	assert(p and p.UserId < 0, "only for Studio test players")
	task.wait(4)
	local d = Data.Get(p)
	local kept, team, made = {}, Team.GetTeam(p), {}
	for k, v in d do if k ~= "animals" then kept[k] = copy(v) end end
	local owned = {} for id in d.animals do owned[id] = true end
	local ok, err = xpcall(function()
		if #d.starters.choices == 0 then d.starters.choices[1], d.starters.capsulesGranted = "Spoutle", true end
		d.capsules = math.max(5, d.capsules)
		local function own(species, biome, level)
			local r
			for _ = 1, 20 do r = Animals.SpawnWild(biome, species) if r then break end task.wait(0.5) end
			assert(r, "no spot")
			r.level = level r.origin = { ownerUserId = p.UserId, ownerName = p.DisplayName, capturedAt = os.time(), place = "Debug" }
			Animals.Rescale(r) assert(Home.Receive(p, r), "not received") Home.SaveCaught(p, r) table.insert(made, r)
			return r
		end
		Team.Replace(p, { own("EmberLizard", "Desert", 14) })
		task.wait(2)
		local folder = Instance.new("Folder") folder.Name = "Phase18TestClient"
		local mine = script:Clone() mine.Name, mine.Parent = "TwoPlayerTest", folder
		local cmd, ready = Instance.new("RemoteFunction"), Instance.new("RemoteEvent")
		cmd.Name, ready.Name, cmd.Parent, ready.Parent = "Cmd", "Ready", folder, folder
		local up = false ready.OnServerEvent:Connect(function() up = true end)
		folder.Parent = ReplicatedStorage
		local s = script.Parent.TwoPlayerTest.Boot:Clone() s.Enabled = true s.Parent = p.PlayerGui
		local began = os.clock() while not up and os.clock() - began < 45 do task.wait(0.25) end
		assert(up, "client did not start")
		local wild
		for _ = 1, 20 do wild = wild or Animals.SpawnWild("Forest", "TwilightGolem") if wild then break end task.wait(0.5) end -- the island may be full for a moment
		assert(wild, "no wild pet")
		wild.level = 16 Animals.Rescale(wild)
		local function approach() -- a wild pet walks about, and one that sees the player may run
			p.Character:PivotTo(wild.model:GetPivot() * CFrame.new(0, 2, -(Animals.Radius(wild.model) + 5)))
			task.wait(0.5)
		end
		approach() task.wait(2)
		check("one island track before the battle", #cmd:InvokeClient(p, "music") == 1, table.concat(cmd:InvokeClient(p, "music"), ","))
		for _ = 1, 10 do
			approach() Battle.Begin(p, wild)
			if Battle.IsBattling(p) then break end
		end
		local gap = (p.Character:GetPivot().Position - wild.model:GetPivot().Position).Magnitude
		check("an ordinary wild battle starts", Battle.IsBattling(p), `{wild.state} {math.round(gap)} studs, team {#Team.GetTeam(p)} {Team.GetTeam(p)[1] and Team.GetTeam(p)[1].state}`)
		local r = cmd:InvokeClient(p, "fight", 110)
		check("it was fought for real", #r.acts >= 4, `{#r.acts} attacks, result {r.result}`)
		local wrong = {}
		for _, x in r.acts do
			local name, total = "sfx." .. x.id, 0
			for n, k in x.heard do if string.find(n, "^sfx%.") then total += k end end
			if x.heard[name] ~= 1 or total ~= 1 then local h = {} for n, k in x.heard do table.insert(h, n .. "x" .. k) end table.insert(wrong, `{x.id}: {table.concat(h, " ")}`) end
		end
		check(`each of the {#r.acts} attacks is heard once, with Claude 1's sound`, #wrong == 0, table.concat(wrong, "; "))
		check("none of our own attack sounds", r.ours == 0, r.ours)
		local g = {} for n in r.groups do table.insert(g, n) end
		check("all of Claude 1's sounds are in the SFX group", #g == 1 and g[1] == "SFX", table.concat(g, ","))
		local count = {} for _, n in r.names do count[n] = (count[n] or 0) + 1 end
		check("the start of the battle and FIGHT are heard once", count["battle.battleStart"] == 1 and count["battle.fight"] == 1, `{count["battle.battleStart"]} {count["battle.fight"]}`)
		local throws = 0 for _, n in r.capsules do if n == "Throw" then throws += 1 end end
		check("each capsule throw is heard once", (count["battle.capsuleThrow"] or 0) == throws, `{count["battle.capsuleThrow"]} of {throws}`)
		check("Sound Effects off silences the group they use, and the interface", cmd:InvokeClient(p, "mute"))
		table.insert(lines, `INFO result {r.result}, turns {r.turns}, capsule thrown {r.thrown}: {table.concat(r.capsules, ",")}`)
		table.insert(lines, "INFO sounds in order: " .. table.concat(r.names, ", "))
		if Battle.IsBusy(p) then Battle.Cancel(p) end
		local w = os.clock() while Battle.IsBusy(p) and os.clock() - w < 30 do task.wait(0.25) end task.wait(3)
		check("one track again after the battle", #cmd:InvokeClient(p, "music") == 1, table.concat(cmd:InvokeClient(p, "music"), ","))
	end, debug.traceback)
	if not ok then check("ran to the end", false, err) end
	Team.Replace(p, team)
	for id in d.animals do
		if not owned[id] then local r = Animals.Get(id) if r and Home.GiveAway(p, r) then Animals.Remove(r) else table.insert(lines, "INFO a test pet stayed in the test save") end end
	end
	for k in d do if k ~= "animals" and kept[k] == nil then d[k] = nil end end
	for k, v in kept do d[k] = v end
	Data.SaveNow(p)
	task.wait(4)
	return { passed = passed, failed = failed, lines = lines }
end

return Test
