# Phase 18: quests, merchants and shops (2026-12-23)

Four NPC quests with real battles, four merchants with physical shops, quest cards, tracker and interior access. Everything is behind `Phase18Flags`. **All seven are `true` since 2026-12-23, approved by the owner: players get Phase 18 with the next publish.**

**This folder is a mirror of the shared place.** It was copied on the morning of 2026-12-23. Since then the place moved on: the villain battles of Phase 19 (`ClientMain`, `LiveAdapter`, `NpcGestures`, `QuestCard`, `QuestConversation`, `QuestLines`, `QuestRegistry`, `QuestState`, `QuestTracker`, `Runtime`) and the numbers of Phase 20 (`MerchantCatalogues`, `QuestTuning`, `ProductFacts`; see `studio/phase20-balance` on `dc/astra-matchmaking`). **For those files the place is newer: do not copy them back into it.** It is not in `default.project.json`: the place holds it outside the Rojo tree, like the other `studio/` folders.

| Studio | File |
|---|---|
| ServerScriptService.Server.Phase18 (ServerBoot is a Script, the rest ModuleScripts) | everything here except the rows below |
| StarterPlayer.StarterPlayerScripts.ClientBoot | ClientBoot.client.luau |
| StarterPlayer.StarterPlayerScripts.MerchantIdle | MerchantIdle.client.luau |
| ReplicatedStorage.MerchantPoses (a copy also stays in Server.Phase18) | MerchantPoses.luau |
| ReplicatedStorage.NpcPortraits (PNGs in npc-portraits/) | NpcPortraits.luau |
| ReplicatedStorage.Shared.Audio, StarterPlayerScripts.AudioBoot | ../audio |
| ServerStorage.Phase18_Staging, Phase10_Staging: tests and tools only | ../../tests/phase18, ../../tests/audio, LivePatches, ShopModelCheck, EconomyProposal, ../audio/AudioPatches |

## Trying it
In Studio, press Play. The attribute `StudioBuild = true` on `Server.Phase18` turns the finished features on in Studio only; the published game never reads it.

## Turning it on for players
Done on 2026-12-23. These go together: `runtime`, `migration`, `quests`, `encounters`, `doors`, `shops` and `presentation`. Never `doors` without `migration`: players who already opened an interior would lose it.

## Undo
`runtime = false`, publish. The old prompts, doors, panel and Traveler's Shop come back by themselves.

## Changed scripts in this branch
15 files in `fisherman`, `ice-fisherman`, `interiors`, `npc-quests`, `old-man`, `thirsty`, `traveler-shop` and `villains`. Each one was changed from exactly the version on `dc/astra-matchmaking` (only `InteriorDoorsServer` differed, by one blank line), so nothing newer is undone.

## Not in this branch
- **`src/` is older than the place.** The approved economy values (`Config.Economy`, `Biomes`, `Rarities`, `Battle`, `Inventory`, `BalanceTuning`, `BattleMath`, `ProfileMigration`) and the combat side of quests (`Combat.QuestBattle`, `QuestEncounter`, `BattleService`) are live in the place and need the usual place-to-repository sync by their owners. **Do not sync `src/` into the place before that**, it would undo them.
- `DailyRewardClient`: the live version is newer than this repository and belongs to someone else. Its few added lines for the portraits are in npc-portraits/README.md.
- Models, animations and map changes: they live in the place.
