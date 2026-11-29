--!strict
-- NpcQuests.QuestData (MIDAS, 2026-11-29): the four interior NPCs, their quests
-- and the exclusive pets they give. Shared by NpcQuestServer and NpcQuestClient.
-- Lives outside Shared/Server/Client (JB team source) and adds the exclusive
-- species to the live Config tables at runtime with Register().
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local QuestData = {}

QuestData.SAVE_KEY = "npcQuests" -- PlayerData field (additive, unknown fields are kept)
QuestData.TALK_DISTANCE = 14 -- server check for Accept / Claim
QuestData.ITEM_DISTANCE = 14 -- server check for picking up / lighting an item

export type PetDef = {
	id: string,
	displayName: string,
	displayNamePT: string,
	rarity: string,
	heightStuds: number,
	battle: {
		type: string,
		hp: number,
		attack: number,
		defense: number,
		speed: number,
		signature: string,
		typeMove: string,
		strong: string,
	},
}

-- Exclusive pets: never wild (biome = nil), one per NPC, given once.
-- Rarity Uncommon: Rare would enter the daily rare draw (DayCycleService) and
-- Epic+ has no income rate yet (Rarities: "economy for future tiers unset").
QuestData.Pets = {
	FrostPup = {
		id = "FrostPup",
		displayName = "Frost Pup",
		displayNamePT = "Cachorro Gélido",
		rarity = "Uncommon",
		heightStuds = 3.6,
		battle = {
			type = "Neutral", hp = 58, attack = 52, defense = 50, speed = 60,
			signature = "Snow Pounce", typeMove = "Frost Bite", strong = "Blizzard Howl",
		},
	},
	Wispling = {
		id = "Wispling",
		displayName = "Wispling",
		displayNamePT = "Fogo-Fátuo",
		rarity = "Uncommon",
		heightStuds = 3.4,
		battle = {
			type = "Neutral", hp = 52, attack = 60, defense = 44, speed = 62,
			signature = "Haunt", typeMove = "Soul Flicker", strong = "Spectral Blaze",
		},
	},
	TimberCub = {
		id = "TimberCub",
		displayName = "Timber Cub",
		displayNamePT = "Urso Lenhador",
		rarity = "Uncommon",
		heightStuds = 4,
		battle = {
			type = "Forest", hp = 64, attack = 56, defense = 56, speed = 38,
			signature = "Log Roll", typeMove = "Bark Slam", strong = "Timber Crash",
		},
	},
	PharaohScarab = {
		id = "PharaohScarab",
		displayName = "Pharaoh Scarab",
		displayNamePT = "Escaravelho Faraó",
		rarity = "Uncommon",
		heightStuds = 3.2,
		battle = {
			type = "Desert", hp = 50, attack = 54, defense = 64, speed = 44,
			signature = "Horn Toss", typeMove = "Sand Sting", strong = "Sun Curse",
		},
	},
} :: { [string]: PetDef }

export type Quest = {
	kind: "collect" | "capture",
	itemSet: string?, -- collect: Workspace.NpcQuestItems.<itemSet>
	biome: string?, -- capture: species biome that counts
	goal: number,
	label: string, -- tracker text
	icon: string,
	verb: string?, -- item prompt action text
}

export type Npc = {
	id: string,
	interior: string,
	name: string,
	title: string,
	petId: string,
	origin: string, -- PetOrigin.place of the reward
	quest: Quest,
	accent: Color3,
	lines: {
		offer: { string },
		active: string,
		ready: string,
		reward: string,
		done: string,
	},
}

QuestData.Order = { "Igloo", "Castle", "Cabin", "Pyramid" }

QuestData.Npcs = {
	Igloo = {
		id = "Igloo",
		interior = "IglooInterior",
		name = "Old Nuka",
		title = "Ice Fisher",
		petId = "FrostPup",
		origin = "Ice",
		accent = Color3.fromHex("7FD0FF"),
		quest = {
			kind = "collect", itemSet = "FrostCrystal", goal = 5,
			label = "Frost Crystals", icon = "❄️", verb = "Pick up",
		},
		lines = {
			offer = {
				"Brrr... come in, come in! Warm your paws by the fire.",
				"A snowstorm blew my 5 Frost Crystals all over the ice island. Without them my fire won't last the night!",
				"Bring them back and my pup's little sibling is yours. It loves new friends.",
			},
			active = "The Frost Crystals glow blue in the snow. Look all around the ice island!",
			ready = "You found all five! The fire is roaring again. A promise is a promise...",
			reward = "Meet your Frost Pup! Keep it warm. Well... not too warm.",
			done = "Thank you, friend! The igloo hasn't been this cosy in years.",
		},
	},
	Castle = {
		id = "Castle",
		interior = "CastleInterior",
		name = "Sir Gareth",
		title = "Ghost Knight",
		petId = "Wispling",
		origin = "Kingdom",
		accent = Color3.fromHex("A0F0FF"),
		quest = {
			kind = "collect", itemSet = "SpiritFlame", goal = 4,
			label = "Spirit Flames lit", icon = "🔥", verb = "Light",
		},
		lines = {
			offer = {
				"Halt, traveller! Fear not... I am but a humble ghost of this Forgotten Kingdom.",
				"Long ago four Spirit Flames guarded these lands. They went dark, and the kingdom was forgotten.",
				"Light the 4 old braziers across the Kingdom, and a loyal Wispling shall follow you forever.",
			},
			active = "The four braziers stand in the open fields of the Kingdom. Light them all!",
			ready = "I can feel it... all four flames burn again! You are brave indeed.",
			reward = "This Wispling has waited centuries for a worthy friend. Take good care of it.",
			done = "The kingdom remembers you, hero. You are always welcome in my halls.",
		},
	},
	Cabin = {
		id = "Cabin",
		interior = "CabinInterior",
		name = "Bram",
		title = "Lumberjack",
		petId = "TimberCub",
		origin = "Forest",
		accent = Color3.fromHex("7FE46C"),
		quest = {
			kind = "capture", biome = "Forest", goal = 2,
			label = "Forest pets caught", icon = "🌲",
		},
		lines = {
			offer = {
				"Ho there! Mind the sawdust. Name's Bram, I look after this forest.",
				"The woods are getting crowded and the little critters need good homes.",
				"Catch 2 wild pets in the Forest and I'll trust you with the cub I found by the old oak.",
			},
			active = "Wild pets roam the Forest. Go catch 2 of them and come back!",
			ready = "Two more critters with a good home! You've got a big heart.",
			reward = "Here's your Timber Cub. Strong as an oak, sleepy as a log!",
			done = "Thanks, partner! The forest is a happier place because of you.",
		},
	},
	Pyramid = {
		id = "Pyramid",
		interior = "PyramidInterior",
		name = "Dr. Amira",
		title = "Archaeologist",
		petId = "PharaohScarab",
		origin = "Desert",
		accent = Color3.fromHex("FFD23C"),
		quest = {
			kind = "collect", itemSet = "GoldenScarab", goal = 5,
			label = "Golden Scarabs", icon = "🪲", verb = "Pick up",
		},
		lines = {
			offer = {
				"Oh! A visitor! Careful, these tombs are thousands of years old.",
				"The pharaoh's 5 Golden Scarabs were stolen by the wind and buried in the desert sands.",
				"Find them, and the pharaoh's own sacred scarab will choose you as its keeper.",
			},
			active = "The Golden Scarabs shine in the desert sun. Search the whole desert island!",
			ready = "Incredible! All five scarabs! The pharaoh would be proud.",
			reward = "The Pharaoh Scarab has chosen you! What a discovery!",
			done = "Thank you! Your name goes in my journal, right next to the pharaoh's.",
		},
	},
} :: { [string]: Npc }

local function moves(def: PetDef): { any }
	local b = def.battle
	return {
		{ name = "Tackle", type = "Neutral", power = 40 },
		{ name = b.signature, type = "Neutral", power = 55, uses = 15 },
		{ name = b.typeMove, type = b.type, power = 50 },
		{ name = b.strong, type = b.type, power = 85, uses = 5 },
	}
end

local registered = false
-- Adds the exclusive species to Config.Species and Config.Battle.species.
-- Idempotent. Must run before profiles are prepared (ProfileMigration keeps
-- unknown species in a quarantined state, never deletes them).
function QuestData.Register()
	if registered then
		return
	end
	registered = true
	local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")) :: any
	for id, def in QuestData.Pets do
		if not Config.Species[id] then
			Config.Species[id] = {
				id = id,
				displayName = def.displayName,
				displayNamePT = def.displayNamePT,
				rarity = def.rarity,
				modelName = id,
				spawnWeight = 0,
				heightStuds = def.heightStuds,
				exclusive = true,
			}
		end
		if not Config.Battle.species[id] then
			local b = def.battle
			Config.Battle.species[id] = {
				type = b.type,
				hp = b.hp,
				attack = b.attack,
				defense = b.defense,
				speed = b.speed,
				moves = moves(def),
			}
		end
	end
end

function QuestData.NpcForPet(petId: string): Npc?
	for _, npc in QuestData.Npcs do
		if npc.petId == petId then
			return npc
		end
	end
	return nil
end

return QuestData
