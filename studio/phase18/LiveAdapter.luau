--!nonstrict
-- Wires the Phase 18 modules to the live services, or to `services` when given (tests: fixture profiles).
-- Creates no remotes, prompts or world objects: Runtime does, and passes the callbacks.
-- options: quests, encounters (booleans), combat (CombatBridge adapter), canBrowse() -> boolean
-- callbacks: lines (see QuestConversation), nearPoint(player, questId, pointId), questEvent(player, name, questId, result?),
--            reachable(player, npcId, distance), nearNpc(player, questId),
--            sessionDetail?(player, npcId) -> string, sessionClosed(player, session, reason), purchaseAccepted(player, result), purchaseSaved(player, requestId)
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")

local SAVE_DELAY = 1.5
local Adapter = {}

function Adapter.build(callbacks: any, options: any?, services: any?): any
	local opt = options or {}
	local live = services or {}
	local Registry = require(script.Parent.QuestRegistry)
	local Catalogue = require(script.Parent.MerchantCatalogues)
	if not RunService:IsStudio() then
		assert(#Registry.pending() == 0, "quest values are not approved: " .. table.concat(Registry.pending(), ", "))
		assert(Catalogue.approved == true, "catalogue is not approved")
	end
	local PlayerData = live.PlayerData or require(Services.PlayerDataService)
	local PlayerState = live.PlayerState or require(Services.PlayerStateService)
	local Guard = live.Guard or require(Services.PlayerMutationGuard)
	local Progression = live.Progression or require(Services.ProgressionService)
	local Inventory = live.Inventory or require(Services.InventoryService)
	local problems = require(script.Parent.CatalogueRules).check(Catalogue)
	assert(#problems == 0, "catalogue breaks the approved direction: " .. table.concat(problems, "; "))
	local Ledger = require(script.Parent.StockLedger)
	local Rotation = require(script.Parent.StockRotation)

	local function unix(): number return math.floor(Workspace:GetServerTimeNow()) end
	local function newId(): string return HttpService:GenerateGUID(false) end
	local function inBattle(player: Player): boolean return player:GetAttribute("InBattle") == true end

	local sessions = require(script.Parent.InteractionSessions).new({
		now = os.clock, newId = newId, onClosed = callbacks.sessionClosed, detail = callbacks.sessionDetail,
		reachable = function(player, npcId, distance)
			return not inBattle(player) and callbacks.reachable(player, npcId, distance)
		end,
	})
	local waiting: { [Player]: string } = {}
	local shop = require(script.Parent.MerchantShop).new({
		now = unix, clock = os.clock, newId = newId,
		isReady = PlayerData.IsReady, isBusy = Guard.IsBusy, get = PlayerData.Get,
		trySpend = PlayerState.TrySpend, refund = PlayerState.AddCash,
		freeSlots = function(player)
			local view = Inventory.Get(player, "All")
			return if view then view.freeSlots else 0
		end,
		-- A burst of purchases becomes one save request. Receipts are appended in order, so a
		-- snapshot holding the newest one holds them all. Leaving saves anyway (EndSession).
		save = function(player, requestId)
			if waiting[player] then
				waiting[player] = requestId
				return
			end
			waiting[player] = requestId
			task.delay(SAVE_DELAY, function()
				local newest = waiting[player]
				waiting[player] = nil
				if newest and player.Parent then
					PlayerData.SaveConfirmed(player, function(saved)
						return Ledger.receipt(saved, newest) ~= nil
					end, function()
						callbacks.purchaseSaved(player, newest)
					end)
				end
			end)
		end,
		accepted = callbacks.purchaseAccepted,
	}, sessions, Rotation.compile(Catalogue))
	local encounters = require(script.Parent.QuestEncounters).new({ now = unix, newId = newId })
	local rewardDeps = {
		isReady = PlayerData.IsReady, isBusy = Guard.IsBusy, inBattle = inBattle, nearNpc = callbacks.nearNpc,
		get = PlayerData.Get, addCash = PlayerState.AddCash, earnCash = PlayerState.EarnCash, now = unix,
		commitXp = function(player, amount) return Progression.GrantPlayerXp(player, amount, "quest") end,
		save = PlayerData.SaveNow,
	}
	local talk = require(script.Parent.QuestConversation).new(setmetatable({ event = callbacks.questEvent }, { __index = rewardDeps }), sessions, callbacks.lines)
	local merchants = require(script.Parent.MerchantConversation).new({
		isReady = PlayerData.IsReady, canBrowse = opt.canBrowse or function() return false end,
	}, sessions, shop)
	local gateway = require(script.Parent.RequestGateway).new({
		clock = os.clock, now = unix, isReady = PlayerData.IsReady, inBattle = inBattle, get = PlayerData.Get, nearPoint = callbacks.nearPoint,
		changed = function(player, questId, code, pointId) callbacks.questEvent(player, code, questId, { pointId = pointId }) end,
	}, sessions, talk, shop, merchants)
	local objectives = require(script.Parent.QuestObjectives).new({
		isReady = PlayerData.IsReady, inBattle = inBattle, get = PlayerData.Get, nearPoint = callbacks.nearPoint,
		changed = function(player, questId, code, pointId) callbacks.questEvent(player, code, questId, { pointId = pointId }) end,
	}, function(player, questId, pointId) return gateway:found(player, questId, pointId) end,
		encounters, require(script.Parent.CombatBridge).wrap(opt.combat, opt.encounters == true))
	Players.PlayerRemoving:Connect(function(player)
		sessions:close(player, "Left")
		shop:forget(player)
		gateway:forget(player)
		waiting[player] = nil
		encounters:cancel(player.UserId)
	end)
	task.spawn(function()
		while true do
			task.wait(0.5)
			sessions:sweep()
		end
	end)
	return { sessions = sessions, shop = shop, encounters = encounters, rewardDeps = rewardDeps, talk = talk, gateway = gateway,
		merchants = merchants, objectives = objectives, get = PlayerData.Get, isReady = PlayerData.IsReady }
end

return Adapter
