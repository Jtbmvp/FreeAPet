--!strict
-- Personal boosts (2026-12-23): the 2x Cash / 2x Catch / 2x XP potions and the VIP pass.
-- Timed potions wait in the inventory (data.robuxShop.potions) until the player uses them. The time left
-- is saved in the profile and only runs while the player is online. Lifetime potions and VIP are game
-- passes: read from Roblox on join and right after a purchase, never saved.
-- Only requires PlayerDataService/NotifyService, so any reward service can ask it for a multiplier.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shop = require(ReplicatedStorage.Shared.Config.RobuxShop)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Guard = require(script.Parent.PlayerMutationGuard)
local NotifyService = require(script.Parent.NotifyService)
local PlayerDataService = require(script.Parent.PlayerDataService)

local BoostService = {}
local MAX_SECONDS = 1000 * 60 * 60 -- a sane ceiling for a stacked timer
local TICK = 1

local endsAt: { [Player]: { [string]: number } } = {} -- server time each running boost ends
local passes: { [Player]: { [string]: boolean } } = {} -- "VIP" | Lifetime potion id
local lastUse: { [Player]: number } = {}
local started = false

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function finite(value: unknown): number
	return if type(value) == "number" and value == value and value > 0 and value < math.huge then value else 0
end

-- data.robuxShop = { purchases = { [PurchaseId] = os.time() }, potions = { [id] = n }, left = { [kind] = seconds },
--   starter = true once the Starter Pack was bought }
function BoostService.Book(data: any): any
	local book = data[Shop.saveKey]
	if type(book) ~= "table" then
		book = {}
		data[Shop.saveKey] = book
	end
	for _, key in { "purchases", "potions", "left" } do
		if type(book[key]) ~= "table" then
			book[key] = {}
		end
	end
	return book
end

function BoostService.HasPass(player: Player, id: string): boolean
	local mine = passes[player]
	return mine ~= nil and mine[id] == true
end

function BoostService.IsVip(player: Player): boolean
	return BoostService.HasPass(player, Shop.vip.id)
end

function BoostService.IsLifetime(player: Player, kind: string): boolean
	return BoostService.HasPass(player, kind .. "Lifetime")
end

local function boosted(player: Player, kind: string): boolean
	if BoostService.IsLifetime(player, kind) then
		return true
	end
	local mine = endsAt[player]
	return mine ~= nil and (mine[kind] or 0) > now()
end

-- 2x first, then VIP's +10%
function BoostService.CashMultiplier(player: Player): number
	return (if boosted(player, "Cash") then Shop.boost else 1) * (if BoostService.IsVip(player) then Shop.vip.cash else 1)
end

function BoostService.CatchMultiplier(player: Player): number
	return if boosted(player, "Catch") then Shop.boost else 1
end

function BoostService.XpMultiplier(player: Player): number
	return if boosted(player, "XP") then Shop.boost else 1
end

local function set(player: Player, name: string, value: any)
	if player:GetAttribute(name) ~= value then
		player:SetAttribute(name, value)
	end
end

local function publish(player: Player)
	set(player, "VIP", if BoostService.IsVip(player) then true else nil)
	for _, kind in Shop.kinds do
		local ends = endsAt[player] and endsAt[player][kind.id]
		set(player, Shop.BoostAttribute(kind.id), if BoostService.IsLifetime(player, kind.id) then -1 else ends)
	end
	set(player, "CashBoost", BoostService.CashMultiplier(player))
	local data = PlayerDataService.Get(player) :: any
	if data then
		local potions = BoostService.Book(data).potions
		for _, potion in Shop.potions do
			if potion.minutes then
				set(player, "Potion_" .. potion.id, math.floor(finite(potions[potion.id])))
			end
		end
	end
end
BoostService.Publish = publish

-- Puts potions in the inventory. The caller owns the save.
function BoostService.AddPotion(player: Player, data: any, id: string, count: number)
	local potion = Shop.PotionById(id)
	assert(potion and potion.minutes, "not a timed potion")
	local potions = BoostService.Book(data).potions
	potions[id] = math.floor(finite(potions[id])) + count
	publish(player)
end

-- The player drinks one potion from the inventory. Same kind: the time adds up.
function BoostService.Use(player: Player, id: unknown): (boolean, string)
	local potion = Shop.PotionById(id)
	if not potion or not potion.minutes then
		return false, "Unknown potion."
	end
	local data = PlayerDataService.Get(player) :: any
	local running = endsAt[player]
	if not data or not running or not PlayerDataService.IsReady(player) or Guard.IsBusy(player) then
		return false, "Your save is busy, try again in a second."
	end
	local kind = Shop.KindById(potion.kind) :: Shop.Kind
	if BoostService.IsLifetime(player, potion.kind) then
		return false, `You already have {kind.name} forever. The potion stays in your inventory.`
	end
	local book = BoostService.Book(data)
	local owned = math.floor(finite(book.potions[potion.id]))
	if owned < 1 then
		return false, "You don't have this potion."
	end
	local left = math.max(0, (running[potion.kind] or 0) - now()) + potion.minutes * 60
	if left > MAX_SECONDS then
		return false, "This boost is already at its maximum time."
	end
	book.potions[potion.id] = if owned > 1 then owned - 1 else nil
	book.left[potion.kind] = left
	running[potion.kind] = now() + left
	publish(player)
	PlayerDataService.SaveNow(player) -- potion and time are in the same profile
	return true, `{kind.name} is active: {math.ceil(left / 60)} min left!`
end

-- A pass came (or went): Lifetime freezes that kind's timer, nothing is lost.
function BoostService.SetPass(player: Player, id: string, on: boolean)
	local mine = passes[player]
	if not mine or (mine[id] == true) == on then
		return
	end
	mine[id] = if on then true else nil
	local potion = Shop.PotionById(id)
	local running = endsAt[player]
	local data = PlayerDataService.Get(player) :: any
	if potion and running and data then
		local left = BoostService.Book(data).left
		if on then
			left[potion.kind] = if running[potion.kind] then math.max(0, running[potion.kind] - now()) else left[potion.kind]
			running[potion.kind] = nil :: any
		elseif finite(left[potion.kind]) > 0 then
			running[potion.kind] = now() + finite(left[potion.kind])
		end
	end
	publish(player)
end

-- true/false, or nil when Roblox did not answer
local function owns(player: Player, passId: number): boolean?
	local ok, status = pcall(function()
		return (MarketplaceService :: any):GetPassOwnershipAsync(player, passId)
	end)
	if ok and type(status) == "table" then
		return status.Active == true -- owned, or in a free trial
	end
	return nil
end

local function readPasses(player: Player)
	for passId, id in Shop.passes do
		task.spawn(function()
			for attempt = 1, 5 do
				local owned = owns(player, passId)
				if player.Parent ~= Players then
					return
				end
				if owned ~= nil then
					if owned then
						BoostService.SetPass(player, id, true)
					end
					return
				end
				task.wait(attempt * 2)
			end
			warn(`[Boosts] Roblox did not answer whether a player owns {id}`)
		end)
	end
end

-- The event only says the prompt closed: ownership is asked again before anything is given.
-- Studio's test purchases never become owned, so there (and only there) the event is enough.
local function passBought(player: Player, passId: number, purchased: boolean)
	local id = Shop.passes[passId]
	if not purchased or not id then
		return
	end
	for _, delay in { 0, 1, 2, 4, 8, 15 } do
		task.wait(delay)
		if player.Parent ~= Players then
			return
		end
		if RunService:IsStudio() or owns(player, passId) == true then
			if not BoostService.HasPass(player, id) then
				BoostService.SetPass(player, id, true)
				local potion = Shop.PotionById(id)
				local kind = potion and Shop.KindById(potion.kind)
				NotifyService.Send(player, {
					text = if kind then `{kind.name} is now active forever!` else "👑 You are VIP! +10% Cash, gold name and the VIP area.",
					kind = "success",
				})
			end
			return
		end
	end
end

-- Writes the time left into the profile; a boost that ran out is removed.
local function sync(player: Player, data: any)
	local running = endsAt[player]
	if not running or not data then
		return
	end
	local book = BoostService.Book(data)
	local ended = false
	for kind, ends in running do
		local left = ends - now()
		if left > 0 then
			book.left[kind] = left
		else
			book.left[kind], running[kind] = nil, nil :: any
			ended = true
			local def = Shop.KindById(kind)
			NotifyService.Send(player, { text = `{if def then def.name else kind} has run out.`, kind = "info" })
		end
	end
	if ended then
		publish(player)
	end
end

function BoostService.Start()
	if started then
		return
	end
	started = true
	local function joined(player: Player)
		if not passes[player] then
			passes[player] = {}
			readPasses(player)
		end
	end
	PlayerDataService.OnLoaded(function(player, data)
		joined(player)
		local running: { [string]: number } = {}
		local left = BoostService.Book(data).left
		for _, kind in Shop.kinds do
			local seconds = math.min(finite(left[kind.id]), MAX_SECONDS)
			if seconds > 0 and not BoostService.IsLifetime(player, kind.id) then
				running[kind.id] = now() + seconds
			end
		end
		endsAt[player] = running
		publish(player)
	end)
	PlayerDataService.OnBeforeSave(function(player, data)
		sync(player, data)
	end)
	Players.PlayerAdded:Connect(joined)
	for _, player in Players:GetPlayers() do
		joined(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		passes[player], lastUse[player] = nil, nil
		task.delay(5, function() -- the last save still reads the timers
			endsAt[player] = nil
		end)
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(passBought)
	Remotes.Get("UsePotion").OnServerEvent:Connect(function(player, id: unknown)
		local at = os.clock()
		if type(id) ~= "string" or #id > 32 or at - (lastUse[player] or -math.huge) < 0.3 then
			return
		end
		lastUse[player] = at
		local ok, message = BoostService.Use(player, id)
		NotifyService.Send(player, { text = message, kind = if ok then "success" else "warning" })
	end)
	task.spawn(function()
		while true do
			task.wait(TICK)
			for player in endsAt do
				if player.Parent == Players and PlayerDataService.IsReady(player) then
					sync(player, PlayerDataService.Get(player))
				end
			end
		end
	end)
end

return BoostService
