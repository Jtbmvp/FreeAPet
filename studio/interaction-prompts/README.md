# Interaction boxes ("E · Enter", "E · Talk"), 2026-12-23

![Door](door.jpg) ![NPC](npc.jpg)

- **They shook when the camera turned.** The box was a billboard moved to 3 studs from the camera every frame, one step
  behind it, so each turn became a jump on the screen. `ProximityPromptRenderer` now draws it in a `ScreenGui`, over the
  projected spot of its part, after the camera has finished its frame (`RenderPriority.Last`).
- **The doors' boxes were too high.** The eight interior doors lifted them 6 to 7 studs above the door's centre. The prompt
  attribute `PromptStudsOffset` (Vector3, along the part's axes) is now chest height: Cabin -0.6 in / -1.4 out, Pyramid
  -0.5 / -2.6, Castle -1.4 / -1, Igloo -1.2 / -0.3. These attributes live in the place, on `Map.Interiors`.
- **Some boxes did not show at all.** NPCs, sellers, quest props and portals used Roblox's default box, which was enabled
  but not drawn. `../interiors/InteriorDoorsClient` now gives every default prompt in the world the same box.

Checked in a playtest: 30 prompts of the place, the Gingerbread Man and a wild pet. Less than 1 px between box and
object while the camera turned; mouse click and E work; the box hides during a dialogue.

## Two boxes at once (2026-12-23, night)

- **The same box twice, changing from session to session.** The map streams. A place left behind and visited again gives
  its prompts their server `Style` (Default) back, so Roblox drew its own box beside ours. The renderer now keeps the Style
  Custom for as long as its box exists, and `InteriorDoorsClient` no longer remembers prompts as "done".
- **"Talk" and "Interact" together, when a wild pet walks past an NPC.** ContextActions used `OneGlobally` and everything
  else `OnePerButton`; Roblox showed both, both on E. All use `OnePerButton` now: only the nearest one shows.

Checked in a playtest: three rounds of 12 NPCs and doors in every biome, prompts streamed back in 27 times, sampled eight
times a second: never more than one box, never one of Roblox's. Not checked on a phone, with a gamepad or in the published game.

`context-actions.patch` = the ContextActions edit, against the source in the place (the copy in `src/` is older).
