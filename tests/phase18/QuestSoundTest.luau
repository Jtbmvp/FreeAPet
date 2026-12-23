--!nonstrict
-- STUDIO TEST ONLY. One player in Play, in-memory profile: quest progress on the server is heard on the client.
-- Server: QuestSoundTest.server(audioStaging). Client: QuestSoundTest.client() -> { passed, failed, lines }.
assert(game:GetService("RunService"):IsStudio(), "Studio only")
local RS = game:GetService("ReplicatedStorage")
local Test = {}
function Test.server(staging)
	local P = script.Parent
	if not RS.Shared:FindFirstChild("Audio") then -- else the installed one is heard, as the player hears it
		local audio = staging:Clone()
		audio.Name = "Audio"
		audio.AudioFlags:Destroy()
		audio.AudioFlagsAllOn.Name = "AudioFlags"
		audio.Parent = RS.Shared
	end
	local player = game:GetService("Players"):GetPlayers()[1]
	local f = require(P.PlayFixture).build()
	local run = require(P.Runtime).start({ flags = { runtime = true, quests = true, shops = false, encounters = false }, services = f.services, combat = f.combat, notify = f.notify })
	local folder = Instance.new("Folder")
	folder.Name = "Phase18TestClient"
	for _, name in require(P.ClientMain).MODULES do P[name]:Clone().Parent = folder end
	script:Clone().Parent = folder
	local cmd = Instance.new("RemoteFunction")
	cmd.Name, cmd.Parent, folder.Parent = "Cmd", folder, RS
	local id = "MissingCatch"
	local function choose(option)
		local root = run.roots[require(P.QuestRegistry).byId[id].npc]
		player.Character:PivotTo(CFrame.new(root.Position + root.CFrame.LookVector * 5 + Vector3.new(0, 1, 0)))
		task.wait(0.5)
		local page = run.adapter.talk:open(player, id)
		return run.adapter.gateway:handle(player, "Choose", { sessionId = page.sessionId, option = option })
	end
	cmd.OnServerInvoke = function(_, what)
		if what == "accept" then return choose("accept").ok ~= false
		elseif what == "win" then -- the objective, as after a won encounter
			local e = f.get(player).npcQuestsV2.quests[id]
			e.state = "ObjectiveCompleted"
			local page = run.adapter.talk:open(player, id)
			run.refresh(player)
			return page ~= nil
		elseif what == "claim" then return choose("claim").ok ~= false end
	end
	return run.refresh ~= nil
end
function Test.client()
	local folder = RS:WaitForChild("Phase18TestClient", 20)
	local r = { passed = 0, failed = 0, lines = {} }
	local function check(name, ok, detail) if ok then r.passed += 1 else r.failed += 1 table.insert(r.lines, `FAIL {name} {detail or ""}`) end end
	local Start = require(RS.Shared.Audio.AudioStart)
	local audio = Start.start()
	local heard, play = {}, audio.PlaySound
	audio.PlaySound = function(self, id, o)
		local handle = play(self, id, o)
		if handle and string.find(id, "^quest%.") then table.insert(heard, id) end
		return handle
	end
	local main = require(folder.ClientMain).start()
	task.wait(1.5)
	check("joining makes no quest sound", #heard == 0, table.concat(heard, ","))
	for i, step in { { "accept", 0 }, { "win", 0 }, { "claim", 1 } } do
		local ok = folder.Cmd:InvokeServer(step[1])
		task.wait(1)
		check(`{step[1]}: {step[2]} quest cues of ours so far`, ok and #heard == step[2] and (step[2] == 0 or heard[1] == "quest.complete"), `{ok} {table.concat(heard, ",")}`)
	end
	if type(main) == "table" and main.stop then main.stop() end
	Start.stop()
	return r
end
return Test
