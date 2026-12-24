# Cash x10 and new spawn odds (2026-12-24, owner's order)

`x10.patch` = every Studio edit except CodeList (real code names stay private; its Cash is x10 too). `a/` before, `nw/` after; file names are Studio paths.

**Wild spawns, the same in all four biomes** (`Config.Species.spawnWeight`, relative weights):
Common 50, Uncommon 27, Rare 15, Epic 2, Legendary 0.7, Mythic 0.2, Exotic 0.08, Ancient 0.02.
Exactly the owner's list. It adds up to 95, so the real chances are each number / 95 (Common 52.6%, Ancient 0.021%).

**Placement fix** (`AnimalService.tryPlaceWild`): when a species' own small area is full, the pet goes anywhere in its biome.
Before, it was dropped and rolled again, which gave Forest and Desert three to four times too many Ancients.

**Cash x10:** pet income (`BalanceTuning` biomes, `Economy.noBiomeBaseValue`), Basic Capsule, selling pets, Traveler's Shop,
the four merchants (catalogue version 5, asks first from 20,000), daily rewards, wheel, quests, tutorial, Krampus,
Daily Bundle Cash, codes, and the admin amounts and limits.

**Not changed:** Robux prices, XP, percentages (boosts, offline 10% for 8 h), and the Cash players already have.
Codes already made in the Admin panel keep their saved Cash.

**Checked in memory with invented profiles, not in a playtest:** income exactly x10 for every species and level 1-30, merchant
rules, offline income, and 50 simulated hours of spawns per biome (6,000 pets each, run with Common 55) through the real AnimalService.
