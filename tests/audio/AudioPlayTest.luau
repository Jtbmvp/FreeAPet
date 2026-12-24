--!nonstrict
-- Studio Play tests with real Sound objects; the parts run side by side, about a minute in all.
-- Server: require(..).server(). It copies the modules for the client, and starts AudioLiveTest as a real LocalScript
-- with every audio switch on (in this Play session only).
-- Client: require(ReplicatedStorage.AudioTestCopy.AudioPlayTest).client(soakSeconds?). Muted.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Test = {}
function Test.server()
	local staging = script.Parent
	local copy = staging:Clone()
	copy.Name, copy.Parent = "AudioTestCopy", RS
	local on = staging:Clone()
	on.Name = "Audio"
	on.AudioFlags:Destroy()
	local flags = staging.AudioFlagsAllOn:Clone()
	flags.Name, flags.Parent = "AudioFlags", on
	on.Parent = RS.Shared
	local player = game:GetService("Players"):GetPlayers()[1]
	local live = staging.AudioLiveTest:Clone()
	local holder = Instance.new("ScreenGui") -- survives the respawn in the test
	holder.Name, holder.ResetOnSpawn = "AudioLive", false
	live.Enabled, live.Parent = true, holder
	holder.Parent = player:WaitForChild("PlayerGui")
	return "ready"
end
function Test.client(soakSeconds)
	local r = { passed = 0, failed = 0, lines = {} }
	local function check(name, ok, detail)
		if ok then r.passed += 1 else r.failed += 1 table.insert(r.lines, `FAIL {name} {detail or ""}`) end
	end
	local F = script.Parent
	local Audio, Assets, Cues, Abilities = require(F.Audio), require(F.AudioAssets), require(F.AudioCues), require(F.AbilityAudio)
	local muted = Instance.new("SoundGroup")
	muted.Name, muted.Volume, muted.Parent = "AudioTestMuted", 0, SoundService
	-- each worker has its own groups, so their volumes do not interfere
	local function fresh()
		local groups = {}
		return Audio.new(Audio.realEnv(function(name)
			if not groups[name] then
				local g = Instance.new("SoundGroup")
				g.Name, g.Parent = name, muted
				groups[name] = g
			end
			return groups[name]
		end))
	end
	local function ready(a)
		local stop = os.clock() + 5
		repeat
			task.wait()
			local all = true
			for _, o in a.voices.order do all = all and o.sound.IsLoaded end
		until all or os.clock() > stop
	end
	local function measure(a, seconds)
		local t0, top, first = os.clock(), 0, nil
		while os.clock() - t0 < seconds do
			RunService.RenderStepped:Wait()
			for _, v in a.voices.active do
				local l = v.sound.PlaybackLoudness * v.sound.Volume
				top = math.max(top, l)
				if l > 8 and not first then first = os.clock() - t0 end
			end
		end
		return top, first
	end
	local function sorted(t) local out = {} for k in t do table.insert(out, k) end table.sort(out) return out end
	-- shares a list between workers
	local function spread(list, workers, work)
		local left = workers
		for w = 1, workers do
			task.spawn(function()
				local ok, err = pcall(function()
					local a = fresh()
					for i = w, #list, workers do work(a, list[i]) end
					check(`worker {w}: nothing left playing, all loaded`, #a.voices.active == 0 and next(a.voices.silent) == nil and next(a.voices.missing) == nil, `active {#a.voices.active} silent {next(a.voices.silent)} missing {next(a.voices.missing)}`)
					a:Destroy()
				end)
				if not ok then check("worker", false, err) end
				left -= 1
			end)
		end
		while left > 0 do task.wait() end
	end
	local late, quiet, levels, soft = {}, {}, {}, {}
	local parts = {}
	function parts.assets()
		spread(sorted(Assets.sounds), 12, function(a, name)
			a:Preload({ name })
			ready(a)
			local s = a.voices.order[#a.voices.order].sound
			check("loads: " .. name, s.IsLoaded and math.abs(s.TimeLength - Assets.sounds[name].seconds) < 0.1, s.TimeLength)
		end)
	end
	function parts.abilities()
		spread(sorted(Abilities.entries), 10, function(a, id)
			a:Preload(Abilities.soundsOf(string.match(id, "^[^.]+")))
			ready(a)
			a:PlayBattleSound(id, "hit", { strength = 0.5 })
			local top, first = measure(a, 0.55)
			table.insert(levels, top)
			if top < 20 then table.insert(quiet, `{id}={math.round(top)}`) end
			if not first or first > 0.2 then table.insert(late, `{id}={first and math.round(first * 1000) or "never"}`) end
			a:StopOwnedSounds("battle", 0)
		end)
		table.sort(levels)
		check("every ability is audible", #levels == 140 and #quiet == 0, table.concat(quiet, ", "))
		check("nearly every hit is heard within 0.2 s, all within 0.3 s", #late <= 5, table.concat(late, ", "))
		table.insert(r.lines, `INFO ability hits: loudness {math.round(levels[1])} to {math.round(levels[140])}, middle {math.round(levels[70])}; slower than 0.2 s: {#late} {table.concat(late, ", ")}`)
	end
	function parts.cues()
		spread(sorted(Cues.cues), 8, function(a, id)
			local need = {}
			for _, l in Cues.cues[id].layers do table.insert(need, l.sound) end
			a:Preload(need)
			ready(a)
			a:PlaySound(id)
			local top = measure(a, 0.7)
			if top < 4 then table.insert(soft, `{id}={math.round(top)}`) end
			a:StopOwnedSounds(string.match(id, "^[^.]+"), 0)
		end)
		check("every cue is audible", #soft == 0, table.concat(soft, ", "))
	end
	function parts.music()
		local a = fresh()
		a:PlayMusic("exploration", "forest", { fade = 0.5 })
		local forest = a.music.sounds.forest
		local stop = os.clock() + 10
		repeat task.wait() until forest.IsLoaded or os.clock() > stop
		task.wait(1.5)
		local at = forest.TimePosition
		a:TransitionMusic("combat", "battle", 0.5) task.wait(0.25)
		check("crossfade plays both", forest.IsPlaying and a.music.sounds.battle.IsPlaying)
		task.wait(1)
		check("then one", not forest.IsPlaying and a.music:Playing() == 1)
		a:StopMusic("combat", 0.5) task.wait(1)
		check("the island track continues, not restarts", forest.IsPlaying and forest.TimePosition > at and a.music:Playing() == 1, `{at} -> {forest.TimePosition}`)
		a:Destroy()
	end
	function parts.soak()
		local a = fresh()
		local ids, cues, rounds, most = sorted(Abilities.entries), sorted(Cues.cues), 0, 0
		local stop = os.clock() + (soakSeconds or 45)
		while os.clock() < stop do
			rounds += 1
			a:PlayBattleSound(ids[math.random(#ids)], if rounds % 2 == 0 then "begin" else "hit", {})
			a:PlaySound(cues[math.random(#cues)], { owner = "soak" })
			if rounds % 10 == 0 then a:PlayMusic("combat", "battle", { fade = 0.2 }) elseif rounds % 10 == 5 then a:StopMusic("combat", 0.2) end
			most = math.max(most, #a.voices.active)
			task.wait(0.04)
		end
		a:StopMusic("combat", 0.2)
		task.wait(6)
		check("limits hold under load", most <= 24 and a.music:Playing() == 0, most)
		check("everything ends", a:Stats().active == 0 and a:Stats().pending == 0, a:Stats().active)
		check("Sound objects do not pile up", #a.env.home:GetDescendants() <= 64 + 2, #a.env.home:GetDescendants())
		table.insert(r.lines, `INFO {rounds} rounds, at most {most} at once, {#a.env.home:GetDescendants()} Sound objects kept, dropped {a:Stats().dropped}, replaced {a:Stats().stolen}`)
		a:Destroy()
	end
	local left = 0
	for name, part in parts do
		left += 1
		task.spawn(function()
			local ok, err = pcall(part)
			if not ok then check("part " .. name, false, err) end
			left -= 1
		end)
	end
	while left > 0 do task.wait(0.1) end
	muted:Destroy()
	return r
end
return Test
