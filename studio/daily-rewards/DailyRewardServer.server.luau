--!nonstrict
-- DailyRewardServer (MIDAS, 2026-11-29): 7-day streak reward + lucky wheel.
-- Server-authoritative: timers use os.time() here, the wheel result is rolled
-- here, the client only asks ("claim" / "spin") and animates what it is told.
-- Saves in the game's own profile (PlayerDataService / ProfileStore):
--   data.dailyReward = { day = 0..7, lastClaim = unix }
--   data.luckyWheel  = { lastFree = unix, extra = n, total = n }
-- Prizes reuse PlayerStateService.AddCash and data.capsules (no pets since
-- 2026-11-29: these systems can no longer grant a pet).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Folder = ReplicatedStorage:WaitForChild("DailyRewards")
local RewardData = require(Folder:WaitForChild("RewardData"))
local Remotes = Folder:WaitForChild("Remotes")
local StateRemote = Remotes:WaitForChild("State") :: RemoteEvent -- server -> client
local RequestRemote = Remotes:WaitForChild("Request") :: RemoteEvent -- client -> server
local ResultRemote = Remotes:WaitForChild("Result") :: RemoteEvent -- server -> client

local Services = ServerScriptService:WaitForChild("Server"):WaitForChild("Services")
local PlayerData = require(Services.PlayerDataService)
local PlayerState = require(Services.PlayerStateService)
local NotifyService = require(Services.NotifyService)
local Guard = require(Services.PlayerMutationGuard)

local DAY = RewardData.DAY_SECONDS
local rng = Random.new()
local lastRequest: { [Player]: { [string]: number } } = {}
local now = os.time -- swapped by the Studio QA hook to simulate days passing
local timeOffset: { [Player]: number } = {}

local function clock(player: Player): number
	return now() + (timeOffset[player] or 0)
end

local function records(player: Player): (any?, any?, any?)
	local data = PlayerData.Get(player) :: any
	if not data or not PlayerData.IsReady(player) then
		return nil, nil, nil
	end
	local daily = data[RewardData.SAVE_DAILY]
	if type(daily) ~= "table" then
		daily = { day = 0, lastClaim = 0 }
		data[RewardData.SAVE_DAILY] = daily
	end
	local wheel = data[RewardData.SAVE_WHEEL]
	if type(wheel) ~= "table" then
		wheel = { lastFree = 0, extra = 0, total = 0 }
		data[RewardData.SAVE_WHEEL] = wheel
	end
	return data, daily, wheel
end

-- Next calendar day and whether it can be claimed now.
local function dailyStatus(daily: any, t: number): (boolean, number, number, boolean)
	local last = daily.lastClaim or 0
	if last <= 0 then
		return true, 1, 0, false
	end
	local elapsed = t - last
	if elapsed < DAY then
		return false, (daily.day % 7) + 1, last + DAY, false
	elseif elapsed >= 2 * DAY then
		return true, 1, 0, (daily.day or 0) > 0 -- missed a day: streak resets
	end
	return true, (daily.day % 7) + 1, 0, false
end

local function freeSpinReady(wheel: any, t: number): (boolean, number)
	local last = wheel.lastFree or 0
	if last <= 0 or t - last >= DAY then
		return true, 0
	end
	return false, last + DAY
end

local function pushState(player: Player)
	local _, daily, wheel = records(player)
	if not daily then
		return
	end
	local t = clock(player)
	local ready, nextDay, nextAt, reset = dailyStatus(daily, t)
	local free, freeAt = freeSpinReady(wheel, t)
	StateRemote:FireClient(player, {
		serverTime = t,
		daily = {
			ready = ready,
			nextDay = nextDay,
			nextAt = nextAt,
			claimedDay = if reset then 0 else daily.day,
			streakLost = reset,
		},
		wheel = {
			free = free,
			freeAt = freeAt,
			extra = wheel.extra or 0,
		},
	})
end

-- Applies a prize (Cash, Pet Capsules, extra spins; never pets). Returns what was given.
local function grant(player: Player, data: any, wheel: any, prize: any): any
	local given = {}
	if prize.cash then
		PlayerState.AddCash(player, prize.cash)
		given.cash = prize.cash
	end
	if prize.capsules then
		data.capsules = math.clamp((data.capsules or 0) + prize.capsules, 0, 2147483647)
		given.capsules = prize.capsules
	end
	if prize.spins then
		wheel.extra = (wheel.extra or 0) + prize.spins
		given.spins = prize.spins
	end
	return given
end

local function describe(given: any): string
	return RewardData.Describe(given)
end

local function claim(player: Player)
	local data, daily, wheel = records(player)
	if not data then
		return
	end
	local t = clock(player)
	local ready, nextDay = dailyStatus(daily, t)
	if not ready then
		ResultRemote:FireClient(player, { kind = "daily", ok = false, reason = "NOT_READY" })
		return
	end
	local prize = RewardData.Days[nextDay]
	daily.day, daily.lastClaim = nextDay, t
	local given = grant(player, data, wheel, prize)
	PlayerData.SaveNow(player)
	NotifyService.Send(player, { text = `Day {nextDay} reward: {describe(given)}`, kind = "success", icon = "info" } :: any)
	ResultRemote:FireClient(player, { kind = "daily", ok = true, day = nextDay, given = given })
	pushState(player)
end

local function spin(player: Player)
	local data, _, wheel = records(player)
	if not data then
		return
	end
	local t = clock(player)
	local free = freeSpinReady(wheel, t)
	if free then
		wheel.lastFree = t
	elseif (wheel.extra or 0) > 0 then
		wheel.extra -= 1
	else
		ResultRemote:FireClient(player, { kind = "spin", ok = false, reason = "NO_SPINS" })
		return
	end
	wheel.total = (wheel.total or 0) + 1
	local roll = rng:NextNumber() * RewardData.TotalWeight()
	local index = #RewardData.Wheel
	for i, segment in RewardData.Wheel do
		roll -= segment.weight
		if roll <= 0 then
			index = i
			break
		end
	end
	local given = grant(player, data, wheel, RewardData.Wheel[index].prize)
	PlayerData.SaveNow(player)
	ResultRemote:FireClient(player, { kind = "spin", ok = true, index = index, given = given, text = describe(given), big = RewardData.Wheel[index].big == true })
	-- The toast waits for the wheel to stop on the client (about 5 s).
	task.delay(5.2, function()
		if player.Parent == Players then
			NotifyService.Send(player, { text = `Lucky Wheel: {describe(given)}`, kind = "success", icon = "info" } :: any)
		end
	end)
	pushState(player)
end

RequestRemote.OnServerEvent:Connect(function(player: Player, action: unknown)
	if typeof(action) ~= "string" or (action ~= "claim" and action ~= "spin" and action ~= "state") then
		return
	end
	local t = os.clock()
	local times = lastRequest[player] or {}
	lastRequest[player] = times
	if t - (times[action] or -math.huge) < (if action == "state" then 0.5 else 0.75) then
		return
	end
	times[action] = t
	if action == "state" then
		pushState(player)
		return
	end
	-- Never mix with another profile operation in flight (commerce, starters, quests).
	if Guard.IsBusy(player) or player:GetAttribute("InBattle") then
		ResultRemote:FireClient(player, { kind = action == "claim" and "daily" or "spin", ok = false, reason = "BUSY" })
		return
	end
	if action == "claim" then
		claim(player)
	else
		spin(player)
	end
end)

local function watch(player: Player)
	local function ready()
		if player:GetAttribute("DataLoaded") == true then
			pushState(player)
		end
	end
	player:GetAttributeChangedSignal("DataLoaded"):Connect(ready)
	ready()
end
Players.PlayerAdded:Connect(watch)
for _, player in Players:GetPlayers() do
	task.spawn(watch, player)
end
Players.PlayerRemoving:Connect(function(player)
	lastRequest[player], timeOffset[player] = nil, nil
end)

-- Studio-only QA hook: "advance" moves this player's clock forward to test the
-- 24 h / 48 h rules without waiting; "reset" clears the daily/free-spin dates
-- (never present in a live server).
if game:GetService("RunService"):IsStudio() then
	local hook = Instance.new("BindableFunction")
	hook.Name = "DailyRewardStudioTest"
	hook.OnInvoke = function(player: Player, what: string, hours: number?)
		local _, daily, wheel = records(player)
		if what == "advance" and typeof(hours) == "number" then
			timeOffset[player] = (timeOffset[player] or 0) + hours * 3600
			pushState(player)
		elseif what == "reset" and daily and wheel then
			-- Fresh start for the Studio test account (e.g. dates left in the future by "advance").
			daily.day, daily.lastClaim = 0, 0
			wheel.lastFree = 0
			timeOffset[player] = nil
			PlayerData.SaveNow(player)
			pushState(player)
		end
		return `daily day={daily and daily.day} last={daily and daily.lastClaim} | wheel extra={wheel and wheel.extra} lastFree={wheel and wheel.lastFree} total={wheel and wheel.total} | offset={timeOffset[player] or 0}`
	end
	hook.Parent = game:GetService("ServerStorage")
end
