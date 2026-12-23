--!nonstrict
-- Studio Play test, run by AudioPlayTest.server() as a real LocalScript, so it shares the game's own modules. The
-- result is in the StringValue PlayerGui.AudioLiveResult.
if not game:GetService("RunService"):IsStudio() then return end
local RS, SoundService = game:GetService("ReplicatedStorage"), game:GetService("SoundService")
local player = game:GetService("Players").LocalPlayer
local passed, failed, lines = 0, 0, {}
local function check(name, ok, detail)
	if ok then passed += 1 else failed += 1 table.insert(lines, `FAIL {name} {detail or ""}`) end
end
local function publish()
	local v = Instance.new("StringValue")
	v.Name, v.Value = "AudioLiveResult", `{passed}/{failed}\n{table.concat(lines, "\n")}`
	v.Parent = script.Parent
end
local ok, err = xpcall(function()
	local F = RS.Shared:WaitForChild("Audio", 10)
	local Sfx = require(RS.Shared.Sfx)
	-- what the IslandMusic patch does: the old player steps aside
	local old = player.PlayerScripts:WaitForChild("IslandMusic", 10)
	old.Enabled = false
	for _, s in SoundService:GetChildren() do if s:IsA("Sound") and string.find(s.Name, "^Music_") then s:Destroy() end end
	local function songs()
		local out = {}
		local muted = SoundService:FindFirstChild("AudioTestMuted") -- AudioPlayTest runs next to this one with its own music
		for _, s in SoundService:GetDescendants() do if s:IsA("Sound") and not (muted and s.SoundGroup and s.SoundGroup:IsDescendantOf(muted)) and s.IsPlaying and string.find(s.Name, "^Music_") then table.insert(out, s.Name) end end
		return out
	end
	local Start = require(F.AudioStart)
	local a = Start.start()
	check("starts once", a ~= nil and Start.start() == a)
	local music, sfx = Sfx.Group("Music"), Sfx.Group("SFX")
	check("uses the game's own volume groups", a.mixer.groups.Music == music and a.mixer.groups.SFX == sfx)
	local seen = {}
	for _, g in SoundService:GetChildren() do if g:IsA("SoundGroup") then seen[g.Name] = (seen[g.Name] or 0) + 1 end end
	check("no second set of groups", seen.Music == 1 and seen.SFX == 1 and seen.UI == 1 and seen.Ambience == 1, `{seen.Music} {seen.SFX} {seen.UI} {seen.Ambience}`)
	local zone = player:GetAttribute("Zone")
	for _, c in { { "Forest", "forest", 1 }, { "Desert", "desert", 1 }, { "Ice", "ice", 1 }, { "Kingdom", "kingdom", 1 }, { "Base", "lobby", 0 }, { "Forest", "forest", 1 } } do
		player:SetAttribute("Zone", c[1]) task.wait(1.9)
		check("island " .. c[1], #songs() == 1 and a.music.current == c[2] and a.voices:Count("ambience") >= c[3], table.concat(songs(), ","))
	end
	-- a battle through the game's own director. Claude 1's sounds, when they are in the game, are the only attack sounds
	local named = RS.Shared.Config:FindFirstChild("BattleSounds")
	local theirs = named ~= nil and require(F.BattleAudio).theirs(require(named))
	local Attack = theirs and require(player.PlayerScripts.Client.Battle.AttackVfx.Audio)
	local function heard(id) -- playing now under the name of this attack, theirs and ours
		local n = 0
		for _, s in SoundService:GetDescendants() do if s:IsA("Sound") and s.IsPlaying and s.Name == "sfx." .. id then n += 1 end end
		return n, a.voices:Count("battle/ability")
	end
	local battle = player.PlayerScripts.Client.Battle
	local d = require(battle.CinematicDirector).new()
	player:SetAttribute("InBattle", true)
	d:begin({ session = 1 })
	d:emit("WildBattleIntro") task.wait(0.1)
	check("battle music and opening", a.music.current == "battle" and a.voices:Count("battle") == (if theirs then 0 else 1), a.voices:Count("battle"))
	for i, id in { "SandWyrm.SandSnap", "Valkyra.CrystalDive", "SpiritWolf.LunarHowl", "Spoutle.Refresh" } do
		local impact, recover = d:action({ abilityId = id, move = "x", critical = i == 2 }, function() return false end)
		task.wait(0.3)
		local voice = Attack and Attack.play(id, 0)
		impact()
		task.wait(0.05)
		local his, ours = heard(id)
		if theirs then
			check(`{id} is heard once: Claude 1's, in the SFX group, none of ours`, his == 1 and ours == 0 and voice.sound.SoundGroup == sfx, `{his} {ours}`)
			Attack.stopAll()
		else check("director plays " .. id, ours >= 2, ours) end
		recover()
		task.wait(0.4)
	end
	d:close() task.wait(0.4)
	check("closing the battle silences it", a.voices:Count("battle") == 0)
	player:SetAttribute("InBattle", nil) task.wait(1.8)
	check("island music is back", #songs() == 1 and a.music.current == "forest", table.concat(songs(), ","))
	-- the live settings switches write the groups
	sfx.Volume = 0 task.wait(0.1)
	check("Sound Effects off is off everywhere", SoundService.UI.Volume == 0 and a.mixer.groups.Ambience.Volume == 0 and music.Volume > 0)
	sfx.Volume = 0.8 task.wait(0.1)
	check("and on again", math.abs(SoundService.UI.Volume - 0.7) < 0.001)
	check("the event stays silent", a.event.play("battle") == false)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Health = 0
		player.CharacterAdded:Wait()
		task.wait(3.5) -- a respawn at the base changes the zone: let the crossfade end
		local home = player:GetAttribute("Zone") == "Base" -- the player comes back at the base, which has no ambience
		local around = a.voices:Count("ambience")
		check("after a respawn one track, and the ambience of the place", #songs() == 1 and require(F.Audio).current == a and (home and around == 0 or not home and around >= 1), `{table.concat(songs(), ",")} ambience {around} zone {player:GetAttribute("Zone")}`)
	end
	local st = a:Stats()
	check("nothing missing", next(st.missing) == nil and next(st.silent) == nil and next(st.unknown) == nil)
	local home = a.env.home
	Start.stop() task.wait(0.3)
	check("stopping leaves nothing", #songs() == 0 and home.Parent == nil and require(F.Audio).current == nil, `{table.concat(songs(), ",")} {home.Parent}`)
	player:SetAttribute("Zone", zone)
end, debug.traceback)
if not ok then check("run", false, err) end
publish()
