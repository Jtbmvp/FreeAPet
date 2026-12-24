--!nonstrict
-- ServerScriptService.TravelerShop (ModuleScript, 2026-12-15): server side of the shared capsule shop.
-- NPC scripts call Open(player, root) after their own checks; the shop session remembers which NPC
-- opened it, and every purchase is re-checked here (session age, distance, battle, unlock, cash, save).
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Folder = ReplicatedStorage:WaitForChild("TravelerShop")
local D = require(Folder:WaitForChild("ShopData"))
local QuestData = require(ReplicatedStorage:WaitForChild("NpcQuests"):WaitForChild("QuestData"))
local Services = ServerScriptService:WaitForChild("Server"):WaitForChild("Services")
local PlayerData = require(Services.PlayerDataService)
local PlayerState = require(Services.PlayerStateService)
local Guard = require(Services.PlayerMutationGuard)
local RobuxShop = require(ReplicatedStorage.Shared.Config.RobuxShop)

local Remotes = Folder:WaitForChild("Remotes")
local OpenRemote = Remotes:WaitForChild("Open") :: RemoteEvent -- server -> client { view, anchor }
local CloseRemote = Remotes:WaitForChild("Close") :: RemoteEvent -- client -> server
local BuyRemote = Remotes:WaitForChild("Buy") :: RemoteFunction -- client -> server (capsule id)

local M = {}
local sessions: { [Player]: { root: BasePart, at: number } } = {}
local lastBuy: { [Player]: number } = {}
local savePending: { [Player]: boolean } = {}

local function dataOf(player: Player): any
	local data = PlayerData.Get(player) :: any
	if not data or not PlayerData.IsReady(player) then
		return nil
	end
	if type(data[D.STOCK_KEY]) ~= "table" then
		data[D.STOCK_KEY] = {}
	end
	return data
end

function M.IsUnlocked(data: any, item: any): boolean
	local u = item.unlock
	if u.quest then
		local quests = data[QuestData.SAVE_KEY]
		local entry = type(quests) == "table" and quests[u.quest]
		return type(entry) == "table" and entry.state == "done"
	end
	local state = data[u.key]
	return type(state) == "table" and state[u.field] == true
end

function M.View(data: any)
	local items = {}
	for _, item in D.Items do
		table.insert(items, {
			id = item.id,
			owned = tonumber(data[D.STOCK_KEY][item.id]) or 0,
			locked = not M.IsUnlocked(data, item),
		})
	end
	return { cash = data.cash or 0, basic = data.capsules or 0, items = items }
end

-- Adds capsules to the save (free gifts). Caller checks Guard / saves.
function M.Give(data: any, id: string, n: number)
	local stock = data[D.STOCK_KEY]
	stock[id] = math.clamp((tonumber(stock[id]) or 0) + n, 0, D.MAX_STOCK)
end

-- (2026-12-22, Phase 18) While the four merchants are open, this old shop sells nothing: it has no stock limit and other
-- prices. Phase 18 sets the attribute and removes it when switched off, then this shop is back. Owned capsules stay.
local function replaced(): boolean
	local folder = ReplicatedStorage:FindFirstChild("Phase18")
	return folder ~= nil and folder:GetAttribute("Shops") == true
end

function M.Open(player: Player, root: BasePart)
	if replaced() then
		return
	end
	local data = dataOf(player)
	if not data then
		return
	end
	sessions[player] = { root = root, at = os.clock() }
	OpenRemote:FireClient(player, { view = M.View(data), anchor = root })
end

local function near(player: Player, root: BasePart): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	return humanoid ~= nil and humanoid.Health > 0 and hrp ~= nil and (hrp.Position - root.Position).Magnitude <= D.SHOP_DISTANCE
end

-- (2026-12-22, B6) Save soon after a purchase instead of waiting for the autosave. Cash and the capsule are in the
-- same profile, so one save holds both. A burst of clicks shares one request; leaving saves anyway.
local function saveSoon(player: Player)
	if savePending[player] then
		return
	end
	savePending[player] = true
	task.delay(D.SAVE_DELAY or 1.5, function()
		savePending[player] = nil
		PlayerData.SaveNow(player) -- does nothing once the player has left
	end)
end

-- currency: nil = Cash, "Robux" = open Roblox's prompt after the same checks (RobuxShopService grants the receipt)
local function buy(player: Player, itemId: unknown, currency: unknown)
	if typeof(itemId) ~= "string" or #itemId > 32 or (currency ~= nil and currency ~= "Robux") then
		return { ok = false, msg = "Invalid item." }
	end
	local now = os.clock()
	if now - (lastBuy[player] or -math.huge) < 0.25 then
		return { ok = false, msg = "Slow down!" }
	end
	lastBuy[player] = now
	if replaced() then
		return { ok = false, msg = "This shop has moved. Visit the new merchants!" }
	end
	local data = dataOf(player)
	local item = D.ById[itemId]
	local session = sessions[player]
	if not data or not item then
		return { ok = false, msg = "Invalid item." }
	end
	if not session or now - session.at > 900 or not session.root.Parent then
		return { ok = false, msg = "Talk to a shopkeeper first." }
	end
	if player:GetAttribute("InBattle") or not near(player, session.root) then
		return { ok = false, msg = "Too far from the shop." }
	end
	if not M.IsUnlocked(data, item) then
		return { ok = false, msg = item.hint .. " first.", view = M.View(data) }
	end
	local owned = tonumber(data[D.STOCK_KEY][item.id]) or 0
	if owned >= D.MAX_STOCK then
		return { ok = false, msg = "You can't carry more of these.", view = M.View(data) }
	end
	if Guard.IsBusy(player) then
		return { ok = false, msg = "Your save is busy, try again in a second." }
	end
	if currency == "Robux" then
		local product = RobuxShop.capsules[item.id]
		if not product or product.productId == 0 then
			return { ok = false, msg = "Not for sale with Robux yet.", view = M.View(data) }
		end
		MarketplaceService:PromptProductPurchase(player, product.productId)
		return { ok = true, robux = true, msg = "", view = M.View(data) }
	end
	if not PlayerState.TrySpend(player, item.price) then
		return { ok = false, msg = "Not enough Cash.", view = M.View(data) }
	end
	data[D.STOCK_KEY][item.id] = owned + 1
	saveSoon(player)
	return { ok = true, msg = `+1 {item.name}!`, view = M.View(data) }
end
M.Buy = buy -- Studio QA hooks

BuyRemote.OnServerInvoke = buy
CloseRemote.OnServerEvent:Connect(function(player)
	sessions[player] = nil
end)
Players.PlayerRemoving:Connect(function(player)
	sessions[player], lastBuy[player] = nil, nil
end)

return M
