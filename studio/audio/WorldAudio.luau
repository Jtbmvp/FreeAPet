--!nonstrict
-- CLIENT. Island, interior and battle music, and island ambience, from the player attributes the server sets:
-- Zone, InInterior, InBattle, InDialog, EventMusic (an event film brings its own sound: silence). The music rules are IslandMusic's, unchanged.
local Cues = require(script.Parent.AudioCues)
local World = {}
World.BY_ZONE = table.freeze({ Base = "lobby", Forest = "forest", Desert = "desert", Ice = "ice", Kingdom = "kingdom" })
World.INTERIOR = table.freeze({ cabin = "forest", igloo = "ice", pyramid = "desert", castle = "castle" })

-- state { Zone, InInterior, InBattle, InDialog } -> track, scale, muffled
function World.exploration(state)
	local track, scale, muffled = World.BY_ZONE[state.Zone] or "lobby", 1, false
	local inside = state.InInterior
	if type(inside) == "string" and inside ~= "" then
		for word, name in World.INTERIOR do
			if string.find(string.lower(inside), word, 1, true) then
				track = name
				break
			end
		end
		if track ~= "castle" then scale, muffled = 0.55, true end
	end
	return track, scale, muffled
end

-- options: { music, ambience, random }
function World.new(audio, player, options)
	local self = { connections = {}, zone = nil, voice = nil }
	local random = options.random or Random.new()
	local cancelCall = nil
	local function state()
		return { Zone = player:GetAttribute("Zone"), InInterior = player:GetAttribute("InInterior"), InBattle = player:GetAttribute("InBattle"), InDialog = player:GetAttribute("InDialog"), EventMusic = player:GetAttribute("EventMusic") }
	end
	local function call(def)
		cancelCall = audio.env.after(random:NextNumber(def.every[1], def.every[2]), function()
			if not player:GetAttribute("InBattle") then
				audio:PlaySound(def.calls[random:NextInteger(1, #def.calls)], { owner = "ambience", speed = random:NextNumber(0.92, 1.06) })
			end
			call(def)
		end)
	end
	local function ambience(s)
		local inside = type(s.InInterior) == "string" and s.InInterior ~= ""
		local zone = if inside or s.EventMusic then nil else s.Zone
		local def = Cues.ambience[zone]
		if zone ~= self.zone then
			self.zone = zone
			if cancelCall then cancelCall() end
			cancelCall, self.voice = nil, nil
			audio:StopOwnedSounds("ambience", 2)
			if def then
				self.voice = audio.voices:Play(def.sound, { owner = "ambience", group = "Ambience", volume = def.volume, speed = def.speed, loop = true, fadeIn = 2, priority = 5 })
				if def.calls then call(def) end
			end
		end
		local level = if s.InBattle then 0.35 elseif s.InDialog then 0.6 else 1
		if self.voice and level ~= (self.voice.duck or 1) then
			self.voice.duck = level
			audio.voices:Level(self.voice, level, 0.8)
		end
	end
	function self.refresh()
		local s = state()
		if options.music then
			local track, scale, muffled = World.exploration(s)
			audio:PlayMusic("exploration", track, { scale = if s.EventMusic then 0 else scale, muffled = muffled })
			audio.music:Duck("dialog", if s.InDialog then 0.6 else nil, 1.5)
			if s.InBattle and not s.EventMusic then audio:PlayMusic("combat", "battle") else audio:StopMusic("combat") end
		end
		if options.ambience then ambience(s) end
	end
	for _, name in { "Zone", "InInterior", "InBattle", "InDialog", "EventMusic" } do
		table.insert(self.connections, player:GetAttributeChangedSignal(name):Connect(self.refresh))
	end
	self.refresh()
	function self.stop()
		for _, c in self.connections do c:Disconnect() end
		table.clear(self.connections)
		if cancelCall then cancelCall() end
		audio:StopOwnedSounds("ambience", 0.2)
		audio:StopMusic("combat", 0.2)
		audio:StopMusic("exploration", 0.2)
	end
	return self
end

return World
