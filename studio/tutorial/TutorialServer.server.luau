--!nonstrict
-- TutorialServer (MIDAS, 2026-11-30): first-join tutorial flag + one-time reward.
-- Saves in the game's own profile (PlayerDataService / ProfileStore):
--   data.tutorial = { done = bool, rewarded = bool }
-- The client only asks: "state" | "start" | "skip" | "complete".
--   skip     -> done = true (no reward)
--   complete -> done = true; the reward is paid once ever, and only if this
--               session really ran the tutorial ("start" at least MIN_SECONDS ago).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local REWARD = 250
local MIN_SECONDS = 20 -- a real run takes ~1-2 min; blocks "start" + instant "complete"

local Folder = ReplicatedStorage:FindFirstChild("Tutorial")
if not Folder then
	Folder = Instance.new("Folder")
	Folder.Name = "Tutorial"
	Folder.Parent = ReplicatedStorage
end
local Remotes = Folder:FindFirstChild("Remotes")
if not Remotes then
	Remotes = Instance.new("Folder")
	Remotes.Name = "Remotes"
	Remotes.Parent = Folder
end
local function remote(name: string): RemoteEvent
	local r = Remotes:FindFirstChild(name)
	if not r then
		r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = Remotes
	end
	return r
end
local StateRemote = remote("State") -- server -> client: { done, rewarded, starterDone, reward, given? }
local RequestRemote = remote("Request") -- client -> server: action string

local Services = ServerScriptService:WaitForChild("Server"):WaitForChild("Services")
local PlayerData = require(Services.PlayerDataService)
local PlayerState = require(Services.PlayerStateService)
local Guard = require(Services.PlayerMutationGuard)

local startedAt: { [Player]: number } = {}
local lastRequest: { [Player]: number } = {}

local function record(player: Player): (any?, any?)
	local data = PlayerData.Get(player) :: any
	if not data or not PlayerData.IsReady(player) then
		return nil, nil
	end
	local t = data.tutorial
	if type(t) ~= "table" then
		t = { done = false, rewarded = false }
		data.tutorial = t
	end
	return data, t
end

local function pushState(player: Player, given: number?)
	local data, t = record(player)
	if not data then
		return
	end
	local starters = data.starters
	StateRemote:FireClient(player, {
		done = t.done == true,
		rewarded = t.rewarded == true,
		starterDone = type(starters) == "table" and type(starters.choices) == "table" and #starters.choices > 0,
		reward = REWARD,
		given = given,
	})
end

RequestRemote.OnServerEvent:Connect(function(player: Player, action: unknown)
	if typeof(action) ~= "string" then
		return
	end
	local now = os.clock()
	if now - (lastRequest[player] or -math.huge) < 0.4 then
		return
	end
	lastRequest[player] = now
	local data, t = record(player)
	if not data then
		return
	end
	if action == "state" then
		pushState(player)
	elseif action == "start" then
		startedAt[player] = now
		pushState(player)
	elseif action == "skip" then
		startedAt[player] = nil
		if not t.done then
			t.done = true
			PlayerData.SaveNow(player)
		end
		pushState(player)
	elseif action == "complete" then
		local began = startedAt[player]
		startedAt[player] = nil
		if not began then
			return
		end
		t.done = true
		local given = nil
		if not t.rewarded and now - began >= MIN_SECONDS and not Guard.IsBusy(player) then
			t.rewarded = true
			PlayerState.AddCash(player, REWARD)
			given = REWARD
		end
		PlayerData.SaveNow(player)
		pushState(player, given)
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
	startedAt[player], lastRequest[player] = nil, nil
end)

-- Studio-only QA hook: ServerStorage.TutorialStudioTest:Invoke(player, "reset")
-- clears the flag so the first-join popup shows again (never in a live server).
if game:GetService("RunService"):IsStudio() then
	local hook = Instance.new("BindableFunction")
	hook.Name = "TutorialStudioTest"
	hook.OnInvoke = function(player: Player, what: string)
		local data, t = record(player)
		if what == "reset" and data then
			t.done, t.rewarded = false, false
			PlayerData.SaveNow(player)
		end
		return `tutorial done={t and t.done} rewarded={t and t.rewarded}`
	end
	hook.Parent = game:GetService("ServerStorage")
end
