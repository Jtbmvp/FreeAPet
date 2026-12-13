# Fisherman (forest waterfall lake), 2026-12-13

Workspace.Gui sits on a log on the right shore of the lake, fishing. Talking to him opens a cinematic close-up
(the camera zooms in on him, his line is shown in serif text at the top, numbered answers on the right).

Flow (server-authoritative, saved in the profile):
1. First talk: he offers the quest "Catch the Spirit Wolf" (`data.npcQuests.Fisher`, shown in the Quests panel).
2. NpcQuestServer's capture hook counts only the `SpiritWolf` species (`quest.species`). It is a natural Forest
   spawn: Legendary, spawnWeight 1 (about 1%).
3. Return: he thanks the player and opens the menu: shop / Nature Capsule (later the Lumberjack) story / goodbye.
4. Story of Grimsaw, the villain lumberjack (not Bram; 8 pages + an ending): the first time only, he gives 1 free `LeafCapsule` (Nature Capsule) and sets
   `data.fisherman.natureTold = true`, which unlocks it in the shop.
5. Shop: QuickCapsule $150 and LeafCapsule $400 (locked until the story). Counts go to
   `data.capsuleStock[id]`; Basic Pet Capsules stay in `data.capsules`. These capsules have no capture
   mechanics yet.

| Studio | File |
|---|---|
| ReplicatedStorage.Fisherman.FishermanData | FishermanData.luau |
| ReplicatedStorage.CinematicDialogue (reusable) | CinematicDialogue.luau |
| ServerScriptService.FishermanServer | FishermanServer.server.luau |
| StarterPlayer.StarterPlayerScripts.FishermanClient | FishermanClient.client.luau |
| Workspace.Gui position, FishingSeat, remotes | BuildFishermanSpot.luau (run once) |
| Workspace.Gui.FishingPose (sitting hips) | ../npcs/FishingPose.server.luau |
| QuestData / NpcQuestServer / NpcQuestClient (Fisher entry, species filter, `world` NPC, ServerStorage.NpcQuestPush) | ../npc-quests/ |

QA in Studio: `ServerStorage.FishermanStudioTest:Invoke(player, "talk" | "choose" id | "buy" id | "state" | "reset" [refund])`
and `ServerStorage.NpcQuestStudioTest:Invoke(player, "capture", "SpiritWolf")`.

## DailyRewardClient (Quests panel), edited only in Studio
The mirror in ../daily-rewards was already older than Studio (39 KB vs 44 KB), so only the patch is kept here:
- `QUEST_UI` gets `Fisher = { place = "Waterfall Lake", area = "in the Forest", short = "Forest", icon = "pets", grad = { #6FD3FF, #2F8FE0 }, goal = "Catch the Spirit Wolf" }`.
- `QH` 864 -> 1008 (one more row).
- In the row's reward box: `if npc.rewardText then` capsule icon + `npc.rewardText` (gold) + "Unlocks a shop", `else` the old Cash + Capsules block.
