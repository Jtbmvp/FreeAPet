# Traveler's Shop (shared capsule shop), 2026-12-15

One shop for every story NPC. Each NPC opens the same panel; items unlock as the player helps NPCs, and locked
cards say who unlocks them. Counts go to `data.capsuleStock[id]`.

| Item | Price | Unlocked by |
|---|---|---|
| Quick Capsule | $150 | Fisherman quest (Spirit Wolf) |
| Nature Capsule (LeafCapsule) | $400 | Fisherman's Grimsaw story (`fisherman.natureTold`) |
| Timer Capsule | $250 | Thirsty Man quest (Sand Wyrm) |
| Desert Capsule (SandCapsule) | $400 | Thirsty Man's Vera Dunecrest story (`thirstyMan.desertTold`) |
| Last Chance Capsule | $250 | Ice Fisherman quest (Saber Tooth) |
| Frost Capsule | $400 | Ice Fisherman's Isolde Hailstrom story (`iceFisherman.frostTold`) |

| Studio | File |
|---|---|
| ReplicatedStorage.TravelerShop.ShopData (+ Remotes Open/Close/Buy) | ShopData.luau |
| ServerScriptService.TravelerShop (ModuleScript: Open, Give, View, Buy) | TravelerShop.luau |
| StarterPlayer.StarterPlayerScripts.TravelerShopClient | TravelerShopClient.client.luau |

New NPC: add items to ShopData with `unlock = { quest = id }` or `{ key, field }`, and call
`TravelerShop.Open(player, npcRoot)` from the NPC's server script after its own checks.
