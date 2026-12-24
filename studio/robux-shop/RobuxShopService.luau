--!strict
-- Grants the developer products of Config.RobuxShop (2026-12-23): timed potions, the Starter Pack and the
-- capsules of the Traveler's Shop and the four merchants. Same contract as DailyBundleService: the PurchaseId and what it gave go into
-- the profile together, and PurchaseGranted is only answered once that save is confirmed. A retried
-- receipt finds the PurchaseId and gives nothing again.
-- Called from ServerLuckService.ProcessReceipt, the place's only ProcessReceipt.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local Shop = require(ReplicatedStorage.Shared.Config.RobuxShop)
local Capsules = require(ReplicatedStorage.Shared.Combat.Capsules)
local AnimalService = require(script.Parent.AnimalService)
local BoostService = require(script.Parent.BoostService)
local HomeService = require(script.Parent.HomeService)
local NotifyService = require(script.Parent.NotifyService)
local PlayerDataService = require(script.Parent.PlayerDataService)

local RobuxShopService = {}
-- The merchants (Phase18.LiveAdapter) hear about a paid capsule here: (player, data, capsule id, PurchaseId). Must not yield.
RobuxShopService.OnCapsule = nil :: ((Player, any, string, string) -> ())?
local SAVE_WAIT = 25 -- seconds a receipt waits for its save before Roblox is told to retry later
local KEEP = 300 -- PurchaseIds remembered per player; the oldest go first

local function granted(saved: any, purchaseId: string): boolean
	local book = saved and saved[Shop.saveKey]
	return type(book) == "table" and type(book.purchases) == "table" and book.purchases[purchaseId] ~= nil
end

local function remember(book: any, purchaseId: string)
	book.purchases[purchaseId] = os.time()
	local ids = {}
	for id in book.purchases do
		table.insert(ids, id)
	end
	if #ids > KEEP then
		table.sort(ids, function(a, b)
			return book.purchases[a] < book.purchases[b]
		end)
		for i = 1, #ids - KEEP do
			book.purchases[ids[i]] = nil
		end
	end
end

function RobuxShopService.HasStarter(data: any): boolean
	local book = data[Shop.saveKey]
	return type(book) == "table" and book.starter == true
end

-- What the Store lists. Read only.
function RobuxShopService.Slots(player: Player, data: any): { any }
	local slots = {}
	local starter = Shop.starter
	if not RobuxShopService.HasStarter(data) then
		table.insert(slots, {
			id = starter.id, category = "Bundles", name = starter.name, price = starter.robux, currency = "Robux",
			productId = starter.productId, status = "Listed", enabled = starter.productId ~= 0,
		})
	end
	local vip = BoostService.IsVip(player)
	table.insert(slots, {
		id = Shop.vip.id, category = "Passes", name = Shop.vip.name, price = Shop.vip.robux, currency = "Robux",
		passId = Shop.vip.passId, status = "Listed", bought = vip, enabled = not vip and Shop.vip.passId ~= 0,
	})
	local potions = BoostService.Book(data).potions
	for _, potion in Shop.potions do
		local forever = BoostService.IsLifetime(player, potion.kind)
		table.insert(slots, {
			id = potion.id, category = "Potions", name = potion.kind .. " " .. potion.label, price = potion.robux, currency = "Robux",
			productId = potion.productId, passId = potion.passId, status = "Listed",
			owned = if potion.minutes then potions[potion.id] or 0 else 0,
			bought = forever,
			enabled = not forever and (potion.productId or potion.passId or 0) ~= 0,
		})
	end
	return slots
end

-- A locked capsule is never handed over early. The shop does not offer it; if a modified client pays for one
-- anyway, the receipt waits (NotProcessedYet) and is delivered once the player has unlocked it.
local function capsuleUnlocked(data: any, id: string): boolean
	local shop = require(ServerScriptService:WaitForChild("TravelerShop") :: ModuleScript) :: any
	local item = require(ReplicatedStorage.TravelerShop.ShopData).ById[id]
	local merchants = ReplicatedStorage:FindFirstChild("Phase18")
	if not item or (merchants and merchants:GetAttribute("Shops") == true) then
		return true -- the merchants sell to everyone: no quest stands before their capsules
	end
	return shop.IsUnlocked(data, item)
end

-- No yields: everything lands in one profile snapshot.
local function grant(player: Player, data: any, item: { type: string, id: string }, purchaseId: string)
	local book = BoostService.Book(data)
	remember(book, purchaseId)
	local text
	if item.type == "potion" then
		local potion = Shop.PotionById(item.id) :: Shop.Potion
		local kind = Shop.KindById(potion.kind) :: Shop.Kind
		BoostService.AddPotion(player, data, potion.id, 1)
		text = `+1 {kind.name} potion ({potion.label}). Use it from your Inventory!`
	elseif item.type == "capsule" then
		if item.id == "PetCapsule" then
			data.capsules += 1 -- the Basic ones have their own counter
		else
			if type(data.capsuleStock) ~= "table" then
				data.capsuleStock = {}
			end
			data.capsuleStock[item.id] = (tonumber(data.capsuleStock[item.id]) or 0) + 1
		end
		local known = require(ReplicatedStorage.TravelerShop.ShopData).ById[item.id]
		local capsuleId = Capsules.legacy[item.id]
		text = `+1 {if known then known.name else Capsules.byId[capsuleId].name}!`
		if RobuxShopService.OnCapsule then
			local ok, problem = pcall(RobuxShopService.OnCapsule, player, data, item.id, purchaseId)
			if not ok then
				warn(`[RobuxShop] merchant not told: {problem}`) -- the capsule is already delivered
			end
		end
	else
		-- The Store hides the pack once `starter` is set and refuses to sell it again. If a second one is
		-- still paid for (two prompts open at once), it is delivered: nobody pays for nothing.
		local starter = Shop.starter
		book.starter = true
		local record = AnimalService.Restore(HttpService:GenerateGUID(false), {
			speciesId = starter.speciesId,
			size = 1,
			slot = 0,
			level = starter.petLevel,
			xp = 0,
			location = "Inventory",
			origin = { ownerUserId = player.UserId, ownerName = player.DisplayName, capturedAt = os.time(), place = "Shop" },
		} :: any, player.UserId)
		if record and not HomeService.Receive(player, record) then
			HomeService.Store(player, record)
		end
		data.capsules += starter.capsules
		BoostService.AddPotion(player, data, starter.potion, 1)
		text = `🎁 Starter Pack: {Config.Species[starter.speciesId].displayName}, {starter.capsules} Basic Capsules and a 2x XP potion!`
	end
	NotifyService.Send(player, { text = text, kind = "success" })
end

-- nil = not one of these products (another handler decides)
function RobuxShopService.ProcessReceipt(receipt: any): Enum.ProductPurchaseDecision?
	local item = Shop.ForProduct(receipt.ProductId)
	if not item then
		return nil
	end
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local data = player and PlayerDataService.Get(player)
	if not player or not data or not PlayerDataService.IsReady(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- granted when they are back
	end
	local purchaseId = tostring(receipt.PurchaseId)
	if granted(PlayerDataService.GetCommitted(player), purchaseId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	if not granted(data, purchaseId) then
		if item.type == "capsule" and not capsuleUnlocked(data, item.id) then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		grant(player, data, item, purchaseId)
	end
	local done = false
	PlayerDataService.SaveConfirmed(player, function(saved)
		return granted(saved, purchaseId)
	end, function()
		done = true
	end)
	local started = os.clock()
	while not done and os.clock() - started < SAVE_WAIT and player.Parent == Players do
		task.wait(0.25)
	end
	if done or granted(PlayerDataService.GetCommitted(player), purchaseId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet -- the PurchaseId is in the profile: no second grant
end

return RobuxShopService
