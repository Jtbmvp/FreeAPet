--!nonstrict
-- Offline tests (Studio, Edit mode): run(folder, loadstring) -> { passed, failed, lines }. Uses a pretend clock and
-- pretend sounds; no save, no player, no live script is touched.
local RS = game:GetService("ReplicatedStorage")
return function(F, loadstring)
	local r = { passed = 0, failed = 0, lines = {} }
	local function check(name, ok, detail)
		if ok then r.passed += 1 else r.failed += 1 table.insert(r.lines, `FAIL {name} {detail or ""}`) end
	end
	local Assets, Cues, Abilities = require(F.AudioAssets), require(F.AudioCues), require(F.AbilityAudio)
	local Audio, Voices, Music, Mixer = require(F.Audio), require(F.AudioVoices), require(F.MusicDirector), require(F.AudioMixer)
	local Battle, World, Event, Settings, Patches = require(F.BattleAudio), require(F.WorldAudio), require(F.EventAudio), require(F.AudioSettings), require(F.AudioPatches)
	local Registry, Items, Capsules = require(RS.Shared.Combat.Registry), require(RS.Shared.Combat.BattleItems), require(RS.Shared.Combat.Capsules)
	-- Our alternative library is for the 140 original attacks. The event's own (Krampus.*) belong to Claude 1, sounds included.
	local original = {}
	for id, a in Registry.abilities do if string.sub(id, 1, 8) ~= "Krampus." then original[id] = a end end

	local function fake()
		local env = { t = 0, queue = {}, sounds = {}, groups = {}, muffled = false, home = Instance.new("Folder") }
		function env.now() return env.t end
		function env.after(seconds, fn)
			local job = { at = env.t + seconds, fn = fn }
			table.insert(env.queue, job)
			return function() job.fn = nil end
		end
		function env.fade(sound, volume, seconds, done)
			env.lastFade = seconds
			return env.after(seconds, function() sound.Volume = volume done() end)
		end
		function env.step(seconds)
			local stop = env.t + seconds
			while true do
				local best
				for _, j in env.queue do if j.fn and j.at <= stop and (not best or j.at < best.at) then best = j end end
				if not best then break end
				env.t = math.max(env.t, best.at)
				local fn = best.fn
				best.fn = nil
				table.remove(env.queue, table.find(env.queue, best))
				fn()
			end
			env.t = stop
		end
		function env.make()
			local s = { IsPlaying = false, IsPaused = false, IsLoaded = true, TimePosition = 0, plays = 0, resumes = 0 }
			function s:Play() s.IsPlaying, s.IsPaused = true, false s.plays += 1 end
			function s:Stop() s.IsPlaying, s.IsPaused = false, false end
			function s:Pause() s.IsPlaying, s.IsPaused = false, true end
			function s:Resume() s.IsPlaying, s.IsPaused = true, false s.resumes += 1 end
			function s:Destroy() s.IsPlaying, s.Parent, s.destroyed = false, nil, true end
			table.insert(env.sounds, s)
			return s
		end
		function env.group(name)
			if not env.groups[name] then
				local g = Instance.new("SoundGroup")
				g.Name, g.Volume = name, Mixer.BASE[name]
				env.groups[name] = g
			end
			return env.groups[name]
		end
		function env.anchor() return Instance.new("Attachment") end
		function env.muffle(on) env.muffled = on end
		function env.heard() -- names of the effects playing now
			local out = {}
			for _, s in env.sounds do if s.IsPlaying and not string.find(s.Name, "^Music_") then table.insert(out, s.Name) end end
			table.sort(out)
			return table.concat(out, ",")
		end
		return env
	end
	local function player(attributes)
		local p = Instance.new("Folder")
		for k, v in attributes or {} do p:SetAttribute(k, v) end
		return p
	end

	-- 1. Library and tables
	for name, on in require(F.AudioFlags) do check("flag off: " .. name, on == false) end
	local ids = {}
	for name, def in Assets.sounds do
		check("asset is sane: " .. name, def.id ~= "" and def.peak > 0 and def.lead >= 0 and def.last > def.lead and def.last <= def.seconds + 0.01 and def.gain >= 0.2 and def.gain <= 2.5)
		check("asset once: " .. name, ids[def.id] == nil, ids[def.id])
		ids[def.id] = name
	end
	local function layersOk(layers)
		for _, l in layers do if not Assets.sounds[l.sound] or l.volume <= 0 or l.volume > 1 or l.speed < 0.5 or l.speed > 2 or l.at < 0 then return false, l.sound end end
		return #layers > 0
	end
	for id, cue in Cues.cues do
		local ok, bad = layersOk(cue.layers)
		check("cue " .. id, ok and cue.priority >= 1 and cue.priority <= 5, bad)
	end
	local count, seen, profiles = 0, {}, {}
	for _, p in Abilities.PROFILES do profiles[p] = true end
	for id, a in original do
		count += 1
		local e = Abilities.entries[id]
		local begin, hit = Abilities.layers(id, "begin", 1), Abilities.layers(id, "hit", 1)
		check("ability has its own entry: " .. id, e ~= nil and e.impact ~= nil and profiles[e.profile] and #hit > 0 and layersOk(hit) and (#begin == 0 or layersOk(begin)))
		local key = e and table.concat({ e.preparation or "", e.movement or "", e.impact or "", e.magic or "", e.tail or "", e.speed }, "|")
		check("ability sounds different: " .. id, key and not seen[key], key and seen[key])
		if key then seen[key] = id end
		if e and a.damage == 0 then check("support profile: " .. id, e.profile == "buff" or e.profile == "healing" or e.profile == "utility", e.profile) end
		if e and a.damage > 0 then check("attack profile: " .. id, e.profile ~= "buff" and e.profile ~= "healing" and e.profile ~= "utility", e.profile) end
	end
	check("140 abilities", count == 140, count)
	for id in Abilities.entries do check("known ability: " .. id, Registry.abilities[id] ~= nil) end
	for id in Registry.statuses do
		for _, part in { "apply", "tick", "finish" } do check(`status {id} {part}`, Cues.cues[`status.{id}.{part}`] ~= nil) end
	end
	for _, item in Items.ordered do check("item " .. item.id, Cues.cues["item." .. item.id] ~= nil) end
	for _, name in { "Throw", "Landing", "Activation", "Opening", "Release", "Recollection", "Closing", "Suspense", "Success", "Failure" } do check("capsule " .. name, Cues.cues["capsule." .. name] ~= nil) end
	for _, id in Cues.names do if id then check("old name -> " .. id, Cues.cues[id] ~= nil) end end
	for zone, def in Cues.ambience do check("ambience " .. zone, Assets.sounds[def.sound] ~= nil and World.BY_ZONE[zone] ~= nil) end
	for name, t in Assets.tracks do check("track " .. name, Music.resolve(name) ~= nil and t.volume > 0 and t.volume <= 1) end

	-- 2. Voices: limits, pool, cleanup
	local env = fake()
	local a = Audio.new(env)
	a:PlaySound("merchant.purchase")
	check("two layers, one delayed", env.heard() == "cashRegister" and a:Stats().pending == 1, env.heard())
	env.step(0.1)
	check("delayed layer plays", env.heard() == "cashRegister,coins", env.heard())
	env.step(6)
	check("voices end by themselves", a:Stats().active == 0 and a:Stats().pending == 0)
	local made = a:Stats().made
	a:PlaySound("merchant.purchase") env.step(6)
	check("finished sounds are reused", a:Stats().made == made, a:Stats().made)
	check("same cue twice in one moment plays once", a:PlaySound("ui.notify") ~= nil and a:PlaySound("ui.notify") == nil)
	env.step(5)
	for i = 1, 5 do a.voices:Play("coins", { owner = "x" }) end
	check("at most 3 copies of a sound", a.voices:Count("x") == Voices.PER_SOUND, a.voices:Count("x"))
	env.step(5)
	local names = {}
	for name in Assets.sounds do table.insert(names, name) end
	table.sort(names)
	for i = 1, 40 do a.voices:Play(names[i], { owner = "low", priority = 1 }) end
	check("at most 24 at once", #a.voices.active == Voices.MAX, #a.voices.active)
	a:PlaySound("quest.complete")
	check("an important sound still gets through", a.voices:Count("quest") == 1 and #a.voices.active == Voices.MAX)
	local before = a:Stats().dropped
	for _, v in a.voices.active do v.priority = 5 end
	a.voices:Play("ting", { priority = 1 })
	check("an unimportant one is dropped", a:Stats().dropped == before + 1)
	env.step(20)
	for _, name in names do a.voices:Play(name, { owner = "all" }) env.step(8) end
	for _, name in { "windLoop", "birdsLoop" } do a.voices:StopOwned("all", 0) end
	local spare = 0
	for _, list in a.voices.idle do spare += #list end
	check("all quiet, pool bounded, longest unused leaves first", a:Stats().active == 0 and a:Stats().idle == Voices.IDLE and spare == Voices.IDLE and #a.voices.order == Voices.IDLE and #a.voices.idle[names[#names]] == 1, spare)
	check("missing sound is silent", a:PlayLayers({ { sound = "nope", volume = 1, speed = 1, at = 0 } }) ~= nil and a:Stats().missing.nope == 1)
	check("unknown cue is silent", a:PlaySound("no.such") == nil and a:Stats().unknown["no.such"] == 1)
	a:PlayBattleSound("Ghost.Move", "hit")
	check("unknown ability gets a plain hit", env.heard() == "bodyHit", env.heard())
	env.step(5)
	local host = Instance.new("Part")
	a:PlaySpatialSound("quest.pickup", host)
	local spatial
	for _, s in env.sounds do if s.IsPlaying then spatial = s end end
	check("spatial sound sits on its object", spatial and spatial.Parent == host)
	spatial.Parent = nil -- destroyed together with the object
	env.step(5)
	check("a sound lost with its object is not reused", a:Stats().active == 0 and spatial.destroyed == true)
	a:PlaySpatialSound("quest.pickup", Vector3.new(1, 2, 3)) env.step(5)
	check("sound at a position", a:Stats().active == 0)
	a:PlaySound("merchant.open", { owner = "merchant" }) a:PlaySound("battle.start", { owner = "battle" })
	a:CleanupContext("merchant") env.step(0.16)
	check("cleanup stops only its owner", a.voices:Count("merchant") == 0 and a.voices:Count("battle") > 0 and a:Stats().pending == 1)
	a:StopOwnedSounds("battle") env.step(1)
	check("cleanup cancels delayed layers", a:Stats().active == 0 and a:Stats().pending == 0)
	a.voices:Play("ting", { owner = "battle/ability" }) a.voices:Play("ting", { owner = "battles" })
	check("owner prefix is a path, not a word", a.voices:StopOwned("battle", 0) == 1 and a.voices:Count("battles") == 1)
	check("preload makes one spare each", a:Preload({ "anvil", "anvil", "nope" }) == 1 and #a.voices.idle.anvil == 1)
	local common = #require(F.AudioStart).common(Cues.cues)
	check("start loads a sensible number ahead", common > 20 and common < Voices.IDLE, common)
	a:Destroy()
	local left = 0
	for _, s in env.sounds do if not s.destroyed then left += 1 end end
	check("destroy leaves nothing", left == 0, left)

	-- 3. Music
	env = fake() a = Audio.new(env)
	local function playing(name) local s = a.music.sounds[name] return s ~= nil and s.IsPlaying end
	a:PlayMusic("exploration", "forest") env.step(2)
	check("island music at its live volume", playing("forest") and a.music.sounds.forest.Volume == Assets.tracks.forest.volume)
	a:PlayMusic("combat", "battle")
	check("crossfade: both for a moment", playing("forest") and playing("battle") and a.music:Playing() == 2)
	env.step(2)
	check("then only battle", not playing("forest") and playing("battle") and a.music.sounds.forest.IsPaused)
	a:PlayMusic("exploration", "desert") env.step(2)
	check("moving island in battle keeps battle music", playing("battle") and not playing("desert"))
	a:PlayMusic("exploration", "forest")
	a:StopMusic("combat") env.step(2)
	check("island music comes back where it was", playing("forest") and a.music.sounds.forest.resumes == 1 and a.music:Playing() == 1)
	a:PlayMusic("exploration", "forest", { scale = 0.55, muffled = true }) env.step(2)
	check("interior: same track, quieter, muffled", a.music.sounds.forest.plays == 1 and math.abs(a.music.sounds.forest.Volume - 0.275) < 1e-6 and env.muffled)
	a:PlayMusic("exploration", "forest") env.step(2)
	check("outside again", not env.muffled and a.music.sounds.forest.Volume == 0.5)
	a.music:Duck("dialog", 0.6) env.step(2)
	check("quieter in dialogue", math.abs(a.music.sounds.forest.Volume - 0.3) < 1e-6)
	a.music:Duck("dialog", nil) env.step(2)
	a:PlayMusic("boss", "boss") env.step(2)
	check("boss placeholder falls back to battle", playing("battle"))
	a:StopMusic("boss")
	for i, t in { "desert", "ice", "kingdom", "forest", "lobby", "castle", "desert" } do a:PlayMusic("exploration", t) env.step(0.1) check("never more than two tracks " .. i, a.music:Playing() <= 2, a.music:Playing()) end
	env.step(3)
	check("settles on the last one", a.music:Playing() == 1 and playing("desert"))
	a:TransitionMusic("exploration", "ice", 60)
	check("fade length is bounded", env.lastFade == Music.MAX_FADE, env.lastFade)
	a:TransitionMusic("exploration", "forest", 0)
	check("never a hard cut", env.lastFade == Music.MIN_FADE, env.lastFade)
	check("unknown track is refused", a:PlayMusic("exploration", "nothing") == false)
	check("unknown context is a mistake", not pcall(function() a:PlayMusic("wrong", "forest") end))
	a:PlaySound("quest.complete")
	env.step(0.4)
	local low = a.music.sounds.forest.Volume
	env.step(4)
	check("a reward sting lowers the music and gives it back", low < 0.3 and a.music.sounds.forest.Volume == 0.5, low)
	a:StopMusic("exploration") env.step(2)
	check("no context, no music", a.music:Playing() == 0)
	a:Destroy()

	-- 4. Volumes
	env = fake() a = Audio.new(env, { Master = 0.5, Music = 0.5, SFX = "x" })
	local g = env.groups
	local function near(x, y) return math.abs(x - y) < 1e-4 end
	check("saved volumes apply", near(g.Music.Volume, 0.15) and near(g.SFX.Volume, 0.4) and near(g.UI.Volume, 0.35) and near(g.Ambience.Volume, 0.35))
	a:SetVolume("Master", 1) a:SetVolume("Music", 1)
	check("full volume is today's volume", near(g.Music.Volume, 0.6) and near(g.SFX.Volume, 0.8))
	check("odd values refused", a:SetVolume("SFX", 0 / 0) == false and a:SetVolume("Voice", 1) == false and near(g.SFX.Volume, 0.8))
	a:SetVolume("SFX", 7)
	check("clamped", a:GetVolume("SFX") == 1)
	g.SFX.Volume = 0 a.mixer:outside("SFX") -- what the settings switch does
	check("the live switch also silences UI and ambience", g.UI.Volume == 0 and g.Ambience.Volume == 0 and near(g.Music.Volume, 0.6) and a:GetVolume("SFX") == 0)
	a:SetVolume("Master", 0.5)
	check("master does not unmute", g.SFX.Volume == 0)
	a:SetVolume("Master", 1) g.SFX.Volume = 0.8 a.mixer:outside("SFX")
	check("switched on again", near(g.UI.Volume, 0.7) and near(g.Ambience.Volume, 0.7) and near(g.SFX.Volume, 0.8))
	a:Destroy()
	env = fake() env.group("Music").Volume = 0
	a = Audio.new(env)
	check("music switched off before we start stays off", env.groups.Music.Volume == 0 and a:GetVolume("Music") == 0)
	a:Destroy()

	-- 5. Battle: the real cue names of CinematicDirector and CapsulePresentation
	env = fake() a = Audio.new(env)
	local battleCue, capsuleCue = Instance.new("BindableEvent"), Instance.new("BindableEvent")
	local b = Battle.new(a, { battle = battleCue.Event, capsule = capsuleCue.Event }, Registry, Capsules, true)
	local function say(phase, e) b.cue(1, 1, phase, e) end
	local bite = { abilityId = "EmberLizard.EmberBite", move = "Ember Bite", damage = 95 }
	say("ActionStart", bite) say("NormalAttack", bite)
	check("no sound before the wind-up", env.heard() == "", env.heard())
	say("Anticipation", bite)
	check("wind-up", env.heard() == "flameLicks", env.heard())
	env.step(0.38) say("Impact", bite)
	env.step(0.12)
	check("the hit replaces the wind-up", env.heard() == "bite,fireWhoosh", env.heard())
	env.step(6) say("CriticalHit", bite) check("critical", env.heard() == "boomDeep,shieldClang", env.heard())
	env.step(6)
	local all = 0
	for id in original do
		say("Anticipation", { abilityId = id }) env.step(0.38) say("Impact", { abilityId = id })
		if env.heard() ~= "" then all += 1 end
		env.step(8)
	end
	check("all 140 abilities are heard", all == 140 and a:Stats().active == 0 and next(a:Stats().unknown) == nil and next(a:Stats().missing) == nil, all)
	local function status(e, expected)
		check("status cue " .. expected, Battle.statusCue(e) == expected, Battle.statusCue(e))
	end
	status({ change = "apply", statusId = "Burn" }, "status.Burn.apply")
	status({ change = "expire", statusId = "status.Freeze" }, "status.Freeze.finish")
	status({ change = "cleanse", statusId = "Poison" }, "status.Poison.finish")
	status({ change = "apply", stat = "Attack", percent = 25, statusId = "x.y" }, "status.AttackUp")
	status({ change = "apply", stat = "Attack", percent = -20 }, "status.AttackDown")
	status({ change = "apply", stat = "Defense", percent = 30 }, "status.DefenseUp")
	status({ change = "expire", stat = "Defense" }, "status.finish")
	status({ change = "resist", statusId = "Stun" }, "status.resist")
	status({ change = "notApplied", statusId = "Stun" }, "status.miss")
	status({ change = "extend", statusId = "Burn" }, "status.extend")
	status({ change = "apply" }, "status.finish")
	check("status named in text", Battle.statusIn("Ember Lizard lost 12 HP to Burn!") == "Burn" and Battle.statusIn("Wild Tusklet lost a turn to Sleep!") == "Sleep" and Battle.statusIn("Go, Tusklet!") == nil and Battle.statusIn(nil) == nil)
	for _, item in Items.ordered do say("BattleItem", { itemId = item.id, effect = "item" }) check("item heard: " .. item.id, env.heard() ~= "", item.id) env.step(6) end
	for _, def in Capsules.ordered do
		for _, name in { "Throw", "Landing", "Activation", "Opening", "Release", "Recollection", "Closing", "Suspense", "Success", "Failure" } do
			b.capsule(def.id, name)
			check(`capsule heard: {def.id} {name}`, env.heard() ~= "")
			env.step(8)
		end
	end
	b.capsule("Basic", "Success") env.step(0.25) local plain = env.heard() env.step(8)
	b.capsule("Master", "Success") env.step(0.25) check("a Master Capsule sounds richer", #env.heard() > #plain, env.heard()) env.step(8)
	say("WildBattleIntro") say("OpponentIntroduction", { speciesId = "SandWyrm" }) say("FightAnnouncement") say("PetSwitch", {}) say("PetFainted", {})
	check("pet sounds are loaded ahead", a.voices.idle.creatureRoar2 ~= nil)
	say("BattleVictory", { speciesId = "SandWyrm" }) say("Cleanup") env.step(0.3)
	check("cleanup keeps only the result sting", a.voices:Count("battle") == 0 and a.voices:Count("result") == 1, a.voices:Count("result"))
	say("Nonsense", 5) say("Impact", nil)
	b.stop() env.step(1)
	check("stopped battle is silent", a:Stats().active == 0 and #b.connections == 0)
	a:Destroy()

	-- 6. World: the same choices IslandMusic makes
	for _, c in {
		{ { Zone = "Base" }, "lobby", 1, false }, { { Zone = "Forest" }, "forest", 1, false }, { { Zone = "Desert" }, "desert", 1, false },
		{ { Zone = "Ice" }, "ice", 1, false }, { { Zone = "Kingdom" }, "kingdom", 1, false }, { {}, "lobby", 1, false },
		{ { Zone = "Forest", InInterior = "Forest Cabin" }, "forest", 0.55, true }, { { Zone = "Ice", InInterior = "Igloo" }, "ice", 0.55, true },
		{ { Zone = "Desert", InInterior = "PyramidRoom" }, "desert", 0.55, true }, { { Zone = "Kingdom", InInterior = "Castle" }, "castle", 1, false },
	} do
		local t, s, m = World.exploration(c[1])
		check("music for " .. tostring(c[1].InInterior or c[1].Zone), t == c[2] and s == c[3] and m == c[4], t)
	end
	env = fake() a = Audio.new(env)
	local p = player({ Zone = "Kingdom" })
	local w = World.new(a, p, { music = true, ambience = true, random = Random.new(1) })
	env.step(3)
	check("kingdom: music and wind", a.music.current == "kingdom" and env.heard() == "windLoop", env.heard())
	local ravens = 0
	for i = 1, 120 do env.step(1) if string.find(env.heard(), "raven") then ravens += 1 end end
	check("ravens now and then", ravens > 0 and ravens < 30, ravens)
	p:SetAttribute("InBattle", true) w.refresh() env.step(3)
	check("battle: battle music, quiet wind", a.music.current == "battle" and a.voices.active[1].sound.Volume < 0.1 * a.voices.active[1].level * 10 and a.voices.active[1].duck == 0.35)
	p:SetAttribute("InBattle", nil) w.refresh() env.step(3)
	check("after the battle", a.music.current == "kingdom" and a.voices.active[1].duck == 1)
	p:SetAttribute("InInterior", "Castle") w.refresh() env.step(3)
	check("castle: no wind", a.music.current == "castle" and env.heard() == "", env.heard())
	p:SetAttribute("InInterior", nil) p:SetAttribute("Zone", "Forest") w.refresh() env.step(3)
	check("forest: birds", a.music.current == "forest" and env.heard() == "birdsLoop", env.heard())
	p:SetAttribute("EventMusic", true) w.refresh() env.step(3)
	check("an event film silences the island", env.heard() == "" and a.music.sounds.forest.Volume < 0.001, env.heard())
	p:SetAttribute("EventMusic", nil) w.refresh() env.step(3)
	check("after the film the birds are back", env.heard() == "birdsLoop" and a.music.sounds.forest.Volume > 0.1, env.heard())
	for i = 1, 100 do -- teleporting back and forth
		p:SetAttribute("Zone", if i % 2 == 0 then "Desert" else "Ice") w.refresh() env.step(0.05)
	end
	env.step(5)
	check("100 quick island changes leave one wind and one track", env.heard() == "windLoop" and a.music:Playing() == 1 and #a.voices.active == 1, env.heard())
	w.stop() env.step(3)
	check("stopped world is silent", a:Stats().active == 0 and a.music:Playing() == 0)
	a:Destroy()

	-- 7. Christmas: prepared and silent
	env = fake() a = Audio.new(env)
	local e = Event.new(a, true)
	check("event refuses while unverified", Event.verified == false and e.play("battle") == false and e.attack("Krampus.CoalBurst", "hit") == false and env.heard() == "")
	for name, c in Event.contexts do
		check("event context " .. name, (c.layers == nil or layersOk(c.layers)) and (c.music == nil or Assets.tracks[c.music] ~= nil) and (c.cue == nil or Cues.cues[c.cue] ~= nil))
	end
	for id, x in Event.attacks do check("event attack " .. id, layersOk(x.begin) and layersOk(x.hit)) end
	for _, context in Event.cinematic do check("event cinematic -> " .. context, Event.contexts[context] ~= nil) end
	Event.verified = true
	check("still needs its flag", Event.new(a, false).play("battle") == false)
	e = Event.new(a, true)
	a:PlayMusic("combat", "battle")
	check("with both on it plays", e.play("introduction") and e.cinematic("BossMusic") and a.music.current == "krampusBattle" and e.attack("Krampus.NightmareBell", "hit"))
	check("and victory gives the music back", e.cinematic("BossVictory") and a.music.current == "battle")
	env.step(1) check("exclusive reward", e.play("exclusiveReward") and string.find(env.heard(), "bellToll") ~= nil)
	e.stop() env.step(10)
	check("event cleanup", a:Stats().active == 0)
	Event.verified = false
	a:Destroy()

	-- 8. Old names and settings
	env = fake() a = Audio.new(env)
	check("old names", a:PlayNamed("click") and env.heard() == "" and a:PlayNamed("levelUp") and env.heard() == "stingLevel" and not a:PlayNamed("whatever"))
	check("labels", Settings.label(1) == "100%" and Settings.label(0) == "Off" and Settings.label(0.6) == "50%" and Settings.value("25%") == 0.25 and Settings.value("x") == nil)
	p = player({ MasterVolume = 50, MusicVolume = "loud", SfxVolume = 900 })
	local saved = Settings.saved(p)
	check("saved volumes are checked", saved.Master == 0.5 and saved.Music == nil and saved.SFX == nil)
	local sent
	check("choosing a volume", Settings.choose(a, "musicVolume", "25%", function(k, v) sent = `{k}={v}` end) and a:GetVolume("Music") == 0.25 and sent == "musicVolume=25")
	check("other rows are not ours", Settings.choose(a, "petAuras", true) == false)
	check("saving may fail", Settings.choose(a, "sfxVolume", "Off", function() error("offline") end) and a:GetVolume("SFX") == 0)
	check("three rows with steps", #Settings.rows(a) == 3 and Settings.rows(a)[2].value == "25%")
	a:Destroy()

	-- 9. The proposed patches, run on copies of the live scripts
	local function live(name)
		local at = game
		for _, part in string.split(Patches.path[name], ".") do at = at[part] end
		return at[name].Source
	end
	for name in Patches.path do
		local ok, text = pcall(Patches.source, name, live(name))
		check("patch fits the live script: " .. name, ok and loadstring(text) ~= nil, text)
		check("patch refuses a changed script: " .. name, not pcall(Patches.source, name, "-- other"))
	end
	-- PetSettingsService with pretend services
	local data, handler, onLoaded = {}, nil, nil
	local plr = player()
	local chunk = loadstring(Patches.source("PetSettingsService", live("PetSettingsService")))
	local modules = {
		Remotes = { GetFunction = function() return setmetatable({}, { __newindex = function(_, _, fn) handler = fn end }) end },
		Types = {},
		PlayerDataService = { OnLoaded = function(fn) onLoaded = fn end, OnReleasing = function() end, IsReady = function() return true end, Get = function() return data end },
	}
	local Players = {}
	plr.Parent = nil
	local env2 = setmetatable({
		game = { GetService = function(_, n) return if n == "Players" then Players else { Shared = { Remotes = "Remotes", Types = "Types" } } end },
		script = { Parent = { PlayerDataService = "PlayerDataService" } },
		require = function(n) return modules[n] end,
	}, { __index = getfenv(0) })
	setfenv(chunk, env2)
	local fakePlayer = { attributes = {}, Parent = Players }
	function fakePlayer:SetAttribute(k, v) self.attributes[k] = v end
	chunk().Start()
	onLoaded(fakePlayer, data)
	local at = fakePlayer.attributes
	check("old save: volumes are 100, pets as before", at.MasterVolume == 100 and at.MusicVolume == 100 and at.ShowPets == true and at.HidePetsFromOthers == false and data.petSettings.musicVolume == nil)
	check("save a volume", handler(fakePlayer, "musicVolume", 25) == true and data.petSettings.musicVolume == 25 and at.MusicVolume == 25 and data.petSettings.showPets == true)
	local bad = 0
	for _, x in { { "musicVolume", 0 / 0 }, { "musicVolume", -1 }, { "musicVolume", 101 }, { "musicVolume", 12.5 }, { "musicVolume", "50" }, { "musicVolume", true }, { "showPets", 1 }, { "cash", 5 }, { 5, 5 }, { nil, nil } } do
		if handler(fakePlayer, x[1], x[2]) == false then bad += 1 end
	end
	check("bad requests refused", bad == 10 and data.petSettings.musicVolume == 25 and data.petSettings.cash == nil, bad)
	check("extra arguments refused", handler(fakePlayer, "musicVolume", 50, 1) == false)
	check("pet switches still work", handler(fakePlayer, "showPets", false) == true and at.ShowPets == false)
	data.petSettings.sfxVolume = "broken" onLoaded(fakePlayer, data)
	check("a broken volume does not spoil the rest", at.SfxVolume == 100 and at.MusicVolume == 25 and at.ShowPets == false)

	do -- attack sounds: exactly one system at a time
		check("as shipped, our attack sounds are off", require(F.AudioFlags).attacks == false)
		local env = fake()
		local a = Audio.new(env)
		local e1, e2 = Instance.new("BindableEvent"), Instance.new("BindableEvent")
		local b = Battle.new(a, { battle = e1.Event, capsule = e2.Event }, Registry, Capsules, false)
		local function say(phase, e) b.cue(1, 1, phase, e) end
		local silent = true
		for id in original do
			say("Anticipation", { abilityId = id }) env.step(0.38) say("Impact", { abilityId = id }) env.step(0.12)
			silent = silent and env.heard() == ""
			env.step(8)
		end
		check("off: none of the 140 attacks makes a sound here", silent)
		say("CriticalHit", {}) check("off: the rest of the battle still sounds", env.heard() ~= "") env.step(8)
		-- Claude 1's library: a pretend one, only to test the way in
		local map = {}
		for id in original do map[id] = { begin = { id = "rbxassetid://11", seconds = 1 }, hit = { id = "rbxassetid://12", seconds = 1, gain = 0.5 } } end
		check("a complete library is accepted", #a:UseAttackSounds(map) == 0)
		local once = true
		for id in original do
			say("Anticipation", { abilityId = id }) once = once and env.heard() == `attack.{id}.begin`
			env.step(0.38) say("Impact", { abilityId = id }) env.step(0.12)
			once = once and env.heard() == `attack.{id}.hit`
			env.step(8)
		end
		check("each of the 140 attacks plays its own sound, once, and none of ours", once)
		a:SetVolume("SFX", 0)
		say("Impact", { abilityId = "EmberLizard.EmberBite" })
		local muted = true
		for _, s in env.sounds do if s.IsPlaying then muted = muted and s.SoundGroup == env.groups.SFX and s.SoundGroup.Volume == 0 end end
		check("Sound Effects off silences them too", muted) env.step(8)
		local bad = a:UseAttackSounds({ ["EmberLizard.EmberBite"] = { hit = { id = "http://x", seconds = 1 } }, Nobody = { hit = { id = "rbxassetid://5", seconds = 1 } }, ["SpiritWolf.SpiritFang"] = { hit = { id = "rbxassetid://0", seconds = 1 } } })
		check("wrong ids and unknown attacks are refused", #bad == 3)
		b.stop() a:Destroy()
	end
	do -- Claude 1's battle sounds are in the game: they win, we only fill their gaps
		local named = RS.Shared.Config:FindFirstChild("BattleSounds")
		local real = named and loadstring(named.Source)()
		check("Claude 1's library is recognised when it is there, and only then", (named == nil or Battle.theirs(real)) and not Battle.theirs(nil) and not Battle.theirs({ ["battle.fight"] = { id = "" } }))
		local uncovered = {}
		for id in Registry.abilities do local s = real and real["sfx." .. id] if real and not (s and string.match(s.id, "^rbxassetid://%d+$") and s.group == "SFX") then table.insert(uncovered, id) end end
		check("it has a sound in the SFX group for each of the 140 attacks", #uncovered == 0, table.concat(uncovered, ", "))
		local env = fake()
		local a = Audio.new(env)
		local e1, e2 = Instance.new("BindableEvent"), Instance.new("BindableEvent")
		local b = Battle.new(a, { battle = e1.Event, capsule = e2.Event }, Registry, Capsules, true, true) -- even with our attack flag on
		local function hears(f) env.step(8) f() env.step(0.12) return env.heard() end
		local loud = {}
		for id in Registry.abilities do
			if hears(function() b.cue(1, 1, "Anticipation", { abilityId = id }) b.cue(1, 1, "Impact", { abilityId = id }) end) ~= "" then table.insert(loud, id) end
		end
		for _, x in { { "WildBattleIntro" }, { "FightAnnouncement" }, { "CriticalHit" }, { "PetFainted" }, { "Healing" }, { "Feedback", { effect = "energy" } }, { "BattleItem", { itemId = "Potion" } },
			{ "StatusApplication", { statusId = "Status.Burn", change = "apply" } }, { "StatusApplication", { change = "resist" } }, { "PeriodicDamage", { text = "Lost 5 HP to Burn!" } } } do
			if hears(function() b.cue(1, 1, x[1], x[2]) end) ~= "" then table.insert(loud, x[1]) end
		end
		for _, name in { "Throw", "Opening", "Release", "Recollection", "Suspense", "Success", "Failure" } do
			for _, id in { "Basic", "Master", "Forest" } do if hears(function() b.capsule(id, name) end) ~= "" then table.insert(loud, `{id}.{name}`) end end
		end
		check("we stay silent wherever Claude 1 has a sound", #loud == 0, table.concat(loud, ", "))
		check("we fill the gaps: switch, landing, victory", hears(function() b.cue(1, 1, "PetSwitch") end) ~= "" and hears(function() b.capsule("Basic", "Landing") end) ~= "" and hears(function() b.cue(1, 1, "BattleVictory") end) ~= "")
		b.stop() a:Destroy()
	end
	do -- an immediate stop also ends a sound that is already fading out
		local env = fake()
		local v = Voices.new(env)
		local voice = v:Play("windLoop", { owner = "world", loop = true })
		v:StopOwned("world", 1)
		check("a fade keeps it playing", voice.sound.IsPlaying and #v.active == 1)
		v:StopOwned("world", 1)
		check("a second slow stop changes nothing", #v.active == 1)
		v:StopOwned("world", 0)
		check("an immediate stop ends a fading sound", #v.active == 0 and not voice.sound.IsPlaying and v.idleCount == 1)
	end
	-- Sfx and IslandMusic with pretend services
	local function runClient(name, on, audio)
		local made, played = 0, {}
		local chunk = loadstring(Patches.source(name, live(name)))
		local folder = { AudioFlags = "Flags", Audio = "Audio" }
		local shared = { Config = "Config", Sfx = "Sfx" }
		function shared.FindFirstChild(_, n) return if n == "Audio" then folder else nil end
		function shared.WaitForChild(_, n) return shared[n] end
		local storage = { Shared = shared, WaitForChild = function(_, n) return shared end }
		setfenv(chunk, setmetatable({
			game = { GetService = function(_, n) return if n == "ReplicatedStorage" then storage elseif n == "RunService" then { IsClient = function() return true end } else setmetatable({}, { __index = function() return setmetatable({}, { __index = function() error("reached the old player") end }) end }) end },
			Instance = { new = function() made += 1 error("reached the old player") end },
			require = function(n) return ({ Flags = { runtime = on, music = on }, Audio = { current = audio }, Config = { Sounds = {} }, Sfx = { Group = function() return {} end } })[n] end,
		}, { __index = getfenv(0) }))
		local ok, result = pcall(chunk)
		return ok, result
	end
	check("patched IslandMusic steps aside when music is on", runClient("IslandMusic", true) == true)
	check("patched IslandMusic runs as before when off", runClient("IslandMusic", false) == false)
	local heard = {}
	local pretend = { names = true, PlayNamed = function(_, n) table.insert(heard, n) return true end }
	local okSfx, sfxOn = runClient("Sfx", true, pretend)
	sfxOn.Play("notify")
	pretend.names = false
	sfxOn.Play("notify")
	local _, sfxOff = runClient("Sfx", false, nil)
	check("patched Sfx hands over only when allowed", okSfx and #heard == 1 and pcall(sfxOff.Play, "notify"))
	check("start does nothing while off", require(F.AudioStart).start(nil) == nil and Audio.current == nil)
	return r
end
