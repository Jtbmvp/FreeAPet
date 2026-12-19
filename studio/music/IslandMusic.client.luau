--!nonstrict
-- IslandMusic (MIDAS, 2026-11-30): one looping theme per island, crossfaded (1.5 s).
-- Area = player attributes set by the server: Zone (Base/Forest/Desert/Ice/Kingdom,
-- from Map.Zones), InInterior (room name from InteriorDoorsServer), InBattle (wild + 1v1).
-- Plays through SoundService.Music (Shared.Sfx group), so the Settings "Music" toggle
-- mutes it. Interiors reuse the island theme quieter and muffled (EQ); the castle has
-- its own track. Ducks a little during NPC dialogs (InDialog).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Sfx = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sfx"))
local group: SoundGroup = Sfx.Group("Music")

local FADE = TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
local MUFFLE = TweenInfo.new(0.8, Enum.EasingStyle.Sine)

-- Roblox licensed library (APM / DistroKid), free for any experience.
local TRACKS = {
	lobby = { id = 70622209519675, volume = 0.45 }, -- Frosty The Snowman (user pick, 2026-12-05)
	forest = { id = 9043255712, volume = 0.5 }, -- Growing Sunshine (APM, 147 s): uplifting nature orchestral (Awakening Forest was near-silent)
	desert = { id = 138183693923881, volume = 0.4 }, -- Mystic Sunset in the Arabian Desert
	ice = { id = 9042151938, volume = 0.38 }, -- Peaceful Grace (b) (KPM, 180 s): calm warm strings; the user hated Snowlight Promise and The Winter Adventure (2026-12-19)
	kingdom = { id = 122110178752633, volume = 0.45 }, -- Whispers of Avalon: eerie medieval
	castle = { id = 114382294617189, volume = 0.4 }, -- Castle Library: castle interior
	battle = { id = 108206225232861, volume = 0.5 }, -- Kickback (122 s): energetic, wild battles and 1v1
}
local BY_ZONE = { Base = "lobby", Forest = "forest", Desert = "desert", Ice = "ice", Kingdom = "kingdom" }
local INTERIOR_ZONE = { cabin = "forest", igloo = "ice", pyramid = "desert", castle = "castle" }

local sounds: { [string]: Sound } = {}
local function sound(key: string): Sound
	local s = sounds[key]
	if not s then
		local def = TRACKS[key]
		s = Instance.new("Sound")
		s.Name = "Music_" .. key
		s.SoundId = "rbxassetid://" .. def.id
		s.Looped = true
		s.Volume = 0
		s.SoundGroup = group
		s.Parent = SoundService
		sounds[key] = s
	end
	return s
end

-- Muffle for interiors: a low-pass-ish EQ on the music group.
local eq = group:FindFirstChild("InteriorEQ") or Instance.new("EqualizerSoundEffect")
eq.Name = "InteriorEQ"
eq.LowGain, eq.MidGain, eq.HighGain = 0, 0, 0
eq.Priority = 0
eq.Parent = group

local current: string? = nil
local currentScale = 1
local tweens: { [Sound]: Tween } = {}

local function fadeTo(s: Sound, volume: number, after: (() -> ())?)
	if tweens[s] then
		tweens[s]:Cancel()
	end
	local tw = TweenService:Create(s, FADE, { Volume = volume })
	tweens[s] = tw
	tw.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed and after then
			after()
		end
	end)
	tw:Play()
end

local function play(key: string, scale: number)
	if key == current and scale == currentScale then
		return
	end
	local target = TRACKS[key].volume * scale
	if key == current then -- same track, only the level changes (dialog duck / interior)
		currentScale = scale
		fadeTo(sound(key), target)
		return
	end
	local old = current and sounds[current]
	current, currentScale = key, scale
	if old then
		fadeTo(old, 0, function()
			if sounds[current :: string] ~= old then
				old:Stop()
			end
		end)
	end
	local s = sound(key)
	if not s.IsPlaying then
		s.TimePosition = 0
		s:Play()
	end
	fadeTo(s, target)
end

local function refresh()
	local zone = player:GetAttribute("Zone")
	local interior = player:GetAttribute("InInterior")
	local key = BY_ZONE[zone] or "lobby"
	local scale = 1
	local muffled = false
	if player:GetAttribute("InBattle") then
		key = "battle"
	elseif typeof(interior) == "string" and interior ~= "" then
		local lower = string.lower(interior)
		for word, k in INTERIOR_ZONE do
			if string.find(lower, word, 1, true) then
				key = k
				break
			end
		end
		if key ~= "castle" then
			scale, muffled = 0.55, true
		end
	end
	if player:GetAttribute("InDialog") then
		scale *= 0.6
	end
	TweenService:Create(eq, MUFFLE, { HighGain = if muffled then -18 else 0, MidGain = if muffled then -6 else 0 }):Play()
	play(key, scale)
end

for _, attr in { "Zone", "InInterior", "InBattle", "InDialog" } do
	player:GetAttributeChangedSignal(attr):Connect(refresh)
end
refresh()
