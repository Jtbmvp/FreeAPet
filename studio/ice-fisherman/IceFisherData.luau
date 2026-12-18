--!strict
-- ReplicatedStorage.IceFisherman.IceFisherData (2026-12-18): the Ice Fisherman on the frozen lake of
-- the Ice Island (Workspace.FisherMan, on the stool of FrozenLake.FishingSpot). Shared constants;
-- all dialogue text lives on the server (IceFishermanServer).
-- Save fields (additive, ProfileMigration keeps unknown fields):
--   data.npcQuests.IceFisher     = quest "Catch the Saber Tooth" (same shape as the other NPC quests)
--   data.iceFisherman.frostTold  = true once the Isolde Hailstrom story was heard (free Frost Capsule given)
--   data.capsuleStock[id]        = capsule counts; the shop is ReplicatedStorage.TravelerShop
-- Player attribute IceFisherHelped (server-set) tells the client to fill his bucket with fish.
local D = {}

D.MODEL = "FisherMan" -- Workspace.<MODEL>
D.QUEST_ID = "IceFisher" -- QuestData id
D.SPECIES = "SaberTooth" -- Ice Legendary (spawnWeight 1), steals his catch and cracks the ice
D.TALK_DISTANCE = 16
D.STATE_KEY = "iceFisherman"
D.FREE_CAPSULE = "FrostCapsule" -- given once after the Isolde Hailstrom story
D.HELPED_ATTR = "IceFisherHelped"
D.SPOT = "FishingSpot" -- Workspace.Map...Ice.FrozenLake.FishingSpot (Hole, Stool, Bucket)

return D
