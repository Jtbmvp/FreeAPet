--!nonstrict
-- PROPOSED edits to four live scripts, as exact text replacements. NOT APPLIED. With the flags off every patched
-- script behaves as it does today. source(name, original) -> patched text; errors on an unexpected original.
-- PetSettingsService and DesignHud are the shared settings scripts: agree with Claude 1 before applying them.
local Patches = {}
Patches.path = {
	IslandMusic = "StarterPlayer.StarterPlayerScripts", Sfx = "ReplicatedStorage.Shared",
	PetSettingsService = "ServerScriptService.Server.Services", DesignHud = "StarterPlayer.StarterPlayerScripts.Client.Controllers",
}
local edits = {
	IslandMusic = {
		{ [[local group: SoundGroup = Sfx.Group("Music")
]], [[local group: SoundGroup = Sfx.Group("Music")
-- Phase 10: Shared.Audio.MusicDirector plays these tracks instead while AudioFlags.music is on.
local audioFolder = ReplicatedStorage.Shared:FindFirstChild("Audio")
local audioFlags = audioFolder and require(audioFolder.AudioFlags)
if audioFlags and audioFlags.runtime and audioFlags.music then
	return
end
]] },
	},
	Sfx = {
		{ [[function Sfx.Play(name: string)
]], [[-- Phase 10: Shared.Audio plays these names while AudioFlags.names is on.
local function phase10(): any
	local folder = RunService:IsClient() and ReplicatedStorage.Shared:FindFirstChild("Audio")
	local audio = folder and (require(folder.Audio) :: any).current
	return if audio and audio.names then audio else nil
end

function Sfx.Play(name: string)
	local audio = phase10()
	if audio and audio:PlayNamed(name) then
		return
	end
]] },
	},
	PetSettingsService = {
		{ [[local requests: {]], [[-- Volumes in percent, saved next to the two pet preferences. Missing = 100.
local VOLUMES = { masterVolume = "MasterVolume", musicVolume = "MusicVolume", sfxVolume = "SfxVolume" }
local function volume(value: unknown): number?
	return if type(value) == "number" and value >= 0 and value <= 100 and value % 1 == 0 then value else nil
end
local requests: {]] },
		{ [[	player:SetAttribute("HidePetsFromOthers", if saved then saved.hidePetsFromOthers else true)
]], [[	player:SetAttribute("HidePetsFromOthers", if saved then saved.hidePetsFromOthers else true)
	for key, attribute in VOLUMES do
		player:SetAttribute(attribute, if saved then volume(saved[key]) or 100 else 100)
	end
]] },
		{ [[			(key ~= "showPets" and key ~= "hidePetsFromOthers")
			or typeof(value) ~= "boolean"
			or select("#", ...) ~= 0
]], [[			select("#", ...) ~= 0
			or typeof(key) ~= "string"
			or (VOLUMES[key] and not volume(value))
			or (not VOLUMES[key] and ((key ~= "showPets" and key ~= "hidePetsFromOthers") or typeof(value) ~= "boolean"))
]] },
		{ [[		if key == "showPets" then
			saved.showPets = value :: boolean
]], [[		if VOLUMES[key] then
			saved[key] = value :: number
		elseif key == "showPets" then
			saved.showPets = value :: boolean
]] },
	},
	DesignHud = {
		{ [[	local function refreshSettings()
		Settings:SetRows({
]], [[	-- Phase 10: with Shared.Audio running, three volume rows replace the Music and Sound Effects switches.
	local audioFolder = ReplicatedStorage.Shared:FindFirstChild("Audio")
	local AudioSettings = audioFolder and require(audioFolder.AudioSettings) :: any
	local function audioNow(): any
		return audioFolder and (require(audioFolder.Audio) :: any).current
	end
	local function withVolumes(rows: { any }): { any }
		local audio = audioNow()
		if not audio then
			return rows
		end
		local out = AudioSettings.rows(audio)
		for _, row in rows do
			if row.key ~= "music" and row.key ~= "sfx" then
				table.insert(out, row)
			end
		end
		return out
	end
	local function refreshSettings()
		Settings:SetRows(withVolumes({
]] },
		{ [[				value = VisualSettings.Quality(),
				options = VisualSettings.Levels,
			},
		})
]], [[				value = VisualSettings.Quality(),
				options = VisualSettings.Levels,
			},
		}))
]] },
		{ [[		elseif key == "music" then
			music.Volume =]], [[		elseif audioNow() and AudioSettings.choose(audioNow(), key, value, function(k: string, v: number)
			return (require(ReplicatedStorage.Shared.Remotes) :: any).GetFunction("SetPetSetting"):InvokeServer(k, v)
		end) then
			return
		elseif key == "music" then
			music.Volume =]] },
	},
}
function Patches.source(name, original)
	local text = original
	for i, edit in edits[name] do
		local a, b = string.find(text, edit[1], 1, true)
		assert(a and not string.find(text, edit[1], b + 1, true), `{name}: edit {i} does not match exactly once`)
		text = string.sub(text, 1, a - 1) .. edit[2] .. string.sub(text, b + 1)
	end
	return text
end
return Patches
