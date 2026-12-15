--!strict
-- ReplicatedStorage.Fisherman.FishermanData (2026-12-13): the Fisherman at the Forest
-- waterfall lake (Workspace.Gui). Shared constants; all dialogue text lives on the server.
-- Save fields (additive, ProfileMigration keeps unknown fields):
--   data.npcQuests.Fisher   = quest "Capture the Spirit Wolf" (same shape as the interior quests)
--   data.fisherman.natureTold = true once the Lumberjack story was heard (free Nature Capsule given)
--   data.capsuleStock[id]   = count per capsule type; the shop itself is ReplicatedStorage.TravelerShop
local D = {}

D.MODEL = "Gui" -- Workspace.<MODEL>
D.QUEST_ID = "Fisher" -- QuestData id
D.TALK_DISTANCE = 16
D.STOCK_KEY = "capsuleStock"
D.STATE_KEY = "fisherman"
D.MAX_STOCK = 9999
D.FREE_CAPSULE = "LeafCapsule" -- given once after the Lumberjack story

return D
