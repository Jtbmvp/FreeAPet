# Villains (2026-12-18)

The four interior NPCs are the biome villains (bosses): Bram (cabin, Forest), Old Mummy (pyramid, Desert),
Sir Gareth (castle, Kingdom), Mr. Frost (igloo, Ice). Talking to one plays a menacing CinematicDialogue scene
that ends with a battle challenge: "Let's battle!" -> server toast "BATTLE COMING SOON" (no battle yet) /
"Not yet.". Only the biome capsule (Nature, Desert, Royal, Frost) can catch the villain's pet.

| File | Studio |
|---|---|
| VillainData.luau | ReplicatedStorage.Villains.VillainData (+ Remotes.Challenge RemoteEvent) |
| VillainScene.luau | ReplicatedStorage.Villains.VillainScene (client: scene + challenge) |
| VillainServer.server.luau | ServerScriptService.VillainServer (prompts, slow idle, challenge check + toast, Studio hook VillainStudioTest) |
| VillainClient.client.luau | StarterPlayerScripts.VillainClient (prompts -> scene, head look) |
| BuildVillainLairs.luau | run in Edit: Map.Interiors.<Cabin|Pyramid|Castle>Interior.VillainLair props |

Also changed: npc-quests/QuestData (Castle/Cabin/Pyramid quests removed; saves keep data.npcQuests.* unread),
npc-quests/MrFrostClient (uses VillainScene), interiors/InteriorMood (dark lair profiles for all interiors),
fisherman / thirsty / old-man stories (villains are now Bram / Old Mummy / Sir Gareth), traveler-shop/ShopData blurbs.
Workspace.NpcQuestItems: GoldenScarab removed; SpiritFlame braziers kept as unlit decor (no prompt).
Backups: ServerStorage.NpcBackup_20261218 (NpcQuestItems_20261218, <X>Npc_PreVillain_20261218).

## Idles, props and lair fix (2026-12-18)
- `VillainIdle.luau` (ReplicatedStorage.Villains): procedural client-side idles run by VillainClient (Motor6D.C0 local
  writes, neck offset added to the look-at and faded out while talking). Bram: axe on the shoulder, heavy breathing,
  tap/swing/neck crack. Old Mummy: arms out, sway, fluttering bandages, head tilt/lurch with dust. Sir Gareth: floats,
  sword point-down, slowly raises it at you, ghostly flicker. VillainServer no longer plays the stock idle track.
- `BuildVillainProps.luau` (run once in Edit): Bram's axe welded to his arm (stump axe removed), mummy bandages +
  dust emitters, Gareth's sword moved from the hip accessory to his hand, Mr. Frost's right claw on an anchored
  ClawRoot + FrostPuff (MrFrostServer raises the claw and puffs frost every 5-9 s).
- BuildVillainLairs raycast now starts just above the floor: the castle braziers and pyramid jars were floating.
- Outdoor NPC guides: `studio/npc-guides/NpcGuideClient.client.luau` (StarterPlayerScripts), a colored beam above
  each biome story NPC while `NpcMet_<key>` is false.
