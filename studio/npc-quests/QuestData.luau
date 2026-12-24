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

-- 2026-12-18: no interior quests any more (Igloo, then Castle, Cabin and Pyramid the same day). The four interior NPCs
-- (Mr. Frost, Sir Gareth, Bram, Old Mummy) are the biome villains: ReplicatedStorage.Villains, VillainServer/Client.
-- Old saves keep data.npcQuests.<Igloo|Castle|Cabin|Pyramid> untouched; they are simply never read or shown.
-- (Earlier note:) no "Igloo" quest any more. Mr. Frost (igloo) is the snow biome villain (MrFrostServer/MrFrostClient):
-- no quest, no reward. Old saves keep data.npcQuests.Igloo untouched; it is simply never read or shown.
QuestData.Order = { "Fisher", "Thirsty", "IceFisher", "OldMan" }

QuestData.Npcs = {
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
		reward = { cash = 15000, capsules = 3 }, -- paid by OldManServer (same as OldManData.REWARD)
		accent = Color3.fromHex("B49CFF"),
		quest = {
			kind = "capture", species = "PhantomSteed", goal = 1,
			label = "Phantom Steed caught", icon = "🐴",
		},
		lines = { offer = {}, active = "", ready = "", reward = "", done = "" }, -- see OldManServer
	},
} :: { [string]: Npc }
function QuestData.DescribeReward(reward: { cash: number, capsules: number }): string
	return `${require(game:GetService("ReplicatedStorage").Shared.Format).Commas(reward.cash)} + {reward.capsules} Pet Capsule{if reward.capsules == 1 then "" else "s"}`
end

return QuestData
