--!strict
-- ReplicatedStorage.OldMan.OldManData (2026-12-18): the Old Man of the Forgotten Kingdom village
-- (Workspace.OldMan, leaning on the east wall of Village.Houses.House_1, facing the street).
-- Shared constants; all dialogue text lives on the server (OldManServer).
-- Save fields (additive, ProfileMigration keeps unknown fields):
--   data.npcQuests.OldMan    = quest "Catch the Phantom Steed" (same shape as the other NPC quests)
--   data.oldMan.royalTold    = true once the Lord Casimir Vane story was heard (free Royal Capsule given)
--   data.npcMet.OldMan       = true after the first talk (unlocks the Castle door, see ServerScriptService.NpcMet)
-- Player attribute OldManHelped (server-set): he slept at last, so the client shows him awake and rested.
local D = {}

D.MODEL = "OldMan" -- Workspace.<MODEL>
D.QUEST_ID = "OldMan" -- QuestData id (also the NpcMet key)
D.SPECIES = "PhantomSteed" -- Kingdom Legendary (spawnWeight 1), gallops through the village every night
D.TALK_DISTANCE = 16
D.STATE_KEY = "oldMan"
D.FREE_CAPSULE = "RoyalCapsule" -- given once after the Lord Casimir Vane story
D.HELPED_ATTR = "OldManHelped"
D.REWARD = { cash = 1500, capsules = 3 } -- quest reward: every other capsule is already in the shop

return D
