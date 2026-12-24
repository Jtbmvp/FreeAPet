--!strict
-- InteriorMood (MIDAS, 2026-11-29). LocalScript in StarterPlayer.StarterPlayerScripts (outside the
-- Client folder). While the player is inside an interior (player attribute InInterior, set by
-- InteriorDoorsServer), it tweens the global lighting to a warm, dim indoor look so the room is lit
-- by its torches instead of the outdoor sky/ambient (the castle used to look blown out).
-- On entry it snapshots the outdoor values; on exit it tweens back to them. ZoneMood /
-- KingdomAmbience / MapV6Mood may start tweens at the same time, so it re-asserts every 0.5 s
-- while inside (newest tween on a property wins).
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local hex = Color3.fromHex

type Goals = { [string]: any }
local INDOOR: { [string]: Goals } = {
	Lighting = {
		Brightness = 0.8,
		Ambient = hex("#5C4E52"),
		OutdoorAmbient = hex("#6A5C5E"),
		ExposureCompensation = -0.2,
		EnvironmentDiffuseScale = 0.25,
		EnvironmentSpecularScale = 0.2,
	},
	Atmosphere = { Density = 0.2, Haze = 0, Glare = 0, Color = hex("#3A2E2A"), Decay = hex("#2A2228") },
	ColorCorrection = { TintColor = hex("#FFE6CC"), Saturation = -0.05, Contrast = 0.12, Brightness = -0.03 },
	Bloom = { Intensity = 0.3, Size = 18, Threshold = 1.8 },
	SunRays = { Intensity = 0 },
}
-- 2026-12-18: the igloo is Mr. Frost's lair (snow biome villain): cold, blue and darker.
local LAIR: { [string]: Goals } = {
	Lighting = {
		Brightness = 0.6,
		Ambient = hex("#3E4A66"),
		OutdoorAmbient = hex("#46526E"),
		ExposureCompensation = -0.45,
		EnvironmentDiffuseScale = 0.2,
		EnvironmentSpecularScale = 0.3,
	},
	Atmosphere = { Density = 0.25, Haze = 0, Glare = 0, Color = hex("#2C3A55"), Decay = hex("#1E2638") },
	ColorCorrection = { TintColor = hex("#CFE4FF"), Saturation = -0.15, Contrast = 0.15, Brightness = -0.05 },
	Bloom = { Intensity = 0.5, Size = 20, Threshold = 1.4 },
	SunRays = { Intensity = 0 },
}
-- 2026-12-18: every interior is now a villain's lair (ReplicatedStorage.Villains): darker, each with its own tint.
local function lair(ambient: string, outdoor: string, atmo: string, decay: string, tint: string, bloom: number): { [string]: Goals }
	return {
		Lighting = {
			Brightness = 0.55,
			Ambient = hex(ambient),
			OutdoorAmbient = hex(outdoor),
			ExposureCompensation = -0.5,
			EnvironmentDiffuseScale = 0.2,
			EnvironmentSpecularScale = 0.25,
		},
		Atmosphere = { Density = 0.28, Haze = 0, Glare = 0, Color = hex(atmo), Decay = hex(decay) },
		ColorCorrection = { TintColor = hex(tint), Saturation = -0.12, Contrast = 0.18, Brightness = -0.06 },
		Bloom = { Intensity = bloom, Size = 20, Threshold = 1.4 },
		SunRays = { Intensity = 0 },
	}
end
local CABIN_LAIR = lair("#3E3528", "#463C2E", "#2E2A1E", "#1E1A12", "#FFE2C2", 0.35) -- Bram: smoky, ember-lit
local PYRAMID_LAIR = lair("#3E3A2A", "#463F2C", "#2E2C18", "#1C1C10", "#E8FFD0", 0.5) -- Old Mummy: cursed green
local CASTLE_LAIR = lair("#363650", "#3C3C5A", "#24243C", "#18182A", "#D8DCFF", 0.5) -- Sir Gareth: cold, spectral
local _ = INDOOR -- kept for reference (the old warm castle look)
local ROOMS = { Castle = CASTLE_LAIR, Igloo = LAIR, Cabin = CABIN_LAIR, Pyramid = PYRAMID_LAIR }

local targets: { [string]: Instance? } = {
	Lighting = Lighting,
	Atmosphere = Lighting:FindFirstChild("PetBattlesAtmosphere") or Lighting:FindFirstChildOfClass("Atmosphere"),
	ColorCorrection = Lighting:FindFirstChild("PetBattlesColor") or Lighting:FindFirstChildOfClass("ColorCorrectionEffect"),
	Bloom = Lighting:FindFirstChild("PetBattlesBloom") or Lighting:FindFirstChildOfClass("BloomEffect"),
	SunRays = Lighting:FindFirstChild("PetBattlesSunRays") or Lighting:FindFirstChildOfClass("SunRaysEffect"),
}

local tweens: { Tween } = {}
local function play(profile: { [string]: Goals }, seconds: number)
	for _, t in tweens do
		t:Cancel()
	end
	table.clear(tweens)
	local info = TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	for group, goals in profile do
		local target = targets[group]
		if target then
			local t = TweenService:Create(target, info, goals)
			table.insert(tweens, t)
			t:Play()
		end
	end
end

local function snapshot(profile: { [string]: Goals }): { [string]: Goals }
	local out = {}
	for group, goals in profile do
		local target = targets[group] :: any
		if target then
			out[group] = {}
			for key in goals do
				out[group][key] = target[key]
			end
		end
	end
	return out
end

local active: { [string]: Goals }? = nil
local saved: { [string]: Goals }? = nil

local function refresh()
	local room = player:GetAttribute("InInterior")
	local profile = if typeof(room) == "string" then ROOMS[room] else nil
	if profile and profile ~= active then
		saved = saved or snapshot(profile)
		active = profile
		play(profile, 0.6) -- the screen is black during the door transition
	elseif not profile and active then
		active = nil
		if saved then
			play(saved, 0.8)
		end
		saved = nil
	end
end
player:GetAttributeChangedSignal("InInterior"):Connect(refresh)
refresh()

local function drifted(profile: { [string]: Goals }): boolean
	local l = profile.Lighting
	return math.abs(Lighting.Brightness - l.Brightness) > 0.05
		or math.abs(Lighting.ExposureCompensation - l.ExposureCompensation) > 0.05
end

while player.Parent do
	task.wait(0.5)
	local profile = active
	if profile and drifted(profile) then
		local busy = false
		for _, t in tweens do
			if t.PlaybackState == Enum.PlaybackState.Playing then
				busy = true
			end
		end
		if not busy then
			play(profile, 0.4)
		end
	end
end
