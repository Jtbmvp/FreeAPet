# Thirsty Man (Desert), 2026-12-15

Workspace["Thirsty Man"] sits slumped against a sandstone rock in the Desert (Workspace.ThirstyManSpot: Rock + Canteen),
dying of thirst. Talking to him uses the same cinematic dialogue as the Fisherman (ReplicatedStorage.CinematicDialogue).

Flow (server-authoritative, saved in the profile):
1. First talk: "W-water..." with 1. What happened to you? / 2. I'll help you. / 3. Sorry, I have to go.
   Accepting starts the quest "Catch the Sand Wyrm" (`data.npcQuests.Thirsty`, shown in the Quests panel).
2. NpcQuestServer's capture hook counts only `SandWyrm` (Desert Legendary, spawnWeight 1, like the Spirit Wolf).
3. Return: he drinks again (player attribute `ThirstyHealed` -> client pose: sits up, sips from the canteen) and
   the Timer Capsule unlocks in the shared Traveler's Shop. Menu: shop / Desert Capsule story / goodbye.
4. Story of Vera Dunecrest, the treasure hunter robbing the Pyramid (NOT Dr. Amira; 8 pages): the first time only,
   he gives 1 free `SandCapsule` (Desert Capsule) and sets `data.thirstyMan.desertTold = true` (unlocks it in the shop).
   No boss fight yet.

| Studio | File |
|---|---|
| ReplicatedStorage.ThirstyMan.ThirstyData | ThirstyData.luau |
| ServerScriptService.ThirstyManServer | ThirstyManServer.server.luau |
| StarterPlayer.StarterPlayerScripts.ThirstyManClient (pose, head look, dialogue) | ThirstyManClient.client.luau |
| Position, rock, canteen, remotes (run once) | BuildThirstySpot.luau |
| Shop | ../traveler-shop/ |
| QuestData `Thirsty` entry, NpcQuestClient QUEST_LOOK | ../npc-quests/ |

DailyRewardClient (Studio only): `QUEST_UI.Thirsty` (Dry Oasis, in the Desert), `QH` 1008 -> 1152, reward note uses
`npc.rewardNote or "Unlocks a shop"`.

QA in Studio: `ServerStorage.ThirstyStudioTest:Invoke(player, "talk" | "choose" id | "state" | "reset")`,
`ServerStorage.NpcQuestStudioTest:Invoke(player, "capture", "SandWyrm")`, purchases via
`ServerStorage.FishermanStudioTest:Invoke(player, "buy", id)` (any open shop session).
