# Tutorial (rebuilt 2026-12-24)

## Files -> Studio
- `TutorialClient.client.luau` -> `StarterPlayer.StarterPlayerScripts.TutorialClient` (LocalScript)
- `TutorialServer.server.luau` -> `ServerScriptService.TutorialServer` (Script)
- `ReplicatedStorage.Tutorial.Remotes.{State, Request}` and `ReplicatedStorage.Tutorial.Replay` (Settings > TUTORIAL)
- `StarterPick.replaced.luau`: backup of a starter screen with living pets. The place runs a newer version of it, kept by someone else.

## Flow
1. Starter pick, then on a quiet screen the question: a band with the player's own pet facing an Acorn Squirrel, START TUTORIAL or SKIP.
2. Four steps, one short line at a time, no arrows (a thin bar, an outline that glides between buttons, dots on the ground):
   Travel to the Forest, find an Acorn Squirrel, battle it and catch it when weak, open Pets and equip it.
3. "You're ready!" and the one-time reward ($2,500 base, before boosts). It ends as soon as the pet is equipped.
4. Later, one-time tips: a lost fight, Trade, PvP, the Desert. Only for players who finished the tutorial.

A battle capture goes to the base by itself. With `Config.Battle.enabled = false` (it is on since the release) there is no battle: the step
says "Press E to catch it, and stay close" and the pet has to be carried home. Three failed fights move the tutorial on.

## Server
- `data.tutorial = { done, rewarded, tips? }`. The reward is paid once, and only 20 s or more after a real "start".
- Each step is sent to Roblox's onboarding funnel (Creator Hub > Analytics), first run only.
- Studio only: `ServerStorage.TutorialStudioTest:Invoke(player, "reset")`.
