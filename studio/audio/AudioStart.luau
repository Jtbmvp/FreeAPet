--!nonstrict
-- CLIENT. Puts the pieces together according to AudioFlags. start(flags?) returns the running audio, or nil.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Start = {}

function Start.group(Sfx)
	return function(name)
		if name ~= "UI" then return Sfx.Group(name) end
		local ui = SoundService:FindFirstChild("UI") -- UIButtonSounds makes this one, or finds ours
		if not ui then
			ui = Instance.new("SoundGroup")
			ui.Name, ui.Volume, ui.Parent = "UI", 0.7, SoundService
		end
		return ui
	end
end

-- The sounds needed at once: screens, shops, the flow of a battle, capsules. Abilities load when a battle begins.
function Start.common(cues)
	local out, seen = {}, {}
	for id, cue in cues do
		if string.find(id, "^ui%.") or string.find(id, "^merchant%.") or string.find(id, "^battle%.") or string.find(id, "^capsule%.%u%l+$") then
			for _, l in cue.layers do
				if not seen[l.sound] then
					seen[l.sound] = true
					table.insert(out, l.sound)
				end
			end
		end
	end
	return out
end

function Start.start(flags)
	local here = script.Parent
	local Audio, Settings = require(here.Audio), require(here.AudioSettings)
	flags = flags or require(here.AudioFlags)
	if not flags.runtime or Audio.current then return Audio.current end
	local shared, player = ReplicatedStorage:WaitForChild("Shared"), Players.LocalPlayer
	local group = Start.group(require(shared.Sfx))
	local audio = Audio.new(Audio.realEnv(group), Settings.saved(player))
	Audio.current = audio
	audio.parts = { settings = Settings.follow(audio, player) }
	if flags.music or flags.ambience then
		audio.parts.world = require(here.WorldAudio).new(audio, player, { music = flags.music, ambience = flags.ambience })
	end
	audio:Preload(Start.common(require(here.AudioCues).cues))
	if flags.battle then
		local battle = player:WaitForChild("PlayerScripts"):WaitForChild("Client"):WaitForChild("Battle")
		local Battle, named = require(here.BattleAudio), shared.Config:FindFirstChild("BattleSounds")
		local theirs = named ~= nil and Battle.theirs(require(named))
		audio.parts.battle = Battle.new(audio, {
			battle = require(battle:WaitForChild("CinematicDirector")).Cue,
			capsule = require(battle:WaitForChild("CapsulePresentation")).Cue,
		}, require(shared.Combat.Registry), require(shared.Combat.Capsules), flags.attacks == true, theirs)
	end
	audio.names = flags.names == true
	audio.event = require(here.EventAudio).new(audio, flags.christmas == true)
	return audio
end

function Start.stop()
	local audio = require(script.Parent.Audio).current
	if not audio then return end
	for _, c in audio.parts.settings do c:Disconnect() end
	if audio.parts.world then audio.parts.world.stop() end
	if audio.parts.battle then audio.parts.battle.stop() end
	audio:Destroy()
end

return Start
