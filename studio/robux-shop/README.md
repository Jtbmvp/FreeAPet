# Robux items in the Store (2026-12-23)

VIP, twelve 2x potions, the Starter Pack and a Robux button in the Traveler's Shop. Edited in Studio; the place
was **not saved or published**.

| Studio | File |
|---|---|
| ReplicatedStorage.Shared.Config.RobuxShop (every ID, price and text) | RobuxShop.luau |
| ServerScriptService.Server.Services.BoostService (passes, multipliers, timers, `UsePotion`) | BoostService.luau |
| ServerScriptService.Server.Services.RobuxShopService (grants, Store slots) | RobuxShopService.luau |
| StarterPlayerScripts.Client.Controllers.BoostBadge (HUD timers) | BoostBadge.luau |
| StarterPlayerScripts.Client.Controllers.VipPerks (gold chat name) | VipPerks.luau |

`core.patch` = the exact edits to the live scripts that this public repository does not hold in their current
version (labels are Studio paths). The mirrored ones changed in their own folders: `traveler-shop`, `npc-quests`,
`daily-rewards`, `tutorial`, `old-man`. `src/` is older than the place and was left alone.

## IDs

| Pass | ID | Robux |
|---|---|---|
| VIP | 2130289436 | 299 |
| 2x Cash (Lifetime) | 2129935919 | 499 |
| 2x Catch (Lifetime) | 2129411054 | 499 |
| 2x XP (Lifetime) | 2128651195 | 499 |

The four passes are **off sale**: put them on sale when the game with this code is published.

| Developer product | 30 min (49) | 1 h (89) | 90 min (119) |
|---|---|---|---|
| 2x Cash | 3750349066 | 3750349069 | 3750349075 |
| 2x Catch | 3750349079 | 3750349083 | 3750349089 |
| 2x XP | 3750349091 | 3750349094 | 3750349096 |

Starter Pack 3750349099 (99). Capsules: Quick 3750349102 (4), Timer 3750349104 (5), Last Chance 3750349106 (5),
Nature 3750349110, Desert 3750349115, Frost 3750349120, Royal 3750349122 (15 each).

Pictures: `assets/shop-icons/` are not uploaded, by the owner's choice (2026-12-23). While `icon` is `""` in RobuxShop, the icon pack's picture is used.

## Rules

- `ServerLuckService.ProcessReceipt` stays the only receipt handler; it asks RobuxShopService. The PurchaseId and
  the grant go into the profile together (`data.robuxShop`), and `PurchaseGranted` waits for that save.
- Income goes through `PlayerStateService.EarnCash`: 2x first, then VIP +10%. `AddCash` stays raw for refunds, admin
  and the Daily Bundle. New income should call `EarnCash`.
- Timers run only while online. Lifetime freezes the time left of that kind.
- 2x Catch multiplies the chance before the existing maximum. That needed one narrow hook in Capture, Combat,
  WildEncounter and BattleService (see `core.patch`); accuracy, guarantees and criticals are unchanged.
- 2x XP is pet XP only (`ProgressionService.GrantPetXp`).
- A locked capsule is never sold; a receipt for one waits (`NotProcessedYet`) until it is unlocked.
- The Starter Pack leaves the Store after the purchase. A second one that was still paid for is delivered.
- The Phase 18 merchants replace the Traveler's Shop while they are on. Since 2026-12-24 they sell every capsule for Robux too (below).

## Look (restyle, 2026-12-23)

![Shop](shop.jpg)

Only `ShopPanel` changed, plus one field (`minutes`) that `DesignHud` passes to it. Items, prices and purchases are the same.

- Order: Starter Pack (featured: breathing rainbow outline), Daily Bundle, capsules, Server Luck, VIP, potions. Whichever
  card is first of the Starter Pack and the Daily Bundle gets the outline.
- "BEST VALUE" is computed: the timed potion with the lowest price per minute.
- The Daily Bundle lost its struck-out price. Its countdown stays: it is the real time to the next bundle.
- Shine and pulses stop with the player's Reduced Motion setting. A gamepad starts on the first buy button; B closes.
- Robux prices use Roblox's own Robux symbol (`utf8.char(0xE002)`).

### Starter Pack card

No box: the pack's own Emerald Mantis stands there, alive (`PetStage`, its real Idle clip). When the Shop opens, it throws the three tiles into place. Every 7 to 10 seconds, or
when tapped, it plays its real `Attack_EmeraldSlice` and the slash crosses the card. Built only from pictures and models
already in the game; everything pauses when the card is out of view and stays still with Reduced Motion.

## Capsules for Robux at the four merchants (2026-12-24)

`merchants.patch` = the seven scripts it touches. Next to BUY there is a second button with the Robux price (R, or R2).

- Existing products reused: Quick 4, Time 5, Last Chance 5, Forest / Desert / Frozen Tundra / Royal 15 (also the prices of the Traveler's Shop).
- New products: Basic 3, Energy 5, Ultra 7, Combo 7, Critical 9, Master 35. All 13 prices approved by the owner on 2026-12-24 (`merchants.patch` still shows the first ones).
- Same shelf rules as Cash: only what is in stock now, and a purchase takes one from that player's stock.
- The capsule comes with the receipt (`RobuxShopService`), once per PurchaseId. The merchants have no quest locks, so while
  they are on a paid biome capsule is delivered at once.
- Tested in memory with an invented player (all 13 capsules); no real purchase and no playtest.
