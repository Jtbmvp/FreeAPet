--!strict
-- Krampus Christmas event. PREPARED, NOT ACTIVE: there is no Krampus code in the game yet, so every id below is a
-- proposal and nothing plays until verified = true AND AudioFlags.christmas = true.
-- When the real ids exist, change only the left-hand names here.
local layer = require(script.Parent.AudioCues).layer
local Event = { verified = false }

local function list(...: string): { any }
	local out = {}
	for i, text in { ... } do out[i] = layer(text) end
	return out
end
-- context -> { layers?, music?, stop?, priority, duck, duckFor }
Event.contexts = table.freeze({
	announcement = { layers = list("bellToll 0.7 0.8", "sleighBells 0.6 0.9 0.4", "bellToll 0.7 0.7 1.4"), priority = 5, duck = 0.3, duckFor = 3 },
	gingerbread = { layers = list("pop 0.4 1.3", "magicTwirl 0.35 1.2 0.05", "sleighBells 0.4 1.2 0.1"), priority = 3 },
	bossPreparation = { layers = list("chainRattle 0.5 0.8", "energyGrowl 0.4 0.7 0.3"), music = "krampusPrelude", priority = 5 },
	introduction = { layers = list("boomReverb 0.7 0.8", "evilLaugh 0.7 0.8 0.5", "chains 0.45 0.8 1.2"), priority = 5, duck = 0.2, duckFor = 4 },
	battle = { music = "krampusBattle", priority = 5 },
	victory = { layers = list("chains 0.45 0.9", "stingWin 0.5 1 0.3", "sleighBells 0.6 1.1 0.6"), stop = true, priority = 5, duck = 0.2, duckFor = 5 },
	defeat = { layers = list("evilLaugh 0.7 0.75", "bellToll 0.7 0.6 0.2"), stop = true, priority = 5, duck = 0.3, duckFor = 3 },
	exclusiveReward = { cue = "reward.exclusive", priority = 5 },
})
-- Names already reserved by CinematicProfile for a boss cinematic -> context.
Event.cinematic = table.freeze({
	DarkParticles = "bossPreparation", BlackSnow = "announcement", EventMusic = "battle", ExclusiveReward = "exclusiveReward",
	BossIntroduction = "introduction", BossMusic = "battle", BossVictory = "victory", BossDefeat = "defeat",
})
-- Proposed special attacks: "begin" and "hit" as in AbilityAudio.
Event.attacks = table.freeze({
	["Krampus.CoalBurst"] = { begin = list("sandSlide 0.5 0.8", "energyGrowl 0.4 0.8 0.05"), hit = list("fireBurst2 0.7 0.85", "rockSmash 0.6 0.9 0.03", "flameLicks 0.4 0.9 0.16") },
	["Krampus.ChainsPunishment"] = { begin = list("chainRattle 0.6 0.9", "whipCrack 0.5 0.9 0.15"), hit = list("chains 0.6 0.85", "hitHeavy 0.7 0.8 0.03") },
	["Krampus.NightmareBell"] = { begin = list("ghostExhale 0.6 0.8"), hit = list("bellToll 0.9 0.6", "darkSting 0.6 0.8 0.05", "timeWarp 0.5 0.8 0.16") },
	["Krampus.NaughtyList"] = { begin = list("page 0.7 0.8"), hit = list("whipCrack 0.5 0.8", "magicGrowl 0.6 0.7 0.03", "evilLaugh 0.45 0.8 0.2") },
})
Event.statuses = table.freeze({ Naughty = { apply = list("page 0.5 0.9", "magicGrowl 0.5 0.8 0.05"), tick = list("magicGrowl 0.35 0.9"), finish = list("magicChime 0.5 1") } })

-- audio: the Audio facade. Returns false and stays silent while the event is not verified and switched on.
function Event.new(audio: any, allowed: boolean): any
	local self = {}
	local on = allowed and Event.verified
	function self.play(context: string): boolean
		local c: any = (Event.contexts :: any)[context]
		if not on or not c then return false end
		if c.stop then audio:StopMusic("event") end
		if c.music then audio:PlayMusic("event", c.music) end
		if c.cue then audio:PlaySound(c.cue, { owner = "event" }) end
		if c.layers then audio:PlayLayers(c.layers, { owner = "event", priority = c.priority, duck = c.duck, duckFor = c.duckFor }) end
		return true
	end
	function self.cinematic(name: string): boolean
		local context = (Event.cinematic :: any)[name]
		return context ~= nil and self.play(context)
	end
	function self.attack(id: string, part: string): boolean
		local a: any = (Event.attacks :: any)[id]
		if not on or not a then return false end
		audio:PlayLayers(a[part], { owner = "event", priority = 4 })
		return true
	end
	function self.stop() audio:CleanupContext("event") end
	return self
end
return Event
