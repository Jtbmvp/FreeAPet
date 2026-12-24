--!strict
-- Codes typed in the Store (2026-12-23). The client sends the text and shows the answer; the code, its date, who
-- already used it and the reward are decided here. The mark and the reward go into the profile together, with no
-- yield between them, so a code is paid once per account.
--   data.codes[CODE] = unix time it was used
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Capsules = require(ReplicatedStorage.Shared.Combat.Capsules)
local Config = require(ReplicatedStorage.Shared.Config)
local Shop = require(ReplicatedStorage.Shared.Config.RobuxShop)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local RewardData = require(ReplicatedStorage:WaitForChild("DailyRewards"):WaitForChild("RewardData") :: ModuleScript) :: any
local AnimalService = require(script.Parent.AnimalService)
local BoostService = require(script.Parent.BoostService)
local CodeList = require(script.Parent.CodeList)
local GlobalCodes = require(script.Parent.GlobalCodes)
local HomeService = require(script.Parent.HomeService)
local Guard = require(script.Parent.PlayerMutationGuard)
local PlayerDataService = require(script.Parent.PlayerDataService)
local PlayerStateService = require(script.Parent.PlayerStateService)
local ProgressionService = require(script.Parent.ProgressionService)

local CodeService = {}
local SAVE_KEY = "codes"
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
	if code.pet then
		table.insert(parts, `{Config.Species[code.pet].displayName} Lv {code.petLevel or 1}`)
	end
	if code.cash then
		table.insert(parts, `${commas(code.cash)}`)
	end
	if code.capsules then
		table.insert(parts, plural(code.capsules, Capsules.byId[Capsules.legacy[code.capsuleType or "PetCapsule"]].name))
	end
	if code.spins then
		table.insert(parts, plural(code.spins, "Wheel Spin"))
	end
	if code.xp then
		table.insert(parts, `{commas(code.xp)} XP`)
	end
	for _, id in code.potions or {} do
		local potion = Shop.PotionById(id) :: Shop.Potion
		table.insert(parts, `{(Shop.KindById(potion.kind) :: Shop.Kind).name} ({potion.label})`)
	end
	return table.concat(parts, " + ")
end

-- No yields. `pet` was created by Redeem, before the code was marked as used.
local function grant(player: Player, data: any, code: CodeList.Code, pet: AnimalService.AnimalRecord?)
	if pet and not HomeService.Receive(player, pet) then
		HomeService.Store(player, pet)
	end
	if code.cash then
		PlayerStateService.AddCash(player, code.cash) -- as written: a 2x potion does not double it
	end
	if code.capsules and code.capsuleType then
		if type(data.capsuleStock) ~= "table" then
			data.capsuleStock = {}
		end
		data.capsuleStock[code.capsuleType] = (tonumber(data.capsuleStock[code.capsuleType]) or 0) + code.capsules
	elseif code.capsules then
		data.capsules = (tonumber(data.capsules) or 0) + code.capsules -- the Basic ones have their own counter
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
	if code.xp then
		ProgressionService.GrantPlayerXp(player, code.xp, "code") -- saves the profile itself
	else
		PlayerDataService.SaveNow(player)
	end
end

-- A code made or changed by an admin first; then CodeList, whose codes with live = false work only in Studio.
local function find(name: string): CodeList.Code?
	local code = GlobalCodes.All()[name]
	if code then
		return if code.live then code else nil
	end
	local listed = CodeList[name]
	return if listed and (listed.live or RunService:IsStudio()) then listed else nil
end

-- "ok" (with the reward's text) | "invalid" | "expired" | "used" | "wait" | "busy" | "full" (no room for the pet: the code stays unused)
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
	local name = GlobalCodes.CleanName(text)
	if not GlobalCodes.Ready() then
		return "busy"
	end
	local code = if name then find(name) else nil
	if not name or not code then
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
	local pet: AnimalService.AnimalRecord? = nil
	if code.pet then
		if not HomeService.CanAcquire(player) then
			return "full"
		end
		pet = AnimalService.Restore(HttpService:GenerateGUID(false), {
			speciesId = code.pet,
			size = 1,
			slot = 0,
			level = code.petLevel or 1,
			xp = 0,
			location = "Inventory",
			origin = { ownerUserId = player.UserId, ownerName = player.DisplayName, capturedAt = os.time(), place = "Code" },
		} :: any, player.UserId)
		if not pet then
			return "busy"
		end
	end
	used[name] = os.time()
	grant(player, data, code, pet)
	return "ok", describe(code)
end

----------------------------------------------------------------- Admin panel (AdminService checked who is asking)
-- Every code, for the panel: { name, text, state = "on" | "off" | "ended", mine = made or changed in the panel, code }
function CodeService.List(): { any }
	local list = {}
	local function add(name: string, code: CodeList.Code, mine: boolean)
		table.insert(list, {
			name = name, text = describe(code), mine = mine, code = code,
			state = if code.expires and os.time() > code.expires then "ended" elseif code.live then "on" else "off",
		})
	end
	local all = GlobalCodes.All()
	for name, code in all do
		add(name, code, true)
	end
	for name, code in CodeList do
		if not all[name] then
			add(name, code, false)
		end
	end
	local order = { on = 1, off = 2, ended = 3 }
	table.sort(list, function(a, b)
		if a.state ~= b.state then
			return order[a.state] < order[b.state]
		end
		return a.name < b.name
	end)
	return list
end

-- raw = { name, cash?, capsules?, capsuleType?, pet?, petLevel?, spins?, xp?, potions?, days? }. Saving turns the code on.
function CodeService.Save(raw: unknown): (boolean, string)
	if type(raw) ~= "table" then
		return false, "Invalid code."
	end
	local from = raw :: any
	local name = GlobalCodes.CleanName(from.name)
	if not name then
		return false, `Name: 3 to {GlobalCodes.MAX_NAME} letters and numbers.`
	end
	local days = from.days
	if days ~= nil and (type(days) ~= "number" or days % 1 ~= 0 or days < 1 or days > GlobalCodes.MAX_DAYS) then
		return false, `Days: 1 to {GlobalCodes.MAX_DAYS}, or empty for no end.`
	end
	local code, problem = GlobalCodes.Check({
		live = true, cash = from.cash, capsules = from.capsules, spins = from.spins, xp = from.xp, potions = from.potions,
		capsuleType = from.capsuleType, pet = from.pet, petLevel = from.petLevel,
		expires = if days then os.time() + days * 86400 else nil,
	})
	if not code then
		return false, problem
	end
	local ok, message = GlobalCodes.Set(name, code)
	return ok, if ok then `Code {name} is on: {describe(code)}{if days then `, for {days} day(s)` else ""}` else message
end

function CodeService.Toggle(text: unknown): (boolean, string)
	local name = GlobalCodes.CleanName(text)
	local code = name and (GlobalCodes.All()[name] or CodeList[name])
	if not name or not code then
		return false, "That code no longer exists."
	end
	local copy = table.clone(code)
	copy.live = not code.live
	local ok, message = GlobalCodes.Set(name, copy)
	return ok, if ok then `Code {name} is {if copy.live then "on" else "off"}` else message
end

function CodeService.Delete(text: unknown): (boolean, string)
	local name = GlobalCodes.CleanName(text)
	if not name or not GlobalCodes.All()[name] then
		return false, "Only codes made here can be deleted. Turn this one off."
	end
	local ok, message = GlobalCodes.Set(name, nil)
	return ok, if not ok then message elseif CodeList[name] then `Code {name} is back to how it was at the start` else `Code {name} deleted`
end

function CodeService.Start()
	if started then
		return
	end
	started = true
	for name, code in CodeList do
		-- a typing mistake in the list fails here, not in a player's hands
		assert(GlobalCodes.CleanName(name) == name, `bad code name {name}`)
		assert(not code.capsuleType or GlobalCodes.CapsuleOk(code.capsuleType), `code {name}: unknown capsule`)
		assert(not code.pet or Config.Species[code.pet], `code {name}: unknown pet`)
		for _, id in code.potions or {} do
			local potion = Shop.PotionById(id)
			assert(potion and potion.minutes, `code {name}: unknown potion {id}`)
		end
		assert(describe(code) ~= "", `code {name} gives nothing`)
	end
	GlobalCodes.Start()
	Remotes.GetFunction("RedeemCode").OnServerInvoke = function(player: Player, text: unknown)
		return CodeService.Redeem(player, text)
	end
	Players.PlayerRemoving:Connect(function(player)
		tries[player] = nil
	end)
end

return CodeService
