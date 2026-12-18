--!strict
-- NpcQuests.QuestData (MIDAS, 2026-11-29): the four interior NPCs, their quests
-- and the Cash + Pet Capsule reward each one gives (once per player).
-- Shared by NpcQuestServer and NpcQuestClient. No pets are given: the exclusive
-- quest pets were removed on 2026-11-29 (rewards are Cash + Capsules for now).
local QuestData = {}

QuestData.SAVE_KEY = "npcQuests" -- PlayerData field (additive, unknown fields are kept)
QuestData.TALK_DISTANCE = 14 -- server check for Accept / Claim
QuestData.ITEM_DISTANCE = 14 -- server check for picking up / lighting an item

export type Quest = {
	kind: "collect" | "capture",
	itemSet: string?, -- collect: Workspace.NpcQuestItems.<itemSet>
	biome: string?, -- capture: species biome that counts
	species: string?, -- capture: only this species id counts (Fisher: SpiritWolf)
	goal: number,
	label: string, -- tracker text
	icon: string,
	verb: string?, -- item prompt action text
}

export type Npc = {
	id: string,
	interior: string?, -- nil for outdoor NPCs (see world)
	world: string?, -- outdoor NPC: Workspace.<world>; its own script owns the dialogue (FishermanServer)
	name: string,
	title: string,
	reward: { cash: number, capsules: number },
	rewardText: string?, -- non-cash reward shown in the Quests panel
	rewardNote: string?, -- small line under rewardText (default "Unlocks a shop")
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

QuestData.Order = { "Igloo", "Castle", "Cabin", "Pyramid", "Fisher", "Thirsty", "IceFisher", "OldMan" }

QuestData.Npcs = {
	Igloo = {
		id = "Igloo",
		interior = "IglooInterior",
		name = "Mr. Frost",
		title = "Snowman Fisher",
		reward = { cash = 750, capsules = 2 },
		accent = Color3.fromHex("7FD0FF"),
		quest = {
			kind = "collect", itemSet = "FrostCrystal", goal = 5,
			label = "Frost Crystals", icon = "❄️", verb = "Pick up",
		},
		lines = {
			offer = {
				"Well hello there! Don't mind me, I'm just keeping my distance from the fire.",
				"A snowstorm blew my 5 Frost Crystals all over the ice island. They keep me frosty - without them I'll melt into a puddle!",
				"Bring them back and I'll share my savings with you: Cash and some Pet Capsules!",
			},
			active = "The Frost Crystals glow blue in the snow. Look all around the ice island!",
			ready = "You found all five! I feel colder already... wonderful! A promise is a promise...",
			reward = "Here, take this Cash and these Pet Capsules. Go catch yourself a new friend!",
			done = "Thank you, friend! I'm frosty and fresh, and the fish are biting.",
		},
	},
	Castle = {
		id = "Castle",
		interior = "CastleInterior",
		name = "Sir Gareth",
		title = "Ghost Knight",
		reward = { cash = 750, capsules = 2 },
		accent = Color3.fromHex("A0F0FF"),
		quest = {
			kind = "collect", itemSet = "SpiritFlame", goal = 4,
			label = "Spirit Flames lit", icon = "🔥", verb = "Light",
		},
		lines = {
			offer = {
				"Halt, traveller! Fear not... I am but a humble ghost of this Forgotten Kingdom.",
				"Long ago four Spirit Flames guarded these lands. They went dark, and the kingdom was forgotten.",
				"Light the 4 old braziers across the Kingdom, and the royal treasury shall reward you.",
			},
			active = "The four braziers stand in the open fields of the Kingdom. Light them all!",
			ready = "I can feel it... all four flames burn again! You are brave indeed.",
			reward = "Gold from the royal treasury and Pet Capsules, as promised. Spend them wisely!",
			done = "The kingdom remembers you, hero. You are always welcome in my halls.",
		},
	},
	Cabin = {
		id = "Cabin",
		interior = "CabinInterior",
		name = "Bram",
		title = "Lumberjack",
		reward = { cash = 1000, capsules = 3 },
		accent = Color3.fromHex("7FE46C"),
		quest = {
			kind = "capture", biome = "Forest", goal = 2,
			label = "Forest pets caught", icon = "🌲",
		},
		lines = {
			offer = {
				"Ho there! Mind the sawdust. Name's Bram, I look after this forest.",
				"The woods are getting crowded and the little critters need good homes.",
				"Catch 2 wild pets in the Forest and I'll pay you well for the help.",
			},
			active = "Wild pets roam the Forest. Go catch 2 of them and come back!",
			ready = "Two more critters with a good home! You've got a big heart.",
			reward = "Here's your pay, plus some Pet Capsules for your next catch!",
			done = "Thanks, partner! The forest is a happier place because of you.",
		},
	},
	Pyramid = {
		id = "Pyramid",
		interior = "PyramidInterior",
		name = "Dr. Amira",
		title = "Archaeologist",
		reward = { cash = 1000, capsules = 3 },
		accent = Color3.fromHex("FFD23C"),
		quest = {
			kind = "collect", itemSet = "GoldenScarab", goal = 5,
			label = "Golden Scarabs", icon = "🪲", verb = "Pick up",
		},
		lines = {
			offer = {
				"Oh! A visitor! Careful, these tombs are thousands of years old.",
				"The pharaoh's 5 Golden Scarabs were stolen by the wind and buried in the desert sands.",
				"Find them, and I'll share the expedition's reward with you.",
			},
			active = "The Golden Scarabs shine in the desert sun. Search the whole desert island!",
			ready = "Incredible! All five scarabs! The pharaoh would be proud.",
			reward = "What a discovery! Here is your share: Cash and Pet Capsules!",
			done = "Thank you! Your name goes in my journal, right next to the pharaoh's.",
		},
	},
	-- Forest waterfall lake (2026-12-13). Dialogue, shop and reward: ServerScriptService.FishermanServer.
	Fisher = {
		id = "Fisher",
		world = "Gui",
		name = "Fisherman",
		title = "Old Angler",
		reward = { cash = 0, capsules = 0 },
		rewardText = "Traveler's Shop",
		accent = Color3.fromHex("6FD3FF"),
		quest = {
			kind = "capture", species = "SpiritWolf", goal = 1,
			label = "Spirit Wolf caught", icon = "🐺",
		},
		lines = { offer = {}, active = "", ready = "", reward = "", done = "" }, -- see ReplicatedStorage.Fisherman.FishermanData
	},
	-- Desert (2026-12-15). Dialogue, shop and reward: ServerScriptService.ThirstyManServer.
	Thirsty = {
		id = "Thirsty",
		world = "Thirsty Man",
		name = "Thirsty Man",
		title = "Lost Wanderer",
		reward = { cash = 0, capsules = 0 },
		rewardText = "Timer + Desert Capsules",
		rewardNote = "Added to the shop",
		accent = Color3.fromHex("FFB45A"),
		quest = {
			kind = "capture", species = "SandWyrm", goal = 1,
			label = "Sand Wyrm caught", icon = "🐛",
		},
		lines = { offer = {}, active = "", ready = "", reward = "", done = "" }, -- see ThirstyManServer
	},
	-- Ice Island frozen lake (2026-12-18). Dialogue, shop and reward: ServerScriptService.IceFishermanServer.
	IceFisher = {
		id = "IceFisher",
		world = "FisherMan",
		name = "Ice Fisherman",
		title = "Frozen Angler",
		reward = { cash = 0, capsules = 0 },
		rewardText = "Last Chance + Frost Capsules",
		rewardNote = "Added to the shop",
		accent = Color3.fromHex("8ED8FF"),
		quest = {
			kind = "capture", species = "SaberTooth", goal = 1,
			label = "Saber Tooth caught", icon = "🐯",
		},
		lines = { offer = {}, active = "", ready = "", reward = "", done = "" }, -- see IceFishermanServer
	},
	-- Forgotten Kingdom village (2026-12-18). Dialogue, reward and Royal Capsule story: ServerScriptService.OldManServer.
	OldMan = {
		id = "OldMan",
		world = "OldMan",
		name = "Old Man",
		title = "Royal Stable Master",
		reward = { cash = 1500, capsules = 3 }, -- paid by OldManServer (same as OldManData.REWARD)
		accent = Color3.fromHex("B49CFF"),
		quest = {
			kind = "capture", species = "PhantomSteed", goal = 1,
			label = "Phantom Steed caught", icon = "🐴",
		},
		lines = { offer = {}, active = "", ready = "", reward = "", done = "" }, -- see OldManServer
	},
} :: { [string]: Npc }
function QuestData.DescribeReward(reward: { cash: number, capsules: number }): string
	return `${reward.cash} + {reward.capsules} Pet Capsule{if reward.capsules == 1 then "" else "s"}`
end

return QuestData
