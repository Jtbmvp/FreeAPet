--!nonstrict
-- CLIENT. Volumes. Three settings (Master, Music, SFX, 0..1) drive the four SoundGroups the game already has.
-- The groups stay directly under SoundService, because seven live scripts look for them there by name; Master is
-- therefore a factor on each of them, not a parent group.
-- The live On/Off switches write group.Volume themselves. That still works: 0 written from outside mutes the
-- whole setting (so "Sound Effects" also silences UI and ambience), anything else unmutes it.
local Mixer = {}
Mixer.__index = Mixer
Mixer.BASE = table.freeze({ Music = 0.6, SFX = 0.8, UI = 0.7, Ambience = 0.7 }) -- the live volumes
Mixer.SETTING = table.freeze({ Music = "Music", SFX = "SFX", UI = "SFX", Ambience = "SFX" })

-- groupOf(name) returns the live SoundGroup; saved = { Master?, Music?, SFX? }
function Mixer.new(groupOf, saved)
	local self = setmetatable({ groups = {}, level = { Master = 1, Music = 1, SFX = 1 }, muted = {}, wrote = {}, connections = {} }, Mixer)
	for name in Mixer.BASE do
		local group = groupOf(name)
		self.groups[name] = group
		if group.Volume == 0 and Mixer.SETTING[name] == name then self.muted[name] = true end -- switched off before we started
	end
	for key, value in saved or {} do
		if self.level[key] then self.level[key] = Mixer.clean(value) or self.level[key] end
	end
	self:apply()
	for name, group in self.groups do
		table.insert(self.connections, group:GetPropertyChangedSignal("Volume"):Connect(function() self:outside(name) end))
	end
	return self
end

function Mixer.clean(value)
	return if type(value) == "number" and value == value then math.clamp(value, 0, 1) else nil
end

function Mixer:effective(name)
	local setting = Mixer.SETTING[name]
	return if self.muted[setting] then 0 else Mixer.BASE[name] * self.level.Master * self.level[setting]
end

function Mixer:apply()
	for name, group in self.groups do
		self.wrote[name] = self:effective(name)
		group.Volume = self.wrote[name]
	end
end

-- Another script wrote the volume (the settings screen's switches).
function Mixer:outside(name)
	local now = self.groups[name].Volume
	if math.abs(now - self.wrote[name]) < 0.001 then return end
	if Mixer.SETTING[name] == name then self.muted[name] = if now == 0 then true else nil end
	self:apply()
end

function Mixer:Set(setting, value)
	local v = Mixer.clean(value)
	if not self.level[setting] or not v then return false end
	self.level[setting] = v
	if setting ~= "Master" then self.muted[setting] = nil end
	self:apply()
	return true
end

function Mixer:Get(setting)
	return if self.muted[setting] then 0 else self.level[setting]
end

function Mixer:Destroy()
	for _, c in self.connections do c:Disconnect() end
	table.clear(self.connections)
end

return Mixer
