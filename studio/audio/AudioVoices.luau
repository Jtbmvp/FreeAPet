--!nonstrict
-- CLIENT. Plays sound effects from a pool, with limits. Never yields and never errors on a missing asset.
-- env: make() -> Sound; now(); after(seconds, fn) -> cancel(); fade(sound, volume, seconds, done) -> cancel();
--      group(name) -> SoundGroup; home (Instance); anchor(position) -> Instance
local Assets = require(script.Parent.AudioAssets)
local Voices = {}
Voices.__index = Voices
Voices.MAX = 24 -- effects playing at once
Voices.PER_SOUND = 3 -- copies of one sound at once
Voices.IDLE = 64 -- finished Sound objects kept for reuse; the longest unused goes first

function Voices.new(env)
	return setmetatable({ env = env, extra = {}, active = {}, idle = {}, order = {}, idleCount = 0, missing = {}, silent = {}, dropped = 0, stolen = 0, made = 0 }, Voices)
end

local function under(owner, scope)
	return owner == scope or string.sub(owner, 1, #scope + 1) == scope .. "/"
end

-- extra: sounds registered while running (Audio:UseAttackSounds)
function Voices:def(name) return self.extra[name] or Assets.sounds[name] end

-- Keeps a finished Sound; when the store is full, the one unused for longest is destroyed.
function Voices:keep(name, sound)
	if self.idleCount >= Voices.IDLE then
		local first = table.remove(self.order, 1)
		table.remove(self.idle[first.name], table.find(self.idle[first.name], first.sound))
		first.sound:Destroy()
		self.idleCount -= 1
	end
	self.idle[name] = self.idle[name] or {}
	table.insert(self.idle[name], sound)
	table.insert(self.order, { name = name, sound = sound })
	self.idleCount += 1
end

function Voices:take(name)
	local list = self.idle[name]
	if list and #list > 0 then
		local sound = table.remove(list)
		for i, o in self.order do
			if o.sound == sound then
				table.remove(self.order, i)
				break
			end
		end
		self.idleCount -= 1
		return sound
	end
	local sound = self.env.make()
	sound.Name, sound.SoundId = name, self:def(name).id
	self.made += 1
	return sound
end

function Voices:release(voice)
	if voice.done then return end
	voice.done = true
	if voice.cancelTimer then voice.cancelTimer() end
	if voice.cancelFade then voice.cancelFade() end
	local at = table.find(self.active, voice)
	if at then table.remove(self.active, at) end
	local sound, name = voice.sound, voice.name
	if not sound.IsLoaded and self.env.now() - voice.at > 1.5 then self.silent[name] = (self.silent[name] or 0) + 1 end
	sound:Stop()
	-- No parent: it was destroyed together with the object it stood on.
	if sound.Parent and pcall(function() sound.Parent = self.env.home end) then
		self:keep(name, sound)
	else
		sound:Destroy()
	end
	if voice.anchor then voice.anchor:Destroy() end
end

function Voices:fadeOut(voice, seconds)
	if voice.done then return end
	if seconds <= 0 then return self:release(voice) end -- also when it is already fading
	if voice.leaving then return end
	voice.leaving = true
	if voice.cancelFade then voice.cancelFade() end
	voice.cancelFade = self.env.fade(voice.sound, 0, seconds, function() self:release(voice) end)
end

-- o: owner, group, volume, speed, priority, where (BasePart, Attachment or Vector3), loop, fadeIn
function Voices:Play(name, o)
	local def = self:def(name)
	if not def or def.id == "" then
		self.missing[name] = (self.missing[name] or 0) + 1
		return nil
	end
	local same, oldest, weakest = 0, nil, nil
	for _, v in self.active do -- oldest first
		if v.name == name then
			same += 1
			oldest = oldest or v
		end
		if not v.loop and (not weakest or v.priority < weakest.priority) then weakest = v end
	end
	if same >= Voices.PER_SOUND then
		self.stolen += 1
		self:release(oldest)
	elseif #self.active >= Voices.MAX then
		if not weakest or weakest.priority > (o.priority or 1) then
			self.dropped += 1
			return nil
		end
		self.stolen += 1
		self:release(weakest)
	end
	local sound, speed = self:take(name), o.speed or 1
	local volume = math.clamp(def.gain * (o.volume or 1), 0, 3)
	local voice = { name = name, sound = sound, owner = o.owner or "world", priority = o.priority or 1, loop = o.loop == true, level = volume, at = self.env.now() }
	local where = o.where
	if typeof(where) == "Vector3" then
		voice.anchor = self.env.anchor(where)
		where = voice.anchor
	end
	sound.SoundGroup, sound.PlaybackSpeed, sound.Looped = self.env.group(o.group or "SFX"), speed, voice.loop
	sound.Volume = if o.fadeIn then 0 else volume
	sound.Parent = where or self.env.home
	sound.TimePosition = if voice.loop then 0 else def.lead
	sound:Play()
	table.insert(self.active, voice)
	if o.fadeIn then voice.cancelFade = self.env.fade(sound, volume, o.fadeIn, function() end) end
	if not voice.loop then
		voice.cancelTimer = self.env.after((math.min(def.last + 0.3, def.seconds) - def.lead) / speed, function() self:fadeOut(voice, 0.12) end)
	end
	return voice
end

function Voices:Level(voice, factor, seconds) -- for loops: ducking
	if voice.done or voice.leaving then return end
	if voice.cancelFade then voice.cancelFade() end
	voice.cancelFade = self.env.fade(voice.sound, voice.level * factor, seconds, function() end)
end

function Voices:StopOwned(scope, seconds)
	local count = 0
	for _, v in table.clone(self.active) do
		if under(v.owner, scope) then
			count += 1
			self:fadeOut(v, seconds or 0.15)
		end
	end
	return count
end

function Voices:Count(scope)
	local n = 0
	for _, v in self.active do if not scope or under(v.owner, scope) then n += 1 end end
	return n
end

-- One idle Sound per name, so the first use does not have to download. Returns the new ones.
function Voices:Warm(names)
	local out = {}
	for _, name in names do
		local def = self:def(name)
		if def and def.id ~= "" and not (self.idle[name] and #self.idle[name] > 0) then
			local sound = self:take(name)
			sound.Parent = self.env.home
			self:keep(name, sound)
			table.insert(out, sound)
		end
	end
	return out
end

function Voices:Destroy()
	for _, v in table.clone(self.active) do self:release(v) end
	for _, list in self.idle do for _, sound in list do sound:Destroy() end end
	table.clear(self.idle)
	table.clear(self.order)
	self.idleCount = 0
end
Voices.under = under
return Voices
