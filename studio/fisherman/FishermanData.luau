--!strict
-- ReplicatedStorage.Fisherman.FishermanData (2026-12-13): the Fisherman at the Forest
-- waterfall lake (Workspace.Gui). Shared constants; all dialogue text lives on the server.
-- Save fields (additive, ProfileMigration keeps unknown fields):
--   data.npcQuests.Fisher   = quest "Capture the Spirit Wolf" (same shape as the interior quests)
--   data.fisherman.natureTold = true once the Lumberjack story was heard (free Nature Capsule given)
--   data.capsuleStock[id]   = count per capsule type (Basic Pet Capsules stay in data.capsules)
local D = {}

D.MODEL = "Gui" -- Workspace.<MODEL>
D.QUEST_ID = "Fisher" -- QuestData id
D.TALK_DISTANCE = 16
D.SHOP_DISTANCE = 30
D.STOCK_KEY = "capsuleStock"
D.STATE_KEY = "fisherman"
D.MAX_STOCK = 9999
D.FREE_CAPSULE = "LeafCapsule" -- given once after the Lumberjack story

export type Item = { id: string, name: string, price: number, blurb: string, needsStory: boolean }

-- id = model name in ReplicatedStorage.Assets.Capsules. Capsule types only differ in catch chance
-- and look; the Nature Capsule is the only one that can capture the Lumberjack's pet (boss, later).
D.Shop = {
	{ id = "QuickCapsule", name = "Quick Capsule", price = 150, blurb = "Red and white, built for speed.", needsStory = false },
	{ id = "LeafCapsule", name = "Nature Capsule", price = 400, blurb = "The only capsule that can catch the Lumberjack's pet.", needsStory = true },
} :: { Item }

D.ShopById = {} :: { [string]: Item }
for _, item in D.Shop do
	D.ShopById[item.id] = item
end

return D
