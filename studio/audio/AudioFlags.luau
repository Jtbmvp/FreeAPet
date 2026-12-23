--!strict
-- Phase 10 switches. ALL OFF: nothing here plays, and IslandMusic, UIButtonSounds and the rest work as before.
return table.freeze({
	runtime = false, -- everything below needs this
	music = false, -- MusicDirector plays the island and battle music INSTEAD of IslandMusic (needs its patch)
	ambience = false, -- birds and wind on the islands
	attacks = false, -- OUR alternative sounds for the 140 attacks. Ignored while Claude 1's (Config.BattleSounds) are in the game
	battle = false, -- results, pet switch, and whatever Claude 1's battle sounds do not cover
	names = false, -- the old Sfx.Play names (notify, levelUp, heal...) (needs the Sfx patch)
	christmas = false, -- Krampus event sounds; also needs EventAudio.verified
})
