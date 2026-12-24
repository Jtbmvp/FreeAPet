# Tutorial (rebuilt 2026-12-24)

## Files -> Studio
- `TutorialClient.client.luau` -> `StarterPlayer.StarterPlayerScripts.TutorialClient` (LocalScript)
- `TutorialServer.server.luau` -> `ServerScriptService.TutorialServer` (Script)
- `ReplicatedStorage.Tutorial.Remotes.{State, Request}` and `ReplicatedStorage.Tutorial.Replay` (Settings > TUTORIAL)
- `StarterPick.replaced.luau`: the newer starter screen (living pets on coloured cards) that was in the place. The owner asked
  for the old one back, so the place now runs `src/client/DesignUI/Screens/StarterPick.luau`. Kept only as a backup.

## Flow
1. Starter pick, then on a quiet screen the question: START TUTORIAL or SKIP.
2. Ten steps, one short line at a time, no arrows (a thin bar, an outline that glides between buttons, dots on the ground):
   Travel to the Forest, find an Acorn Squirrel, battle it and catch it when weak, Cash, team, Daily Rewards, Lucky Wheel,
   Store, News, Quests and Index.
3. "You're ready!" and the one-time reward ($2,500 base, before boosts).
4. Later, one-time tips: a lost fight, Trade, PvP, the Desert. Only for players who finished the tutorial.

A battle capture goes to the base by itself. With `Config.Battle.enabled = false` (live servers today) there is no battle: the step
says "Press E to catch it, and stay close" and the pet has to be carried home. Three failed fights move the tutorial on.

## Server
- `data.tutorial = { done, rewarded, tips? }`. The reward is paid once, and only 20 s or more after a real "start".
- Each step is sent to Roblox's onboarding funnel (Creator Hub > Analytics), first run only.
- Studio only: `ServerStorage.TutorialStudioTest:Invoke(player, "reset")`.
