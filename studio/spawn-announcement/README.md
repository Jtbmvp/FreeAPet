# Wild pet spawn message (2026-12-23)

"A Legendary Spirit Wolf has spawned in the Forest!", in big letters at the top of the screen and as a line in the chat.
It replaces the old small notice ("A Mythic ... appeared in the ..."); there is no second one.

![Legendary](legendary.jpg)

- **Which spawns:** unchanged. Everybody is told about Mythic, Exotic and Ancient (`Config.Luck.announced`). A quest pet
  (Fisherman, Thirsty Man, Ice Fisherman, Old Man) is announced only to the player it belongs to, with the small line
  "Look for the glow." under it.
- **Server:** `NotifyService.WildSpawn(speciesId, player?, hint?)` builds the message and sends it on the existing `Notify`
  remote (new field `spawn`). Clients only display it.
- **Screen:** `DesignUI.Screens.SpawnBanner`. One message at a time, 4 s each; the rest wait (at most 8). It waits during a
  battle, like the notices, and pushes the notices below it. Legendary and up glow and shimmer. Rarity colours come from
  `Config.RarityStyle` through `RarityLabel`; biome colours are the Index headers'.
- **Chat:** `Controllers.Notifications` shows it with `DisplaySystemMessage` in `RBXGeneral`.
- **Test, Studio only:** `/spawnall` spawns one wild pet of each rarity and announces all of them.

`SpawnBanner.luau` goes in `StarterPlayerScripts.Client.DesignUI.Screens`; `core.patch` has the 7 changed scripts and applies
after `../robux-shop/core.patch`.
