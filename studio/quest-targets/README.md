# Quest pets (QuestTargetService), 2026-12-15

Accepting a capture quest from an outdoor NPC spawns that quest's species for that player only:
Fisherman -> Spirit Wolf (Forest lake), Thirsty Man -> Sand Wyrm (Desert), Ice Fisherman -> Saber Tooth (Ice Island).

- Placed 30-55 studs from the NPC on walkable ground at about the same level (raycast + clear box).
- Model attribute `QuestTarget = UserId`; lowest wild level, 50% HP, capture chance x3 (min 60%, max 95%).
- Only that player may battle or carry it (WorldInteractionService `reachable`, BattleService.Begin).
- No TTL. Spawned on accept; spawned again only if it vanished uncaught (player left, server restart) and the
  player talks to the NPC while the quest is still active. One live quest pet per player and quest, never more.
- Saved in the quest entry: `targetSpawns`, `targetSpawnedAt`. Removed when the player leaves, or when the quest
  is completed some other way (another one of the species caught).
- Client: QuestTargetClient adds a soft gold Highlight and a thin light beam for the owner only.

| Studio | File |
|---|---|
| ServerScriptService.QuestTargetService | QuestTargetService.luau |
| StarterPlayer.StarterPlayerScripts.QuestTargetClient | QuestTargetClient.client.luau |
| AnimalService / BattleService / WorldInteractionService (Studio only, src/ mirror is older) | core_patch.json |
| FishermanServer, ThirstyManServer: `QuestTargets.ForQuest(...)` on accept and on talk while active | ../fisherman, ../thirsty |

QA: `ServerStorage.QuestTargetStudioTest:Invoke(player, "find" | "despawn", questId)`.
