--!nonstrict
-- CLIENT. The one music player. Each part of the game asks for a track in its own context; the strongest context is
-- heard, and when it ends the next one comes back by itself (exploration continues where it was).
-- It replaces IslandMusic: never run both (AudioFlags.music and the IslandMusic patch take care of that).
local Assets = require(script.Parent.AudioAssets)
local Music = {}
Music.__index = Music
Music.PRIORITY = table.freeze({ exploration = 10, quest = 20, merchant = 20, combat = 40, pvp = 45, boss = 60, event = 70 })
Music.FADE, Music.MIN_FADE, Music.MAX_FADE = 1.5, 0.15, 4

-- env as in AudioVoices, plus muffle(on)
function Music.new(env)
	return setmetatable({ env = env, wanted = {}, ducks = {}, sounds = {}, cancels = {}, current = nil, leaving = nil, muffled = false }, Music)
end

-- The track really played: a placeholder uses its fallback; nil = nothing to play.
function Music.resolve(name)
	local def, tries = Assets.tracks[name], 0
	while def and def.id == "" and def.fallback and tries < 4 do
		name, tries = def.fallback, tries + 1
		def = Assets.tracks[name]
	end
	return if def and def.id ~= "" then name else nil
end

function Music:to(name, volume, seconds, done)
	if self.cancels[name] then self.cancels[name]() end
	self.cancels[name] = self.env.fade(self.sounds[name], volume, seconds, function()
		self.cancels[name] = nil
		if done then done() end
	end)
end

function Music:halt(name)
	if self.cancels[name] then self.cancels[name]() end
	self.cancels[name] = nil
	local sound = self.sounds[name]
	sound.Volume = 0
	if Assets.tracks[name].resume then sound:Pause() else sound:Stop() end
	if self.leaving == name then self.leaving = nil end
end

function Music:render(seconds)
	local fade = math.clamp(seconds or Music.FADE, Music.MIN_FADE, Music.MAX_FADE)
	local best, rank = nil, -math.huge
	for context, w in self.wanted do
		if Music.PRIORITY[context] > rank then best, rank = w, Music.PRIORITY[context] end
	end
	local muffled = best ~= nil and best.muffled == true
	if muffled ~= self.muffled then
		self.muffled = muffled
		self.env.muffle(muffled)
	end
	local name = best and best.track
	if name ~= self.current then
		local old = self.current
		self.current = name
		if self.leaving and self.leaving ~= name then self:halt(self.leaving) end -- never more than two at once
		self.leaving = nil
		if old then
			self.leaving = old
			self:to(old, 0, fade, function() self:halt(old) end)
		end
		if name then
			local sound = self.sounds[name]
			if not sound then
				sound = self.env.make()
				sound.Name, sound.SoundId, sound.Looped, sound.Volume = "Music_" .. name, Assets.tracks[name].id, true, 0
				sound.SoundGroup, sound.Parent = self.env.group("Music"), self.env.home
				self.sounds[name] = sound
			end
			if not sound.IsPlaying then
				if Assets.tracks[name].resume and sound.IsPaused then sound:Resume() else sound:Play() end
			end
		end
	end
	if name then
		local volume = Assets.tracks[name].volume * (best.scale or 1)
		for _, factor in self.ducks do volume *= factor end
		if volume ~= self.level or name ~= self.levelOf then
			self.level, self.levelOf = volume, name
			self:to(name, volume, fade)
		end
	else
		self.level, self.levelOf = nil, nil
	end
end

-- o: scale, muffled, fade. False if there is nothing to play for that name.
function Music:Play(context, track, o)
	assert(Music.PRIORITY[context], `unknown music context {context}`)
	local name = Music.resolve(track)
	if not name then return false end
	o = o or {}
	local w = self.wanted[context]
	if w and w.track == name and w.scale == (o.scale or 1) and w.muffled == (o.muffled == true) then return true end
	self.wanted[context] = { track = name, scale = o.scale or 1, muffled = o.muffled == true }
	self:render(o.fade)
	return true
end

function Music:Stop(context, seconds)
	if not self.wanted[context] then return false end
	self.wanted[context] = nil
	self:render(seconds)
	return true
end

function Music:Duck(key, factor, seconds) -- factor nil = back to normal
	if self.ducks[key] == factor then return end
	self.ducks[key] = factor
	self:render(seconds or 0.6)
end

function Music:Playing()
	local n = 0
	for _, sound in self.sounds do if sound.IsPlaying then n += 1 end end
	return n
end

function Music:Destroy()
	for name, cancel in table.clone(self.cancels) do cancel() self.cancels[name] = nil end
	for _, sound in self.sounds do sound:Destroy() end
	table.clear(self.sounds)
	table.clear(self.wanted)
	self.current, self.leaving, self.level = nil, nil, nil
	if self.muffled then self.env.muffle(false) end
end

return Music
