# Lote 2026-12-20 (falas, lareira, luz, iglu, feixes, portas)

Studio edits (place NOT saved/published). Mirrored scripts: fisherman/FishermanServer, thirsty/ThirstyManServer,
ice-fisherman/IceFishermanServer, old-man/OldManServer, fisherman/CinematicDialogue. Removed: npc-guides (NpcGuideClient).

1. Outdoor NPC stories start with the boss ("Bram...", "Oh... the Mummy...", "Mr. Frost...", "Ah... Sir Gareth.");
   menu option is always "Tell me about <Boss>."; thank-you lines say "ask me about <Boss>".
2. Cabin fireplace: BuildRealFire.luau (neon Flame/FlameCore removed; backup ServerStorage.NpcBackup_20261218.CabinFireplace_PreRealFire).
3. Desert light: StarterPlayerScripts.Client.MapV6Mood (not mirrored) desertEntry Brightness 2.72->2.3, Exposure 0.2->0.02,
   Glare 0.5->0.3, CC Brightness 0.02->0; desertDeep Brightness 3.06->2.55, Exposure 0.3->0.1, Glare 0.9->0.55, CC 0.03->0.01.
4. Igloo shake: CinematicDialogue aims at a smoothed focus (focusPos, lerp 2.5/s) instead of Mr. Frost's head, which the
   server moves in 20 Hz steps.
5. Ice Fisherman thanks: no more "added my Last Chance Capsule to the Traveler's Shop".
6. NpcGuideClient deleted (beams were client-made, no instances in the place).
7. Door prompts: only one prompt per door (verified), but its panel sat at the door centre = over the player's head and
   name tag. Client.Controllers.ProximityPromptRenderer (not mirrored) show() now applies the optional prompt attribute
   PromptStudsOffset (Vector3) to gui.StudsOffsetWorldSpace; set on all 8 InteriorPrompt (Y = max(door.Size.Y/2 + 2, 6)).
