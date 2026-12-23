--!nonstrict
-- CLIENT. The three volume settings: rows for the settings screen, and saving through the existing SetPetSetting
-- remote and petSettings save (PetSettingsService patch). Without that patch they work, but only for the session.
local Players = game:GetService("Players")
local Settings = {}
Settings.STEPS = table.freeze({ "Off", "25%", "50%", "75%", "100%" })
Settings.ROWS = table.freeze({
	table.freeze({ key = "masterVolume", label = "Master Volume", setting = "Master", attribute = "MasterVolume" }),
	table.freeze({ key = "musicVolume", label = "Music", setting = "Music", attribute = "MusicVolume" }),
	table.freeze({ key = "sfxVolume", label = "Sound Effects", setting = "SFX", attribute = "SfxVolume" }),
})
local byKey = {}
for _, row in Settings.ROWS do byKey[row.key] = row end

function Settings.label(value) return Settings.STEPS[math.clamp(math.round((value or 1) * 4), 0, 4) + 1] end
function Settings.value(label)
	local at = table.find(Settings.STEPS, label)
	return if at then (at - 1) / 4 else nil
end
-- What the player saved, from the attributes the server publishes. Missing or odd values count as 100%.
function Settings.saved(player)
	local out = {}
	for _, row in Settings.ROWS do
		local v = player:GetAttribute(row.attribute)
		if type(v) == "number" and v >= 0 and v <= 100 then out[row.setting] = v / 100 end
	end
	return out
end
function Settings.rows(audio)
	local out = {}
	for _, row in Settings.ROWS do
		table.insert(out, { key = row.key, label = row.label, value = Settings.label(audio:GetVolume(row.setting)), options = Settings.STEPS })
	end
	return out
end
-- True if the key is one of ours. invoke(key, number) saves it; it may fail without any effect on the sound.
function Settings.choose(audio, key, label, invoke)
	local row, value = byKey[key], Settings.value(label)
	if not row or not value then return false end
	audio:SetVolume(row.setting, value)
	if invoke then task.spawn(pcall, invoke, key, math.round(value * 100)) end
	return true
end
-- The saved values arrive a moment after joining.
function Settings.follow(audio, player)
	player = player or Players.LocalPlayer
	local connections = {}
	for _, row in Settings.ROWS do
		table.insert(connections, player:GetAttributeChangedSignal(row.attribute):Connect(function()
			local v = player:GetAttribute(row.attribute)
			if type(v) == "number" then audio:SetVolume(row.setting, v / 100) end
		end))
	end
	return connections
end
return Settings
