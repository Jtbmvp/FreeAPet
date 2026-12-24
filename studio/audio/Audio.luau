--!nonstrict
-- CLIENT. The one entry point for game audio. Audio.current is the running instance, or nil while it is switched off:
--   local audio = Audio.current; if audio then audio:PlaySound("merchant.purchase", { owner = "merchant" }) end
-- Nothing here yields, waits for a download, or errors on a missing sound, so gameplay never depends on it.
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")
local Workspace = game:GetService("Workspace")
local Mixer = require(script.Parent.AudioMixer)
local Voices = require(script.Parent.AudioVoices)
local Music = require(script.Parent.MusicDirector)
local Cues = require(script.Parent.AudioCues)
local Abilities = require(script.Parent.AbilityAudio)
local Audio = { current = nil }
Audio.__index = Audio

-- The real Roblox side; tests pass their own.
function Audio.realEnv(groupOf)
	local home = Instance.new("Folder")
	home.Name = "GameAudio"
	home.Parent = SoundService
	local eq = nil
	return {
		home = home, now = os.clock, group = groupOf,
		make = function()
			local s = Instance.new("Sound")
			s.RollOffMode, s.RollOffMinDistance, s.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 14, 140
			return s
		end,
		after = function(seconds, fn)
			local thread = task.delay(seconds, fn)
			return function() if coroutine.status(thread) == "suspended" then task.cancel(thread) end end
		end,
		fade = function(sound, volume, seconds, done)
			local tween = TweenService:Create(sound, TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Volume = volume })
			tween.Completed:Once(function(state) if state == Enum.PlaybackState.Completed then done() end end)
			tween:Play()
			return function() tween:Cancel() end
		end,
		anchor = function(position)
			local a = Instance.new("Attachment")
			a.Name, a.Parent, a.WorldPosition = "GameAudioAt", Workspace.Terrain, position
			return a
		end,
		muffle = function(on) -- interiors: the same equaliser IslandMusic uses
			local group = groupOf("Music")
			eq = group:FindFirstChild("InteriorEQ") or Instance.new("EqualizerSoundEffect")
			eq.Name, eq.LowGain, eq.Parent = "InteriorEQ", 0, group
			TweenService:Create(eq, TweenInfo.new(0.8), { HighGain = if on then -18 else 0, MidGain = if on then -6 else 0 }):Play()
		end,
		preload = function(sounds) task.spawn(function() pcall(ContentProvider.PreloadAsync, ContentProvider, sounds) end) end,
	}
end

function Audio.new(env, saved)
	local self = setmetatable({ env = env, last = {}, pending = {}, ducks = {}, unknown = {} }, Audio)
	self.mixer = Mixer.new(env.group, saved)
	self.voices = Voices.new(env)
	self.music = Music.new(env)
	return self
end

---------------------------------------------------------------- effects
-- o: owner, where, group, priority, volume, speed, duck, duckFor. Returns a handle { stop = function(seconds?) }.
function Audio:PlayLayers(layers, o)
	o = o or {}
	local handle, voices = {}, {}
	local owner = o.owner or "world"
	local function start(l)
		local voice = self.voices:Play(l.sound, {
			owner = owner, where = o.where, group = o.group, priority = o.priority,
			volume = l.volume * (o.volume or 1), speed = l.speed * (o.speed or 1),
		})
		if voice then table.insert(voices, voice) end
	end
	for _, l in layers do
		if l.at > 0 then
			local entry = { owner = owner, handle = handle }
			self.pending[entry] = true
			entry.cancel = self.env.after(l.at, function()
				self.pending[entry] = nil
				start(l)
			end)
		else
			start(l)
		end
	end
	if o.duck then
		if self.ducks.effect then self.ducks.effect() end
		self.music:Duck("effect", o.duck, 0.3)
		self.ducks.effect = self.env.after(o.duckFor or 2, function()
			self.ducks.effect = nil
			self.music:Duck("effect", nil, 0.8)
		end)
	end
	function handle.stop(seconds)
		for entry in table.clone(self.pending) do
			if entry.handle == handle then
				entry.cancel()
				self.pending[entry] = nil
			end
		end
		for _, voice in voices do self.voices:fadeOut(voice, seconds or 0.15) end
	end
	return handle
end

function Audio:PlaySound(id, o)
	local cue = Cues.cues[id]
	if not cue then
		self.unknown[id] = (self.unknown[id] or 0) + 1
		return nil
	end
	local now = self.env.now()
	if self.last[id] and now - self.last[id] < cue.gap then return nil end -- the same moment reported twice
	self.last[id] = now
	o = o or {}
	return self:PlayLayers(cue.layers, {
		owner = o.owner or string.match(id, "^[^.]+"), where = o.where, volume = o.volume, speed = o.speed,
		group = cue.group, priority = o.priority or cue.priority, duck = cue.duck, duckFor = cue.duckFor,
	})
end
function Audio:PlaySpatialSound(id, where, o) -- where: BasePart, Attachment or Vector3
	o = if o then table.clone(o) else {}
	o.where = where
	return self:PlaySound(id, o)
end
function Audio:PlayUISound(name, o) return self:PlaySound("ui." .. name, o) end

-- Another library for the attacks (Claude 1's), through the same pool, limits, mute and volume as everything else.
-- map[abilityId] = { begin = sound?, hit = sound? }; sound = { id = "rbxassetid://123", seconds, gain?, lead?, speed? }.
-- While it is set it alone is used, never both. nil goes back. Returns the entries it refused; those abilities stay silent.
function Audio:UseAttackSounds(map)
	local problems, attacks = {}, {}
	for abilityId, parts in map or {} do
		local mine = {}
		for _, part in { "begin", "hit" } do
			local s = parts[part]
			if s == nil then continue end
			if not Abilities.entries[abilityId] or type(s) ~= "table" or type(s.id) ~= "string" or not string.match(s.id, "^rbxassetid://[1-9]%d*$")
				or type(s.seconds) ~= "number" or not (s.seconds > 0 and s.seconds <= 15) then
				table.insert(problems, `{abilityId}.{part}`)
				continue
			end
			local name = `attack.{abilityId}.{part}`
			self.voices.extra[name] = { id = s.id, seconds = s.seconds, gain = math.clamp(s.gain or 1, 0.05, 2.5), lead = math.clamp(s.lead or 0, 0, s.seconds / 2), last = s.seconds }
			mine[part] = { { sound = name, volume = 0.8, speed = math.clamp(s.speed or 1, 0.5, 2), at = 0 } }
		end
		attacks[abilityId] = mine
	end
	self.attacks = if map then attacks else nil
	return problems
end
-- The sound names to load before this species attacks.
function Audio:AttackSoundsOf(species)
	if not self.attacks then return Abilities.soundsOf(species) end
	local out = {}
	for id, parts in self.attacks do
		if string.sub(id, 1, #species + 1) == species .. "." then
			for _, layers in parts do table.insert(out, layers[1].sound) end
		end
	end
	return out
end

-- part: "begin" or "hit". strength 0..1. Unknown ability: a plain swing and hit, counted in self.unknown.
function Audio:PlayBattleSound(abilityId, part, o)
	o = o or {}
	if self.attacks then
		local own = self.attacks[abilityId]
		if not own then self.unknown[abilityId] = (self.unknown[abilityId] or 0) + 1 end
		return if own and own[part] then self:PlayLayers(own[part], { owner = o.owner or "battle/ability", where = o.where, priority = 4 }) else nil
	end
	local layers = Abilities.layers(abilityId, part, o.strength)
	if not layers then
		self.unknown[abilityId] = (self.unknown[abilityId] or 0) + 1
		layers = { if part == "begin" then { sound = "swordWhip", volume = 0.45, speed = 1, at = 0 } else { sound = "bodyHit", volume = 0.7, speed = 1, at = 0 } }
	end
	return self:PlayLayers(layers, { owner = o.owner or "battle/ability", where = o.where, priority = 4 })
end

-- The old Sfx.Play names. True = dealt with (also when it is silent on purpose).
function Audio:PlayNamed(name)
	local id = Cues.names[name]
	if id == nil then return false end
	if id then self:PlaySound(id) end
	return true
end

---------------------------------------------------------------- music and volume
function Audio:PlayMusic(context, track, o) return self.music:Play(context, track, o) end
function Audio:TransitionMusic(context, track, seconds, o)
	o = if o then table.clone(o) else {}
	o.fade = seconds
	return self.music:Play(context, track, o)
end
function Audio:StopMusic(context, seconds) return self.music:Stop(context, seconds) end
function Audio:SetVolume(setting, value) return self.mixer:Set(setting, value) end -- "Master", "Music", "SFX"; 0..1
function Audio:GetVolume(setting) return self.mixer:Get(setting) end

---------------------------------------------------------------- lifecycle
function Audio:StopOwnedSounds(owner, seconds)
	for entry in table.clone(self.pending) do
		if Voices.under(entry.owner, owner) then
			entry.cancel()
			self.pending[entry] = nil
		end
	end
	return self.voices:StopOwned(owner, seconds)
end
-- Everything one part of the game started: its sounds, delayed layers and music.
function Audio:CleanupContext(context, seconds)
	self:StopOwnedSounds(context, seconds)
	self.music:Stop(context, seconds)
end
function Audio:Preload(names)
	local fresh = self.voices:Warm(names)
	if #fresh > 0 and self.env.preload then self.env.preload(fresh) end
	return #fresh
end
function Audio:Stats()
	local pending = 0
	for _ in self.pending do pending += 1 end
	local v = self.voices
	return { active = #v.active, pending = pending, idle = v.idleCount, made = v.made, dropped = v.dropped, stolen = v.stolen, missing = v.missing, silent = v.silent, unknown = self.unknown, music = self.music.current, musicPlaying = self.music:Playing() }
end
function Audio:Destroy()
	for entry in self.pending do entry.cancel() end
	table.clear(self.pending)
	for _, cancel in self.ducks do cancel() end
	table.clear(self.ducks)
	self.voices:Destroy()
	self.music:Destroy()
	self.mixer:Destroy()
	if typeof(self.env.home) == "Instance" then self.env.home:Destroy() end
	if Audio.current == self then Audio.current = nil end
end

return Audio
