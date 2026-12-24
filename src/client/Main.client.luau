--!strict
-- Client bootstrap. The client only sends intents and shows results.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Controllers = script.Parent.Controllers

require(Controllers.CashHud).Start()
require(Controllers.DialogController).Start()
require(Controllers.NpcHeadLook).Start()
require(Controllers.ArchGateIcon).Start()
require(Controllers.ContextActions).Start()
require(Controllers.Notifications).Start()
task.spawn(require(Controllers.ZoneMood).Start)
task.spawn(require(Controllers.StarterChoice).Start)
task.spawn(require(Controllers.TeamFollower).Start)
task.spawn(require(Controllers.PetAnimator).Start)
task.spawn(require(Controllers.WildVfx).Start)
require(Controllers.NametagRenderer).Start()
task.spawn(require(Controllers.PetNametags).Start)
task.spawn(require(Controllers.Menu).Start)
task.spawn(require(Controllers.Leaderboard).Start)
task.spawn(require(Controllers.BattleScreen).Start)
task.spawn(require(Controllers.DayHud).Start)

if Config.Debug.enabled then
	require(Controllers.DebugHud).Start()
end

print("[PetBattles] Client started.")
