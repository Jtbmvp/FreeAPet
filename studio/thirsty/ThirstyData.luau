--!strict
-- ReplicatedStorage.ThirstyMan.ThirstyData (2026-12-15): the Thirsty Man in the Desert
-- (Workspace["Thirsty Man"]). Shared constants; all dialogue text lives on the server.
-- Save fields (additive, ProfileMigration keeps unknown fields):
--   data.npcQuests.Thirsty       = quest "Capture the Sand Wyrm" (same shape as the other NPC quests)
--   data.thirstyMan.desertTold   = true once the Vera Dunecrest story was heard (free Desert Capsule given)
--   data.capsuleStock[id]        = capsule counts; the shop is ReplicatedStorage.TravelerShop
-- Player attribute ThirstyHealed (server-set) tells the client which pose to show (dying / healthy).
local D = {}

D.MODEL = "Thirsty Man" -- Workspace.<MODEL>
D.QUEST_ID = "Thirsty" -- QuestData id
D.SPECIES = "SandWyrm" -- Desert Legendary (spawnWeight 1), drank the oasis dry
D.TALK_DISTANCE = 16
D.STATE_KEY = "thirstyMan"
D.FREE_CAPSULE = "SandCapsule" -- Desert Capsule, given once after the Vera story
D.HEALED_ATTR = "ThirstyHealed"

return D
