# Lobby Christmas Update (2026-12-05)
Run in Studio Edit, in order, after the backup (ServerStorage.ChristmasBackup_20261205):
1. `01_snow_ground_caps.luau` – green ground/grass/bushes/mountain tops in the lobby ring → snow (two-tone stud checker on base floors), lobby trees → frosted spruce / frosted sakura, snow caps on foliage, shop roofs, portal, lamps, benches, crates and base fence rails. Original colours kept in attribute `XmasOrigColor`.
2. `02_festive_props.luau` – giant Christmas tree (NE lawn, 722,3521), presents, 3 snowmen, candy canes along entrance + east paths, wreaths, string lights, Santa hat + scarf Accessories on the 2 shop NPCs.
3. `03_wires_canes.luau` – RopeConstraint wires for the light strands, candy cane hooks.
Lighting: lobby profile in `StarterPlayerScripts.Client.MapV6Mood` (values in 03 header). Other biomes untouched.
Restore: `restore.luau`. New parts: ~1058 (all anchored, no touch/query; collision only on tree trunk/lower tier and snowman bases), 3 PointLights.
