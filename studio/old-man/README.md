# Old Man (Forgotten Kingdom village), 2026-12-18

Workspace.OldMan (the user's NPC) leans back on the east wall of `Kingdom.Village.Houses.House_1`, facing the
street, arms crossed and one leg crossed (client-side Motor6D pose, per player). Until the player catches the
Phantom Steed he is worn out (head nodding off, a yawn every 9-16 s); afterwards he stands straighter, rested.
Head follows the nearest player; same cinematic dialogue, quest markers and Quests panel as the other NPCs.
No nametag. Original spot kept in the attribute `OriginalPivot`.

Flow (server-authoritative, saved in the profile):
1. First talk marks him as met (`data.npcMet.OldMan`, unlocks the Castle door). Offer: 1. Why do you look so
   tired? / 2. Can I help you? / 3. Sorry, I have to go. Accepting starts "Catch the Phantom Steed"
   (`data.npcQuests.OldMan`) and spawns that player's quest Phantom Steed (QuestTargetService).
2. NpcQuestServer's capture hook counts only `PhantomSteed` (Kingdom Legendary, spawnWeight 1).
3. Claim -> $15000 + 3 Pet Capsules (every capsule except Christmas was already in the shop) and he is rested
   (player attribute `OldManHelped`). Menu: shop / Royal Capsule story / goodbye.
4. Story of Lord Casimir Vane (8 pages): first time only 1 free `RoyalCapsule` and `data.oldMan.royalTold = true`
   (unlocks the Royal Capsule, $4000, in the Traveler's Shop). Repeatable. No boss fight.

| Studio | File |
|---|---|
| ReplicatedStorage.OldMan.OldManData (+ Remotes Dialog/Action) | OldManData.luau |
| ServerScriptService.OldManServer | OldManServer.server.luau |
| StarterPlayer.StarterPlayerScripts.OldManClient | OldManClient.client.luau |
| Placement, anchoring, remotes, door lock attributes (run once) | BuildOldManSpot.luau |
| QuestData `OldMan`, NpcQuestClient QUEST_LOOK | ../npc-quests/ |
| ShopData (Royal Capsule) | ../traveler-shop/ |
| Locked interior doors: NpcMet, InteriorLockClient, InteriorDoorsServer | ../interiors/ |

DailyRewardClient (Studio only, mirror is older): `QUEST_UI.OldMan` (Old Village, in the Kingdom).

## Locked interior doors
Door parts have `RequiresNpc` (Igloo -> IceFisher, Pyramid -> Thirsty, Cabin -> Fisher, Castle -> OldMan) and
`RequiresNpcName`. ServerScriptService.NpcMet mirrors "met" into the server-set player attribute `NpcMet_<key>`
(met = `data.npcMet[key]`, or an existing quest entry, or that NPC's non-empty save table, so old profiles keep
access). Each NPC server calls `NpcMet.Mark` on the first talk. Locked: prompt shows "Locked / Talk to the X first"
(client only), and the server answers the trigger with a toast and no cutscene/teleport.

QA: `ServerStorage.OldManStudioTest:Invoke(player, "talk" | "choose" id | "state" | "reset" | "restore" json)`,
`ServerStorage.NpcMetStudioTest:Invoke(player, "lock" key | "sync")` (lock = session-only, no save change).
