--!strict
-- Codes typed in the Store (2026-12-23). The client sends the text and shows the answer; the code, its date, who
-- already used it and the reward are decided here. The mark and the reward go into the profile together, with no
-- yield between them, so a code is paid once per account.
--   data.codes[CODE] = unix time it was used
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shop = require(ReplicatedStorage.Shared.Config.RobuxShop)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local RewardData = require(ReplicatedStorage:WaitForChild("DailyRewards"):WaitForChild("RewardData") :: ModuleScript) :: any
local BoostService = require(script.Parent.BoostService)
local CodeList = require(script.Parent.CodeList)
local Guard = require(script.Parent.PlayerMutationGuard)
local PlayerDataService = require(script.Parent.PlayerDataService)
local PlayerStateService = require(script.Parent.PlayerStateService)

local CodeService = {}
local SAVE_KEY = "codes"
local MAX_LENGTH = 24
local GAP = 0.5 -- seconds between two tries
local MISSES, LOCK = 8, 60 -- wrong codes in a row before a pause, and its length: no guessing by script

local tries: { [Player]: { last: number, misses: number, lockedUntil: number } } = {}
local started = false

local function commas(n: number): string
	return (tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

local function plural(n: number, word: string): string
	return `{n} {word}{if n == 1 then "" else "s"}`
end

local function describe(code: CodeList.Code): string
	local parts = {}
	if code.cash then
		table.insert(parts, `${commas(code.cash)}`)
	end
	if code.capsules then
		table.insert(parts, plural(code.capsules, "Capsule"))
	end
	if code.spins then
		table.insert(parts, plural(code.spins, "Wheel Spin"))
	end
	for _, id in code.potions or {} do
		local potion = Shop.PotionById(id) :: Shop.Potion
		table.insert(parts, `{(Shop.KindById(potion.kind) :: Shop.Kind).name} ({potion.label})`)
	end
	return table.concat(parts, " + ")
end

-- No yields.
local function grant(player: Player, data: any, code: CodeList.Code)
	if code.cash then
		PlayerStateService.AddCash(player, code.cash) -- as written: a 2x potion does not double it
	end
	if code.capsules then
		data.capsules = (tonumber(data.capsules) or 0) + code.capsules
	end
	if code.spins then
		local wheel = data[RewardData.SAVE_WHEEL]
		if type(wheel) ~= "table" then
			wheel = { lastFree = 0, extra = 0, total = 0 }
			data[RewardData.SAVE_WHEEL] = wheel
		end
		wheel.extra = (tonumber(wheel.extra) or 0) + code.spins
	end
	for _, id in code.potions or {} do
		BoostService.AddPotion(player, data, id, 1)
	end
end

-- "ok" (with the reward's text) | "invalid" | "expired" | "used" | "wait" | "busy"
function CodeService.Redeem(player: Player, text: unknown): (string, string?)
	local at = os.clock()
	local mine = tries[player] or { last = -math.huge, misses = 0, lockedUntil = 0 }
	tries[player] = mine
	if at < mine.lockedUntil then
		return "wait"
	elseif at - mine.last < GAP then
		return "busy"
	end
	mine.last = at
	local name = if type(text) == "string" and #text <= 64 then string.upper((text:gsub("%s", ""))) else ""
	local code = if #name <= MAX_LENGTH then CodeList[name] else nil
	if not code or not (code.live or RunService:IsStudio()) then
		mine.misses += 1
		if mine.misses >= MISSES then
			mine.misses, mine.lockedUntil = 0, at + LOCK
		end
		return "invalid"
	end
	local data = PlayerDataService.Get(player) :: any
	if not data or not PlayerDataService.IsReady(player) or Guard.IsBusy(player) then
		return "busy"
	end
	local used = data[SAVE_KEY]
	if type(used) ~= "table" then
		used = {}
		data[SAVE_KEY] = used
	end
	if used[name] then
		return "used"
	elseif code.expires and os.time() > code.expires then
		return "expired"
	end
	mine.misses = 0
	used[name] = os.time()
	grant(player, data, code)
	PlayerDataService.SaveNow(player)
	return "ok", describe(code)
end

function CodeService.Start()
	if started then
		return
	end
	started = true
	for name, code in CodeList do
		-- a typing mistake in the list fails here, not in a player's hands
		assert(#name <= MAX_LENGTH and name:match("^[%u%d]+$") ~= nil, `bad code name {name}`)
		for _, id in code.potions or {} do
			local potion = Shop.PotionById(id)
			assert(potion and potion.minutes, `code {name}: unknown potion {id}`)
		end
		assert(describe(code) ~= "", `code {name} gives nothing`)
	end
	Remotes.GetFunction("RedeemCode").OnServerInvoke = function(player: Player, text: unknown)
		return CodeService.Redeem(player, text)
	end
	Players.PlayerRemoving:Connect(function(player)
		tries[player] = nil
	end)
end

return CodeService
