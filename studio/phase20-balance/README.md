# Phase 20: numerical rebalance (2026-12-23)

**State:** built and tested in Roblox Studio. The owner approved the numbers on 2026-12-23: `Rebalance.PUBLISHED = true`. They reach
players with the next publish of the place, which has not happened yet.

| Studio | File |
|---|---|
| ReplicatedStorage.Shared.Config.Rebalance (new, all shared numbers) | Rebalance.luau |
| 26 edited scripts (labels are Studio paths) | core.patch |
| every table, before and after | tables/*.csv |
| simulator (runs in Studio, Edit, on the real modules) | simulator/ |

## Where the numbers come from

- The earlier package (V1 and the unfinished V2) **could not be recovered**: no branch, archive or checkpoint exists here. The
  owner asked for it to be redone. Its reported figures (V1 804,746 Cash, V2 33,000-43,000) are **not confirmed**. Only the
  Master Capsule's price and chance (13,000, 7.5 %) were taken from it.
- "Before" everywhere = the game as it was in Studio on 2026-12-23, copied script by script before the first edit.

## Formulas

- HP, attack = level 1 value x (1 + growth x (level - 1)); growth 1.3 % HP, 0.2 % attack, 0 % defence.
- Damage = attack x ability % x 100 / (100 + defence); critical x2.
- Critical % = tier (8 Common ... 22 Ancient) + (ability's written % - 14) x 0.6, limited to 1-45.
- Power (shown on screen) = HP x (1 + defence / 100) x attack x average ability damage / 100.
- Pet EXP to the next level = (20 + 15 L + 4 (L - 1)^2) x rarity (1 Common ... 2.5 Ancient). Level cap 30.
- Victory: Cash (30 + 4 L) x tier x difficulty; pet EXP (10 + 6 L) x tier x difficulty; player EXP 20 + 5 L.
  L and tier = the wild pet's. Difficulty = its Power / the strongest participant's Power, limited to 0.6-1.4.
- Capture: the pet, plus 40 % of that Cash, 50 % of the pet EXP, 70 % of the player EXP.
- Only pets that fought get EXP, each once. Switching does not duplicate it.
- Income per second = biome x rarity x species x (1 + 3 % x (level - 1)). Offline: 25 % of it, 8 hours at most.
- Boosts = (1 + VIP + friends + Roblox Plus) x 2x. Timed and Lifetime 2x are the same one, never x4.

Unchanged: 100 % accuracy, no elements, no cooldowns, three pets, energy (starts 100, +15), wild levels, spawn weights, capture
odds, statuses, Battle Items, special Capsule effects, player level curve, Daily Rewards, wheel, Daily Bundle, codes, everything about Krampus.

## Who gets the boosts

| Reward | VIP / friends / Plus / 2x |
|---|---|
| Victory and capture Cash, guardians | Cash boosts |
| Quest Cash, Krampus Cash, Daily Rewards and wheel Cash, selling pets | Cash boosts (as before) |
| Passive income | Cash boosts (as before) |
| Offline income | VIP, Plus and 2x; **never friends** |
| Pet EXP | EXP boosts |
| Player EXP, Daily Bundle, codes | none |
| PvP | none |

VIP: +10 % Cash, +10 % pet EXP, 74 pets instead of 60 (50 without VIP), golden name, one Master Capsule once. Friends: 5 % each, four count.
Roblox Plus: +10 % Cash, +5 % pet EXP (`Player.HasRobloxSubscription`, in the official documentation). Highest: Cash 1.40 (2.80 with 2x), pet EXP 1.35 (2.70).

**These VIP, friend and Plus values are not behind `PUBLISHED`:** they go live with the next publish of the place.

## Simulations

Real combat modules, scripted players. **A model, not player telemetry.** Win rates move by about 3-5 points between runs.

| Fight (AI against AI, 300 fights) | Before | Now |
|---|---|---|
| Ancient vs Common, both level 10 | 100 % in 2.4 rounds | 99.1 % in 5.3 |
| Ancient vs Common, both level 30 | 100 % in 2.4 | 99.4 % in 6.3 |
| Ancient level 1 vs Common level 30 | 0 % | 85 % (75 % when both sides play well) |
| Mythic level 1 vs Common level 20 | 0 % | 64 % |
| One rarity against the one below, level 15 | | 51-72 % |

Ancient vs Common at equal level is above the brief's 95-98 % when both are AI, and 97.7 % when both play well.

| Guardian | Team | Before | Now | Prepared team, now |
|---|---|---|---|---|
| Carnivex | Uncommon, Uncommon, Rare, level 10 | 0 % | 51 % | 60 % |
| Pharaodile | Uncommon, Rare, Rare, level 16 | 23 % | 52 % | 70 % |
| Snow Golem | Rare, Rare, Epic, level 21 | 82 % | 47 % | 61 % |
| Cursed Jester | Rare, Epic, Epic, level 26 | 66 % | 48 % | 68 % |

Krampus, 1 / 2 / 3 / 4 players (400 fights each): before 77 / 69 / 75 / 85 %, now 77 / 79 / 82 / 87 %. PvP uses its own even
stats: 0 differences in them; only the critical chance by rarity changed.

Whole campaign, no pet sold (25 s to find a pet, 8 s per round):

| Profile | Runs | Hours | Fights | Cash earned: combat / quests / passive | Spent | Left |
|---|---|---|---|---|---|---|
| Before, free | 4 | 7.9 | 659 | 0 / 112,500 / 1,388,153 | 20,937 | 1,479,716 |
| Now, free | 8 | 15.3 | 858 | 54,570 / 17,500 / 26,093 | 17,952 | 80,211 |
| Now, VIP | 8 | 16.5 | 924 | 71,104 / 19,250 / 32,290 | 18,995 | 103,649 |
| Now, VIP + 4 friends + Plus | 8 | 14.7 | 830 | 76,073 / 24,500 / 32,898 | 17,060 | 116,412 |
| Now, all of that and 2x | 8 | 8.1 | 436 | 86,851 / 49,000 / 29,806 | 10,592 | 155,065 |

The simulated player buys only Basic Capsules and Potions, so "left" is what remains for the biome Capsules (2,500 to 14,000)
and the Master Capsule (13,000). It ends above V2's reported 33,000-43,000. It also wins almost every ordinary fight,
because it always picks its three strongest pets; a careless player earns less.

## Tests

**In Studio Play (one player, disposable save `QA21_disposable_PlayerData`; VIP and 2x active, so x2.2):**

- Victory: +$73 and 55 EXP, only for the pet that fought; the same result sent twice pays once.
- Capture: +$31, half EXP, the pet arrives, capsules used up. The end screen shows the Cash.
- Carnivex beaten in 11 turns: +$548, +427 EXP for each of the three that fought, saved as beaten. (The tester is an administrator, who may enter every land, so the gate itself was not proven here.)
- Pet at level 30 stays at 30. Limit 74. A new profile received one Master Capsule.
- Save and reconnect: same Cash, levels and EXP.
- Merchant: Small Potion $25 bought at the counter; Cash, stock and bag correct.
- A fractional EXP number ("237.60000000000002") was found on the end screen and fixed (EXP is now rounded).

**Offline, in Edit:** switch off = 0 differences from the numbers before (stats at every level, income, EXP, critical, prices).
Profile conversion: levels and Cash unchanged, EXP share within 0.6 %, HP share within 0.2 %, a second load changes nothing, and
going back restores EXP within 1 point. Offline time from before the change is paid at the old rate.

**Existing suites, old numbers against new:** Tests 100/25 -> 96/29, EconomyTests 109/0 -> 99/10, LiveScriptTests 18/10 both.
The failures present on both sides are older than this work. The 14 new ones all expect the previous numbers or wording: old quest
Cash, old prices and capsule chances, value measured in passive income, "battles are not open yet", and an old-rate formula that
only fits the previous income table. InventoryTests and BalanceTests did not run in this harness, before or after.

**Not tested:** two or more real players (friends, Krampus group, PvP), a real VIP purchase, a real Roblox Plus subscriber, the
other three guardians in Play (simulated only), damage preview against the hit, phones, the published game.

## For the owner to know

**Blocker found on 2026-12-23: battles are off in the published game.** `Shared.Config.Battle.enabled = false` ("waits for the starters,
decision 3"); Studio turns them on by itself, which hid it. Played with every Studio shortcut removed: as it is, there are no battles, and
`Phase18.Runtime` refuses to start (no new quests, no merchants), while the lower passive income does arrive. With `enabled = true`: 16
prompts, The Missing Catch played from talk to reward (+2,200 = 1,000 x 2.2), reconnect, and a purchase, all correct. **Do not publish
before the owner decides on `Battle.enabled`.**

**Phase 18 goes on with these numbers.** The owner approved it for players on 2026-12-23: all seven `Phase18Flags` are `true`, so the four
merchants (with these prices and chances), the four new quests, their battles and interiors arrive with the same publish, and the old Traveler's
Shop (capsules at 150-400 Cash) stops selling. Undo: `runtime = false`, publish.

1. **Passive income is far lower than today**, on purpose: about 50 times over the simulated campaign, 48 times for a level 1 Common and
   up to 385 times for a level 30 Kingdom Ancient. Until now combat paid nothing and passive paid almost everything.
   Existing Cash is untouched, so veterans will find the new prices very cheap.
2. Values approved before that this replaces: merchant prices, quest Cash (2,500 / 10,000 / 25,000 / 75,000 -> 1,000 / 2,500 /
   5,000 / 9,000), biome Capsule chance 5 % -> 15 %, Master Capsule 1 % -> 7.5 % per two hours.
3. Not changed and now worth relatively more: Krampus (1,500 Cash per win) and the Daily Bundle (9,000-13,000 Cash).
4. Krampus' cooldown is 10 minutes in the game, noted there as the owner's decision; the brief says 15. Left at 10.
5. The brief's "48 to 72 slots" is the item bag. Pets have a limit of 50; with VIP it was 60 and is now 74.
6. Friends' Cash limit went from 25 % to 20 %, and small bonuses now add up instead of multiplying.
7. The brief asks why Krampus group victories fall in V1: `Bosses.luau` records 72 / 68 / 65 / 61 % for 1-4 players as an owner's
   decision. These simulations do not show that fall.

## Turning it on, and back

- **On:** `Rebalance.PUBLISHED = true`, publish. Each profile converts by itself on its next load (`data.balanceVersion`, `data.economyVersion`).
- **Off:** set it to `false`, publish. Profiles convert back by themselves. Cash earned or spent meanwhile stays.
- **Remove the code:** reverse `core.patch` only after a published version with `false`, or converted pets keep EXP on the new scale.
