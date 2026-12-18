# Ice Fisherman (Ice Island, frozen lake), 2026-12-18

Workspace.FisherMan (the user's new NPC) sits on the stool of the ice-fishing spot that the map already has in the
frozen lake in front of where he was placed (Map.Collision.NewMap_V6.Ice.FrozenLake.FishingSpot: Hole, Stool,
Bucket), about 31 studs from the original spot (kept in the attribute OriginalPivot). The map's static Rod and Line
are hidden (attribute HiddenBy = "IceFisherman"); his own short rod, line and bobber are client-side and animated
(idle bob, a tug every 6-11 s, every 3.5-6 s once helped). Talking uses the same cinematic dialogue as the others.

Flow (server-authoritative, saved in the profile):
1. First talk: offer with 1. What happened to your fish? / 2. I'll help you. / 3. Sorry, I have to go.
   Accepting starts "Catch the Saber Tooth" (`data.npcQuests.IceFisher`, Quests panel) and spawns that player's
   quest Saber Tooth (QuestTargetService: once, gold glow, half HP, x3 catch chance).
2. NpcQuestServer's capture hook counts only `SaberTooth` (Ice Legendary, spawnWeight 1).
3. Return: claim -> his bucket fills with fish (player attribute `IceFisherHelped`, client-side) and the
   Last Chance Capsule ($250) unlocks in the shared Traveler's Shop. Menu: shop / Frost Capsule story / goodbye.
4. Story of Mr. Frost, the igloo snowman villain (8 pages; replaced Isolde Hailstrom 2026-12-18): the first time only he gives 1 free `FrostCapsule` and sets
   `data.iceFisherman.frostTold = true` (unlocks the Frost Capsule, $400, in the shop). Repeatable. No boss fight.

| Studio | File |
|---|---|
| ReplicatedStorage.IceFisherman.IceFisherData (+ Remotes Dialog/Action) | IceFisherData.luau |
| ServerScriptService.IceFishermanServer | IceFishermanServer.server.luau |
| StarterPlayer.StarterPlayerScripts.IceFishermanClient (pose, rod, bobber, bucket fish, head look, dialogue) | IceFishermanClient.client.luau |
| Seat on the stool, hide map rod/line, attributes IceHoleTop/IceBucketTop, remotes (run once) | BuildIceFisherSpot.luau |
| QuestData `IceFisher`, NpcQuestClient QUEST_LOOK | ../npc-quests/ |
| ShopData (Last Chance + Frost), TravelerShopClient grid (3 columns from 5 items) | ../traveler-shop/ |

DailyRewardClient (Studio only, mirror is older): `QUEST_UI.IceFisher` (Frozen Lake, on the Ice Island).

QA in Studio: `ServerStorage.IceFisherStudioTest:Invoke(player, "talk" | "choose" id | "state" | "reset" |
"restore" json)`; `restore` puts back a `state` snapshot (quest, iceFisherman, capsuleStock, cash) because Studio
play saves to the real profile. Capture: `ServerStorage.NpcQuestStudioTest:Invoke(player, "capture", "SaberTooth")`.
