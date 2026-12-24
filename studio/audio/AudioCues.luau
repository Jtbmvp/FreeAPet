--!strict
-- What each moment of the game sounds like. Every cue is one or more layers of AudioAssets sounds.
-- A layer: "sound [volume] [speed] [delay in seconds]". Options: group (default SFX), priority (1 low .. 5 never
-- dropped), gap (seconds before the same cue may play again), duck (music level while it plays) + duckFor.
export type Layer = { sound: string, volume: number, speed: number, at: number }
export type Cue = { layers: { Layer }, group: string, priority: number, gap: number, duck: number?, duckFor: number? }
local Cues: { [string]: Cue } = {}

local function layer(text: string): Layer
	local p = string.split(text, " ")
	return table.freeze({ sound = p[1], volume = tonumber(p[2]) or 1, speed = tonumber(p[3]) or 1, at = tonumber(p[4]) or 0 })
end
local function cue(id: string, layers: { string }, o: any?)
	assert(not Cues[id], id)
	local opts, list = o or {}, {}
	for i, text in layers do list[i] = layer(text) end
	Cues[id] = table.freeze({
		layers = table.freeze(list), group = opts.group or "SFX", priority = opts.priority or 2,
		gap = opts.gap or 0.05, duck = opts.duck, duckFor = opts.duckFor,
	})
end

-- Screens. UIButtonSounds already clicks on every button press: do not add ui.select to buttons.
local UI = { group = "UI", priority = 3 }
cue("ui.select", { "uiTick 0.3 0.85" }, UI)
cue("ui.success", { "ting 0.35 1.2" }, UI)
cue("ui.invalid", { "switch 0.35 0.7" }, { group = "UI", priority = 3, gap = 0.15 })
cue("ui.confirm", { "switchSoft 0.4 1.15" }, UI)
cue("ui.open", { "whooshLight 0.18 1.2" }, UI)
cue("ui.close", { "whooshLight 0.14 0.95" }, UI)
cue("ui.notify", { "pop 0.3 1.1" }, { group = "UI", priority = 3, gap = 0.3 })

-- Merchants: quiet, no music of their own.
cue("merchant.open", { "whooshLight 0.3 1", "page 0.25 1 0.15" })
cue("merchant.close", { "whooshLight 0.22 0.9" })
cue("merchant.move", { "switch 0.2 1.1" }, { gap = 0.04 })
cue("merchant.inspect", { "page 0.35 1.1" })
cue("merchant.confirm", { "switchSoft 0.35 1" })
cue("merchant.purchase", { "cashRegister 0.35 1.1", "coins 0.35 1 0.1" }, { priority = 4 })
cue("merchant.refused", { "switch 0.35 0.7" }, { gap = 0.15 })
cue("merchant.restock", { "page 0.3 1", "ting 0.3 1 0.2" })

-- Quests and rewards.
cue("quest.accept", { "page 0.4 1", "stingBright 0.25 1.15 0.15" }, { priority = 4 })
cue("quest.update", { "pop 0.35 1", "ting 0.3 1.25 0.08" }, { priority = 3, gap = 0.3 })
cue("quest.pickup", { "pop 0.5 1.25", "sparkle 0.4 1.3 0.05" }, { priority = 3 })
cue("quest.complete", { "stingBright 0.45 1" }, { priority = 5, duck = 0.4, duckFor = 2 })
cue("reward.claim", { "coins 0.5 1", "ting 0.35 1.1 0.12" }, { priority = 4 })
cue("reward.levelUp", { "stingLevel 0.45 1" }, { priority = 5, duck = 0.4, duckFor = 3.5 })
cue("reward.exclusive", { "bellToll 0.7 0.9", "powerRise 0.6 0.9 0.1", "stingWin 0.45 1 0.9", "sparkle2 0.7 1 1.6" }, { priority = 5, duck = 0.2, duckFor = 5.5 })
cue("world.heal", { "magicTwirl 0.4 1.1", "sparkle 0.5 1.1 0.1" })

-- Battle flow. Abilities are in AbilityAudio.
cue("battle.start", { "whooshAiry 0.7 0.9", "boomDeep 0.5 0.9 0.5" }, { priority = 5 })
cue("battle.fight", { "anvil 0.5 0.7", "boomDeep 0.7 1.1" }, { priority = 5 })
cue("battle.critical", { "boomDeep 0.7 1.3", "shieldClang 0.3 1.3" }, { priority = 5 })
cue("battle.switch", { "whooshLight 0.5 1.1" }, { priority = 4 })
cue("battle.faint", { "powerDown 0.6 0.8", "punchThud 0.6 0.8 0.35" }, { priority = 5 })
cue("battle.heal", { "magicTwirl 0.45 1.1", "sparkle 0.5 1.1 0.1" }, { priority = 4 })
cue("battle.energy", { "zap 0.4 1.3", "powerSweet 0.35 1.2" }, { priority = 4 })
cue("battle.escape", { "whooshAiry 0.6 1.2", "leavesRustle 0.3 1.1 0.1" }, { priority = 4 })
cue("battle.victory", { "stingWin 0.5 1" }, { priority = 5, duck = 0.25, duckFor = 4 })
cue("battle.defeat", { "powerDown 0.7 0.6", "bellToll 0.7 0.7 0.3" }, { priority = 5, duck = 0.4, duckFor = 2.5 })

-- Statuses: apply when it takes hold, tick on each turn it acts, finish when it ends.
local S = { priority = 4, gap = 0.1 }
cue("status.Poison.apply", { "slime 0.6 0.9", "spiderHiss 0.4 0.9 0.08" }, S)
cue("status.Poison.tick", { "bubbles 0.5 0.75", "squish 0.3 0.8 0.05" }, S)
cue("status.Poison.finish", { "magicChime 0.5 1.1" }, S)
cue("status.Burn.apply", { "fireWhoosh 0.6 1.1", "flameLicks 0.45 1 0.1" }, S)
cue("status.Burn.tick", { "flameLicks 0.5 1.15" }, S)
cue("status.Burn.finish", { "spiderHiss 0.25 0.7" }, S)
cue("status.Freeze.apply", { "iceFreeze 0.6 1", "ting 0.3 0.8 0.25" }, S)
cue("status.Freeze.tick", { "iceCrack2 0.4 1.1" }, S)
cue("status.Freeze.finish", { "iceShatter 0.5 1.1" }, S)
cue("status.Stun.apply", { "zap2 0.55 1.1", "ting 0.35 0.7 0.05" }, S)
cue("status.Stun.tick", { "static 0.4 1.1" }, S)
cue("status.Stun.finish", { "switchSoft 0.3 1.2" }, S)
cue("status.Bleeding.apply", { "clothRip 0.6 0.9", "squish 0.45 1 0.05" }, S)
cue("status.Bleeding.tick", { "squish 0.45 0.85" }, S)
cue("status.Bleeding.finish", { "magicChime 0.45 1" }, S)
cue("status.Sleep.apply", { "magicToneFall 0.5 0.9" }, S)
cue("status.Sleep.tick", { "snore 0.5 1" }, S)
cue("status.Sleep.finish", { "pop 0.35 1.3" }, S)
cue("status.Slow.apply", { "powerDown 0.55 0.7" }, S)
cue("status.Slow.tick", { "powerDown 0.3 0.6" }, S)
cue("status.Slow.finish", { "whooshLight 0.35 1.3" }, S)
cue("status.Confusion.apply", { "magicTwirl 0.45 0.8", "magicSwirl 0.35 1.3 0.1" }, S)
cue("status.Confusion.tick", { "magicTwirl 0.35 1.2" }, S)
cue("status.Confusion.finish", { "magicChime 0.45 1.2" }, S)
cue("status.AttackUp", { "powerSweet 0.45 1.1", "swordIn 0.2 1.1 0.1" }, S)
cue("status.AttackDown", { "powerDown 0.45 0.9" }, S)
cue("status.DefenseUp", { "powerSweet 0.4 0.9", "shieldClang2 0.2 0.9 0.1" }, S)
cue("status.DefenseDown", { "powerDown 0.4 0.75", "rockDebris 0.3 1.1 0.05" }, S)
cue("status.extend", { "magicTwirl 0.3 1.3" }, S)
cue("status.finish", { "magicChime 0.45 1" }, S)
cue("status.resist", { "anvil 0.35 1.2" }, S)
cue("status.miss", { "whooshLight 0.35 1.1" }, S)

-- The ten battle items.
local I = { priority = 4 }
cue("item.SmallPotion", { "pop 0.4 1.2", "splashSmall 0.5 1.2 0.1", "magicChime 0.7 1.2 0.25" }, I)
cue("item.Potion", { "pop 0.4 1", "splashFountain 0.6 1 0.1", "magicTwirl 0.4 1.1 0.3" }, I)
cue("item.MegaPotion", { "pop 0.4 0.85", "splashFountain 0.7 0.9 0.1", "magicTwirl 0.45 1 0.3", "sparkle 0.7 1 0.45" }, I)
cue("item.EnergyPotion", { "pop 0.4 1.1", "zap 0.45 1.2 0.15", "powerSweet 0.4 1.15 0.25" }, I)
cue("item.MegaEnergyPotion", { "pop 0.4 0.9", "zap2 0.45 1 0.15", "powerPhase 0.45 1.1 0.25", "sparkle 0.6 1.1 0.5" }, I)
cue("item.Antidote", { "pop 0.4 1.15", "bubbles 0.45 1.2 0.12", "magicChime 0.8 1 0.3" }, I)
cue("item.Purify", { "magicTwirl 0.45 0.95", "bellToll 0.45 1.3 0.1", "sparkle2 0.6 1.1 0.2" }, I)
cue("item.AttackBoost", { "powerRise 0.5 1.15", "swordIn 0.3 1 0.35" }, I)
cue("item.DefenseBoost", { "powerRise 0.45 0.9", "shieldClang2 0.35 0.9 0.35" }, I)
cue("item.Revive", { "bellToll 0.55 1.1", "powerRise 0.5 1 0.1", "sparkle2 0.7 1 0.5" }, { priority = 5, duck = 0.6, duckFor = 2 })

-- Capsule events, one cue for each CapsulePresentation.Cue name. Premium and biome capsules add a layer.
local C = { priority = 5 }
cue("capsule.Throw", { "swordWhip 0.6 1.2" }, C)
cue("capsule.Landing", { "shellKnock 0.5 1.2" }, C)
cue("capsule.Activation", { "powerSweet 0.35 1.3" }, C)
cue("capsule.Opening", { "suction 0.35 1.2", "magicZoom 0.4 1.1 0.05" }, C)
cue("capsule.Release", { "magicPoof 0.45 1", "magicTwirl 0.35 1.1 0.05" }, C)
cue("capsule.Recollection", { "reverseWhoosh 0.35 1.4" }, C)
cue("capsule.Closing", { "switch 0.5 0.8" }, C)
cue("capsule.Suspense", { "shellKnock 0.45 0.9" }, { priority = 5, gap = 0.1 })
cue("capsule.Success", { "switchSoft 0.5 1.2", "stingBright 0.45 1 0.1" }, { priority = 5, duck = 0.4, duckFor = 2.2 })
cue("capsule.Failure", { "pop 0.5 0.8", "powerDown 0.45 1 0.08" }, C)
cue("capsule.premium.Opening", { "sparkle2 0.5 1.2", "powerRise 0.35 1.1" }, C)
cue("capsule.premium.Success", { "sparkle2 0.7 1 0.2", "bellToll 0.4 1.2 0.1" }, C)
cue("capsule.Forest.Opening", { "leavesRustle 0.45 1" }, C)
cue("capsule.Desert.Opening", { "sandSilt 0.5 1" }, C)
cue("capsule.Ice.Opening", { "iceCrack2 0.4 1.1" }, C)
cue("capsule.Kingdom.Opening", { "darkSting 0.4 1" }, C)

-- Ravens over the Forgotten Kingdom (the live script has them switched off).
cue("ambience.raven1", { "raven 0.25 1" }, { group = "Ambience", priority = 1 })
cue("ambience.raven2", { "ravenShort 0.25 0.95" }, { group = "Ambience", priority = 1 })

-- The names Shared.Sfx.Play is called with today. false = silent on purpose: something else already plays it.
local names: { [string]: any } = {
	click = false, -- UIButtonSounds
	capsuleShake = false, captured = false, won = false, -- BattleAudio hears the same moments
	open = "ui.open", notify = "ui.notify", heal = "world.heal", levelUp = "reward.levelUp",
}
-- Looped ambience by island: sound, volume, speed, and calls now and then.
local ambience: { [string]: any } = {
	Forest = { sound = "birdsLoop", volume = 0.14, speed = 1 },
	Desert = { sound = "windLoop", volume = 0.12, speed = 1.1 },
	Ice = { sound = "windLoop", volume = 0.2, speed = 1.3 },
	Kingdom = { sound = "windLoop", volume = 0.2, speed = 0.8, calls = { "ambience.raven1", "ambience.raven2" }, every = { 18, 40 } },
}
return table.freeze({ cues = table.freeze(Cues), names = table.freeze(names), ambience = table.freeze(ambience), layer = layer })
