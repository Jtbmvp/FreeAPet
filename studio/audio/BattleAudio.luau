--!nonstrict
-- CLIENT. Listens to the battle's own presentation cues and plays the matching sounds. It changes nothing in the
-- battle scripts and cannot delay them: CinematicDirector.Cue and CapsulePresentation.Cue are one-way events.
local Cues = require(script.Parent.AudioCues).cues
local Battle = {}

-- The battle view only names the status in its text for these two events.
function Battle.statusIn(text)
	if type(text) ~= "string" then return nil end
	local name = string.match(text, " to (%a+)!$")
	return if name and Cues[`status.{name}.tick`] then name else nil
end

function Battle.statusCue(e)
	local change = e.change
	if change == "resist" then return "status.resist" end
	if change == "notApplied" then return "status.miss" end
	if change == "extend" then return "status.extend" end
	local ending = change == "expire" or change == "cleanse"
	if e.stat then
		if ending then return "status.finish" end
		return `status.{e.stat}{if (e.percent or 0) >= 0 then "Up" else "Down"}`
	end
	local name = type(e.statusId) == "string" and string.match(e.statusId, "[^.]+$")
	local id = `status.{name}.{if ending then "finish" else "apply"}`
	return if Cues[id] then id else "status.finish"
end

-- signals: { battle, capsule }; registry = Combat.Registry; capsules = Combat.Capsules
-- attacks: true = also play attack sounds from our own library. Otherwise attacks sound only if audio.attacks is set
-- (Audio:UseAttackSounds), so a separate attack sound system is never doubled.
-- theirs: true = the game's own battle sounds (Claude 1's Config.BattleSounds, played by AttackVfx and
-- CapsulePresentation) are there. They win: here only the moments they have no sound for are played.
local GAPS = { ["battle.switch"] = true, ["status.miss"] = true, ["capsule.Landing"] = true, ["capsule.Activation"] = true, ["capsule.Closing"] = true }
function Battle.theirs(sounds)
	local s = type(sounds) == "table" and sounds["battle.fight"]
	return type(s) == "table" and type(s.id) == "string" and s.id ~= ""
end
function Battle.new(audio, signals, registry, capsules, attacks, theirs)
	local self, begun = { connections = {} }, nil
	local function play(id)
		if theirs and not GAPS[id] then return end
		audio:PlaySound(id, { owner = "battle" })
	end
	local function strength(id)
		local a = registry.abilities[id]
		return if a then math.clamp((a.damage or 0) / 175, 0, 1) else 0
	end

	local function speaks() return not theirs and (attacks == true or audio.attacks ~= nil) end

	function self.cue(_, serial, phase, e)
		e = if type(e) == "table" then e else {}
		if phase == "WildBattleIntro" then
			play("battle.start")
		elseif phase == "OpponentIntroduction" or phase == "PlayerPetIntroduction" then
			if type(e.speciesId) == "string" and speaks() then audio:Preload(audio:AttackSoundsOf(e.speciesId)) end
		elseif phase == "FightAnnouncement" then
			play("battle.fight")
		elseif phase == "Anticipation" then
			if e.abilityId and speaks() then
				begun = audio:PlayBattleSound(e.abilityId, "begin", { strength = strength(e.abilityId) })
			end
		elseif phase == "Impact" then
			if e.abilityId and speaks() then
				if begun then begun.stop(0.1) end -- a long wind-up must not run over the hit
				begun = nil
				audio:PlayBattleSound(e.abilityId, "hit", { strength = strength(e.abilityId) })
			end
		elseif phase == "CriticalHit" then
			play("battle.critical")
		elseif phase == "BattleItem" then
			play(if Cues[`item.{e.itemId}`] then `item.{e.itemId}` else "battle.heal")
		elseif phase == "StatusApplication" then
			play(Battle.statusCue(e))
		elseif phase == "PeriodicDamage" then
			local name = Battle.statusIn(e.text)
			play(if name then `status.{name}.tick` else "status.Poison.tick")
		elseif phase == "Healing" then
			play("battle.heal")
		elseif phase == "Feedback" then
			local name = Battle.statusIn(e.text)
			if e.effect == "energy" then play("battle.energy") elseif name then play(`status.{name}.tick`) end
		elseif phase == "PetSwitch" then
			play("battle.switch")
		elseif phase == "PetFainted" then
			play("battle.faint")
		elseif phase == "BattleVictory" or phase == "BattleDefeat" then
			audio:PlaySound(if phase == "BattleVictory" then "battle.victory" else "battle.defeat", { owner = "result" })
		elseif phase == "Escape" and serial and e.speciesId then -- the battle's end; a timeout also uses this name
			audio:PlaySound("battle.escape", { owner = "result" })
		elseif phase == "Cleanup" then
			begun = nil
			audio:StopOwnedSounds("battle", 0.25)
		end
	end

	function self.capsule(id, name)
		local def = capsules.byId[id]
		play("capsule." .. tostring(name))
		if not def then return end
		if def.biome and Cues[`capsule.{def.biome}.{name}`] then play(`capsule.{def.biome}.{name}`) end
		if (id == "Master" or def.biome) and Cues[`capsule.premium.{name}`] then play(`capsule.premium.{name}`) end
	end

	table.insert(self.connections, signals.battle:Connect(self.cue))
	table.insert(self.connections, signals.capsule:Connect(self.capsule))
	function self.stop()
		for _, c in self.connections do c:Disconnect() end
		table.clear(self.connections)
		audio:CleanupContext("battle")
		audio:CleanupContext("result")
	end
	return self
end

return Battle
