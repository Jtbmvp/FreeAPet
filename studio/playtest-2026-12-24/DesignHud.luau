--!strict
-- Binds the HUD package from Claude Design (Client.DesignUI) to the game's real data.
-- The UI shows server state and sends intents; every mutation stays on the existing services.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)
local Format = require(Shared.Format)
local Sfx = require(Shared.Sfx)
local PetPresentation = require(Shared.PetPresentation)
local BattleMath = require(Shared.BattleMath)
local InventoryContract = require(Shared.Inventory)

local Client = script.Parent.Parent
local TabletData = require(Client.UI.TabletData)
local HudActions = require(Client.UI.HudActions)
local ActionState = require(Client.UI.HudActionState)
local HudState = require(Client.UI.HudState)
local BattleSettings = require(Client.Battle.BattleSettings)
local StoreController = require(script.Parent.StoreController)
local ContextActions = require(script.Parent.ContextActions)
local Notifications = require(script.Parent.Notifications)
local PetVisibility = require(script.Parent.PetVisibility)

local Design = Client.DesignUI
local Layout = require(Design.Core.Layout)
local Theme = require(Design.Core.Theme) :: any
local UIManager = require(Design.Core.UIManager) :: any
local Screens = Design.Screens

local DesignHud: any = {}
local running = false

local GROUP_ORDER = { Neutral = 1, Forest = 2, Desert = 3, Ice = 4, Kingdom = 5 }
local LOBBY_COLOURS = { "FF7CC8", "5CB8FF", "FFB04A", "6AE454", "C58BFF", "FFD23C" }
local NOTICE_GAP = 12

local function shortName(name: string): string
	if #name <= 11 then
		return name
	end
	return string.match(name, "(%S+)$") or name
end

function DesignHud.Start()
	if running then
		return
	end
	running = true
	local player = Players.LocalPlayer
	-- The HTML's canvas: 1920x1080 under one global scale, centred, on every viewport.
	local env = (Layout :: any).mount({ Canvas = Vector2.new(1920, 1080) })
	local stage = env.Stage
	-- The trade room has no HTML source: it keeps the supplied phone layout on its own stage.
	local roomEnv = (Layout :: any).mount({ Name = "PetBattlesTrade", Order = 11 })
	local H: any = (require(Screens.HUD) :: any).new(stage)
	local Pets: any = (require(Screens.PetsPanel) :: any).new(stage)
	local Index: any = (require(Screens.IndexPanel) :: any).new(stage)
	local Shop: any = (require(Screens.ShopPanel) :: any).new(stage)
	local Inventory: any = (require(Client.UI.InventoryPanel) :: any).Mount(stage)
	local Lobby: any = (require(Screens.TradeLobby) :: any).new(stage)
	local Room: any = (require(Screens.TradeRoom) :: any).new(roomEnv.Stage)
	local Settings: any = (require(Screens.SettingsPanel) :: any).new(stage)
	-- Pop-ups and notices own a gui above every other screen, with their own dim over the whole viewport.
	local popupEnv = (Layout :: any).mount({ Canvas = Vector2.new(1920, 1080), Name = "PetBattlesPopups", Order = 55 })
	local Popups: any = (require(Screens.Popups) :: any).new(popupEnv.Stage, popupEnv.Dim)
	local Notices: any = (require(Screens.Notices) :: any).new(popupEnv.Stage)
	local SpawnBanner: any = (require(Screens.SpawnBanner) :: any).new(popupEnv.Stage)
	local spawnRoom = 0 -- height the spawn message takes: the notices move below it
	local Manager: any = UIManager.new({
		Dim = env.Dim,
		Hud = H,
		Screens = {
			pets = Pets,
			index = Index,
			shop = Shop,
			inventory = Inventory,
			trade = Lobby,
			traderoom = Room,
			settings = Settings,
		},
	})
	Manager.ShouldShowHud = function()
		return player:GetAttribute("InBattle") ~= true
	end
	-- PvP: the window belongs to Versus. The HUD's PvP button, the lobby's portal and the prompts all open it by name.
	local PvpMenu: any = (require(script.Parent.Parent.Versus.Menu) :: any).new(stage)
	PvpMenu.CloseRequested:Connect(function()
		Manager:Close()
	end)
	Manager.Screens.pvp = PvpMenu
	local pvpButton = stage:FindFirstChild("TopPvp", true)
	if pvpButton then
		pvpButton:WaitForChild("Hit").Activated:Connect(function()
			player:SetAttribute("OpenMenu", "pvp")
		end)
	end
	local function fitEdges()
		local pinned = not (Layout :: any).isMobile()
		H:SetOverscan(env.OverX, env.OverY, pinned)
		Settings:Dock(H:SettingsCorner())
		SpawnBanner:Dock(H:BaseBottom() + NOTICE_GAP)
		Notices:Dock(H:BaseBottom() + NOTICE_GAP + spawnRoom)
	end
	SpawnBanner.Resized = function(height: number)
		spawnRoom = height
		fitEdges()
	end
	env.OnFit = fitEdges
	fitEdges()
	local actions = HudActions.New()

	local function notify(text: string, tone: string)
		Notices:Push(text, tone)
	end
	-- Never over a running battle or its match results, nor over the starter choice.
	local playerGui = player:WaitForChild("PlayerGui")
	local battleEndedAt = 0
	local function screenVisible(guiName: string, childName: string): boolean
		local gui = playerGui:FindFirstChild(guiName)
		local child = gui and gui:FindFirstChild(childName, true)
		return child ~= nil and (child :: any).Visible == true
	end
	player:GetAttributeChangedSignal("InBattle"):Connect(function()
		battleEndedAt = os.clock()
	end)
	local function noticesHeld(): boolean
		if player:GetAttribute("InBattle") == true then
			return true
		end
		-- The battle presentation outlives the attribute by a moment.
		return os.clock() - battleEndedAt < 1.5
			or screenVisible("BattleDesign", "Battle")
			or screenVisible("BattleDesign", "BattleSummary")
			or screenVisible("StarterChoiceDesign", "StarterPick")
	end
	Popups.Held, Notices.Held, SpawnBanner.Held = noticesHeld, noticesHeld, noticesHeld

	------------------------------------------------------------------ live HUD
	local lastCash: number? = nil
	local function live()
		local level = player:GetAttribute("PlayerLevel")
		local ratio, text =
			HudState.Progress(level, player:GetAttribute("PlayerXp"), player:GetAttribute("PlayerXpToNext"))
		if typeof(level) == "number" then
			H:SetPlayerLevel(level, ratio, text)
			H:SetLocks(level, {
				trade = Config.Progression.unlocks.Trade,
			})
		else
			H.LvNum.Text = "—"
			H.XpText.Text = text
			H.XpBar:SetPct(0)
		end
		local cash = player:GetAttribute("Cash")
		if typeof(cash) == "number" then
			if cash ~= lastCash then
				H:SetCash(cash, lastCash ~= nil and cash > lastCash)
				lastCash = cash
			end
		else
			H.CashLabel.Text = "$—"
		end
		local rate = player:GetAttribute("IncomePerSecond")
		local boost = player:GetAttribute("CashBoost") -- 2x Cash potion and VIP (BoostService)
		H:SetRate(if typeof(rate) == "number" then rate * (if typeof(boost) == "number" then boost else 1) else nil)
		local friend = player:GetAttribute("FriendBoostPercent")
		H:SetFriendBoost(if typeof(friend) == "number" then friend else nil)
		local plus = player:GetAttribute("PlusBoostPercent")
		H:SetPlusBoost(if typeof(plus) == "number" then plus else nil)
	end
	for _, name in
		{
			"PlayerLevel",
			"PlayerXp",
			"PlayerXpToNext",
			"Cash",
			"IncomePerSecond",
			"CashBoost",
			"FriendBoostPercent",
			"PlusBoostPercent",
		}
	do
		player:GetAttributeChangedSignal(name):Connect(live)
	end

	---------------------------------------------------------------------- Pets
	local petsKey, petsCtlKey = "", ""
	local petsAnimate = true
	local pendingTeam: any = nil
	local feedback: string? = nil
	local sale: any = nil
	local saleVersion = 0

	local function nextGain(pet: any): string?
		if pet.level >= Config.Progression.pet.maxLevel then
			return nil
		end
		local ok, now, later = pcall(function()
			return BattleMath.Stats(pet.speciesId, pet.level), BattleMath.Stats(pet.speciesId, pet.level + 1)
		end)
		if not ok then
			return nil
		end
		return `+{later.hp - now.hp} HP · +{later.attack - now.attack} Power`
	end
	local function petStats(pet: any, species: any): { any }
		local origin = pet.origin
		local battle = Config.Battle.species[pet.speciesId]
		return {
			{ k = "Species", v = shortName(species.displayName) },
			{ k = "Type", v = if battle and battle.type then tostring(battle.type) else "—" },
			{ k = "HP", v = `{pet.hp} / {pet.maxHp}` },
			{ k = "Power", v = tostring(pet.attack) },
			{ k = "Origin biome", v = species.biome or "—" },
			{ k = "Cash/s", v = `${Format.Short(pet.cashPerSecond)}` },
			{ k = "Original owner", v = if origin then origin.ownerName else "Unknown" },
			{ k = "Caught", v = if origin then origin.place else "Before records" },
		}
	end
	local function refreshPets()
		if Manager.Current ~= "pets" then
			return
		end
		local data = TabletData.Get()
		if Manager.Current ~= "pets" or not data then
			return
		end
		local snapshot, busy = actions.Read()
		local inBattle = player:GetAttribute("InBattle") == true
		if pendingTeam then
			local still
			for _, pet in data.pets do
				if pet.id == pendingTeam.id then
					still = pet
				end
			end
			if not still or still.state ~= pendingTeam.state then
				pendingTeam = nil
			elseif os.clock() - pendingTeam.at > 5 then
				pendingTeam = nil
				notify("Could not confirm team change. Try again.", "warning")
			end
		end
		local canSell = actions.Ready("quoteSell") and not pendingTeam and not inBattle
		local reason = feedback
			or if snapshot
					and snapshot.capabilities
					and snapshot.capabilities.quoteSell == true
				then nil
				else "Selling is unavailable now"
		local petLimit = player:GetAttribute("PetLimit") -- 50, more with VIP (BoostService)
		local list, key, ctl = {}, { tostring(petLimit) }, { tostring(canSell), tostring(reason) }
		local ordered = table.clone(data.pets)
		table.sort(ordered, function(a, b)
			return a.id < b.id
		end)
		for _, pet in ordered do
			local species = Config.Species[pet.speciesId]
			if species then
				local presentation = PetPresentation.View(pet.speciesId, pet.level, pet.state)
				local starter = presentation.starter
				local eligible = pet.state == "InBase" or pet.state == "Following" or pet.state == "Inventory"
				local teamText = if pendingTeam and pendingTeam.id == pet.id
					then "Waiting…"
					elseif not eligible or busy or inBattle then "Unavailable"
					else nil
				table.insert(list, {
					id = pet.id,
					speciesId = pet.speciesId,
					stage = presentation.stage,
					ageBand = presentation.ageBand,
					rarityColor = presentation.rarity.base,
					rarityText = presentation.rarity.name, -- no age on the card (Chefe 2026-12-10)
					rarityOrder = (Config.Rarities[presentation.rarityId] or {}).order or 0,
					caughtAt = pet.caughtAt or 0,
					name = species.displayName,
					short = shortName(species.displayName),
					rarity = presentation.rarityId,
					starter = starter,
					lv = pet.level,
					isEq = pet.state == "Following",
					xp = math.floor(pet.xp),
					xpNeed = math.max(1, math.floor(pet.xpToNext)),
					nextGain = nextGain(pet),
					stats = petStats(pet, species),
					moves = pet.moves,
					teamText = teamText,
					canSell = canSell,
					reason = reason,
				})
				table.insert(key, `{pet.id}:{pet.level}:{pet.state}:{pet.stage}`)
				table.insert(ctl, `{pet.xp}:{teamText}`)
			end
		end
		local nextKey, nextCtl = table.concat(key, ";"), table.concat(ctl, ";")
		if nextKey ~= petsKey then
			petsKey, petsCtlKey = nextKey, nextCtl
			Pets:SetPets(
				list,
				Config.Gameplay.team.maxEquipped,
				if typeof(petLimit) == "number" then petLimit else 0,
				petsAnimate
			)
			petsAnimate = false
		elseif nextCtl ~= petsCtlKey and Pets.Selected then
			petsCtlKey = nextCtl
			Pets._list = list
			Pets:Select(Pets.Selected)
		end
	end
	player:GetAttributeChangedSignal("PetLimit"):Connect(refreshPets)
	local function refreshSale()
		if not sale then
			return
		end
		local _, busy, status = actions.Read()
		local quote = sale.quote
		local valid = ActionState.ValidQuote(quote, sale.id, Workspace:GetServerTimeNow())
		local sending = busy ~= nil and busy.kind == "sellPet"
		local kind = if valid then "sellPet" else "quoteSell"
		Pets:SetSale({
			value = if valid then `+${Format.Commas(quote.totalCash)}` else "…",
			breakdown = if sale.message and sale.message ~= ""
				then sale.message
				elseif quote and not valid then ActionState.Message("QUOTE_EXPIRED")
				elseif quote then `Rarity ${Format.Commas(quote.rarityBase)} + level bonus ${Format.Commas(quote.levelBonus)}`
				elseif status ~= "Ready" then actions.ErrorText()
				else "Checking the price with the server…",
			caution = if sending
				then "Closing this does not cancel a sale already sent."
				else "This can't be undone.",
			confirmText = if busy then "Waiting…" elseif valid then "Sell" else "Check price",
			canConfirm = not pendingTeam and actions.Ready(kind),
			cancelText = if sending then "Close" else "Cancel",
		})
	end
	local function requestQuote()
		if not sale or pendingTeam then
			return
		end
		local context, version = sale, saleVersion
		context.quote, context.message = nil, ""
		actions.Request("quoteSell", { petId = context.id }, function(result: any)
			if sale ~= context or saleVersion ~= version then
				return
			end
			if result.phase == "Quoted" then
				context.quote = result.quote
			else
				context.message = ActionState.Message(result.reasonCode)
			end
			refreshSale()
		end)
		refreshSale()
	end
	local function dismissSale()
		saleVersion += 1
		sale = nil
	end
	Pets.EquipToggle:Connect(function(id: string)
		local data = TabletData.Get()
		local target
		for _, pet in (data and data.pets or {}) :: any do
			if pet.id == id then
				target = pet
			end
		end
		local _, busy = actions.Read()
		if not target or pendingTeam or busy or sale or player:GetAttribute("InBattle") == true then
			return
		end
		if target.state ~= "InBase" and target.state ~= "Following" and target.state ~= "Inventory" then
			return
		end
		pendingTeam = { id = target.id, state = target.state, at = os.clock() }
		Remotes.Get("SetEquipped"):FireServer(target.id, target.state ~= "Following")
		TabletData.Invalidate()
		task.spawn(refreshPets)
	end)
	Pets.SellRequested:Connect(function(id: string)
		local pet
		for _, entry in Pets._list do
			if entry.id == id then
				pet = entry
			end
		end
		if not pet or pendingTeam then
			return
		end
		saleVersion += 1
		sale = { id = pet.id, name = pet.name, level = pet.lv }
		requestQuote()
	end)
	Pets.SellCancelled:Connect(dismissSale)
	Pets.SellConfirmed:Connect(function()
		if not sale or pendingTeam then
			return
		end
		local context, version = sale, saleVersion
		if not ActionState.ValidQuote(context.quote, context.id, Workspace:GetServerTimeNow()) then
			requestQuote()
			return
		end
		local quote = context.quote
		actions.Request("sellPet", { petId = context.id, quoteId = quote.quoteId }, function(result: any)
			if result.phase == "Committed" then
				TabletData.Invalidate()
				notify(`Sold {context.name} for ${Format.Commas(quote.totalCash)} Cash.`, "success")
				if sale == context and saleVersion == version then
					dismissSale()
					Pets:CloseSale()
				end
			elseif sale == context and saleVersion == version then
				-- Every refusal requires a fresh quote and a new explicit confirmation.
				context.message = ActionState.Message(result.reasonCode)
				context.quote = nil
				refreshSale()
			end
			task.spawn(refreshPets)
		end)
		refreshSale()
	end)

	--------------------------------------------------------------------- Index
	local indexKey = ""
	local function refreshIndex()
		if Manager.Current ~= "index" then
			return
		end
		local data = TabletData.Get()
		if Manager.Current ~= "index" or not data then
			return
		end
		local ids = {}
		for id, species in Config.Species do
			if species.starter == true and id ~= data.starterSpeciesId then
				continue
			end
			if species.eventOnly then
				continue -- event pets are not in the Index (owner, 2026-12-24)
			end
			table.insert(ids, id)
		end
		table.sort(ids, function(a, b)
			local sa, sb = Config.Species[a], Config.Species[b]
			local oa = Config.Rarities[sa.rarity].order
			local ob = Config.Rarities[sb.rarity].order
			local ga = GROUP_ORDER[sa.biome or (if sa.eventOnly then "Event" else "Neutral")] or 9
			local gb = GROUP_ORDER[sb.biome or (if sb.eventOnly then "Event" else "Neutral")] or 9
			-- Chefe 2026-12-10: rarity first, lowest to highest; biome only breaks ties.
			if oa ~= ob then
				return oa < ob
			end
			if ga ~= gb then
				return ga < gb
			end
			return a < b
		end)
		local entries, parts = {}, {}
		for _, id in ids do
			local species = Config.Species[id]
			local entry = data.index[id]
			local caught = entry ~= nil and (entry.caught or 0) > 0
			local seen = entry ~= nil and entry.seen == true
			-- Chefe 2026-12-10: only a caught pet is unlocked; seen ones stay "???".
			local state = if caught then "c" else "u"
			local _ = seen
			table.insert(entries, {
				speciesId = id,
				name = shortName(species.displayName),
				group = species.biome or (if species.eventOnly then "Event" else "Neutral"),
				rarity = if species.rarity == "Starter" then "Neutral" else species.rarity,
				state = state,
			})
			table.insert(parts, `{id}:{state}`)
		end
		local key = table.concat(parts, ";")
		if key ~= indexKey then
			indexKey = key
			Index:SetEntries(entries)
		end
	end

	---------------------------------------------------------------------- Shop
	local shopKey = ""
	-- the server's running luck level (1 = none); the Store sells the next one up
	local function luckLevel(): number
		local ends = workspace:GetAttribute(Config.Luck.attribute)
		local lvl = workspace:GetAttribute(Config.Luck.levelAttribute)
		if typeof(ends) ~= "number" or typeof(lvl) ~= "number" or ends <= workspace:GetServerTimeNow() then
			return 1
		end
		return lvl
	end
	-- the Daily Bundle's state, so the card is rebuilt when it changes (new day, bought)
	local function bundleKey(snapshot: any): string
		for _, slot in snapshot.slots do
			if slot.id == "DailyBundle" and type(slot.bundle) == "table" then
				return `{slot.bundle.day}/{slot.bundle.bought}/{slot.enabled}`
			end
		end
		return "-"
	end
	-- VIP, potions and Starter Pack: rebuilt when one is bought, used or owned
	local function robuxKey(snapshot: any): string
		local parts = {}
		for _, slot in snapshot.slots do
			if slot.category == "Potions" or slot.category == "Passes" or slot.id == Config.RobuxShop.starter.id then
				table.insert(parts, `{slot.id}{slot.owned}{slot.bought}{slot.enabled}`)
			end
		end
		return table.concat(parts, ",")
	end
	local function addRobuxProducts(snapshot: any, products: { any })
		local shop = Config.RobuxShop
		local byId = {}
		for _, slot in snapshot.slots do
			byId[slot.id] = slot
		end
		if byId[shop.starter.id] then
			table.insert(products, {
				id = shop.starter.id, name = shop.starter.name, group = "starter", robux = shop.starter.robux, was = shop.starter.was,
				speciesId = shop.starter.speciesId, capsules = shop.starter.capsules,
				potionIcon = shop.Icon(shop.PotionById(shop.starter.potion) :: any), enabled = byId[shop.starter.id].enabled,
			})
		end
		local vip = byId[shop.vip.id]
		if vip then
			table.insert(products, {
				id = shop.vip.id, name = shop.vip.name, group = "vip", robux = shop.vip.robux, bought = vip.bought, enabled = vip.enabled,
				image = if shop.vip.icon ~= "" then shop.vip.icon else require(ReplicatedStorage.Shared.Config.HudImages).star,
				sub = "+10% Cash on everything", desc = "Gold name in chat.",
			})
		end
		for _, kind in shop.kinds do
			local items = {}
			for _, potion in shop.potions do
				local slot = byId[potion.id]
				if potion.kind == kind.id and slot then
					table.insert(items, {
						id = potion.id, label = potion.label, minutes = potion.minutes, lifetime = potion.minutes == nil, robux = potion.robux,
						icon = shop.Icon(potion), owned = slot.owned or 0, bought = slot.bought, enabled = slot.enabled,
					})
				end
			end
			if #items > 0 then
				table.insert(products, {
					id = kind.id, name = kind.name, desc = kind.desc, group = "potions", items = items,
					c1 = Theme.hex(kind.c1), c2 = Theme.hex(kind.c2),
				})
			end
		end
	end
	local function refreshShop()
		if Manager.Current ~= "shop" then return end
		local state = StoreController.GetState()
		local snapshot = state and state.snapshot
		local legacy, pending = actions.Read()
		local capsule = legacy and legacy.capsule
		local canBuy = snapshot and snapshot.section == "ItemShop" and capsule and capsule.canBuy and actions.Ready("buyCapsule")
		local key = if snapshot then `{state.section}|{snapshot.slots[1].owned}|{snapshot.slots[1].price}|{capsule and capsule.stock}|{capsule and capsule.reasonCode}|{canBuy}|{pending}|{luckLevel()}|{bundleKey(snapshot)}|{robuxKey(snapshot)}` else "loading"
		if key == shopKey then return end
		shopKey = key
		local products = {}
		for _, slot in (if snapshot then snapshot.slots else {}) do
			if slot.id == "DailyBundle" then
				if type(slot.bundle) == "table" then
					table.insert(products, { id = slot.id, name = slot.name, group = "bundle", bundle = slot.bundle, enabled = slot.enabled == true })
				end
				continue
			end
			if slot.category == "Potions" or slot.category == "Passes" or slot.id == Config.RobuxShop.starter.id then
				continue -- addRobuxProducts, below
			end
			if slot.id == "PetCapsule" then
				continue -- not sold here any more (owner, 2026-12-23); the server's slot and price stay
			end
			local isCapsule = slot.id == "PetCapsule"
			local potion = Config.Luck.PotionById(slot.id)
			if potion then
				table.insert(products, {
					id = potion.id, name = potion.name,
					sub = `x{potion.level} luck for the whole server`,
					price = `R$ {potion.robux}`,
					c1 = Theme.hex("6EE07A"), c2 = Theme.hex("2FA84F"),
					icon = "research", -- the pack's purple potion flask
					desc = `Rare+ pets spawn x{potion.level} more often for everyone here, {Config.Luck.minutes} min.`,
					owned = "",
					buyLabel = `Buy · R$ {potion.robux}`,
					note = "",
					enabled = true, placeholder = false,
					group = "luck", robux = potion.robux, level = potion.level, minutes = Config.Luck.minutes,
					current = luckLevel(),
					colors = Config.Luck.ColorsFor(luckLevel()),
				})
				continue
			end
			table.insert(products, {
				id = slot.id, name = slot.name,
				sub = if isCapsule then `You have {if capsule then capsule.stock else slot.owned}` else "Coming soon",
				price = if isCapsule then `${slot.price}` else "Coming soon",
				c1 = Theme.hex("5CB8FF"), c2 = Theme.hex("2F86E8"),
				icon = if isCapsule then "petCapsuleDefault" else nil,
				desc = if isCapsule then "Throw it in battle to catch a wild pet." else "Coming soon",
				owned = if isCapsule then `You have {if capsule then capsule.stock else slot.owned}` else "",
				buyLabel = if isCapsule and canBuy then `Buy 1 · ${slot.price}` else "Unavailable",
				note = if isCapsule and not canBuy then ActionState.Message((capsule and capsule.reasonCode) or slot.reasonCode or "UNAVAILABLE") else "",
				enabled = isCapsule and canBuy == true, placeholder = not isCapsule,
			})
		end
		if snapshot then
			addRobuxProducts(snapshot, products)
		end
		Shop:SetProducts(products)
	end
	Shop:SetLegacyContentVisible(false)
	-- Codes: the server checks and pays (CodeService); here only the answer is shown
	Shop.RedeemRequested:Connect(function(code: string)
		Shop:SetCodeState("checking")
		task.spawn(function()
			local ok, state, reward = pcall(function()
				return Remotes.GetFunction("RedeemCode"):InvokeServer(code)
			end)
			Shop:SetCodeState(if ok then state else "busy", reward)
			if ok and state == "ok" then
				StoreController.Refresh()
				local daily = ReplicatedStorage:FindFirstChild("DailyRewards")
				if daily then
					daily.Remotes.Request:FireServer("state") -- the code may have given wheel spins
				end
			end
		end)
	end)
	-- Daily Bundle: the card asks for a refresh when the day turns; a finished purchase is re-read
	-- a few times while the server confirms the save
	Shop.RefreshRequested:Connect(function()
		StoreController.Refresh()
	end)
	game:GetService("MarketplaceService").PromptProductPurchaseFinished:Connect(function(userId, productId, purchased)
		if purchased and userId == player.UserId and (Config.DailyBundle.IsProduct(productId) or Config.RobuxShop.ForProduct(productId)) then
			for _, delay in { 2, 6, 15, 30 } do
				task.delay(delay, StoreController.Refresh)
			end
		end
	end)
	-- potion counts, boosts and passes are attributes the server sets: an open Store follows them
	local storeRefresh = false
	player.AttributeChanged:Connect(function(name: string)
		if (name ~= "VIP" and string.sub(name, 1, 7) ~= "Potion_" and string.sub(name, 1, 6) ~= "Boost_") or storeRefresh then
			return
		end
		storeRefresh = true
		task.delay(0.3, function()
			storeRefresh = false
			if Manager.Current == "shop" then
				StoreController.Refresh()
			end
		end)
	end)
	Shop.BuyRequested:Connect(function(id: string)
		-- Roblox's own prompts; everything is granted by the server
		local shop = Config.RobuxShop
		local sold: any = if id == shop.vip.id then shop.vip elseif id == shop.starter.id then shop.starter else shop.PotionById(id)
		if sold then
			local market = game:GetService("MarketplaceService")
			if (sold.passId or 0) ~= 0 then
				market:PromptGamePassPurchase(player, sold.passId)
			elseif (sold.productId or 0) ~= 0 then
				market:PromptProductPurchase(player, sold.productId)
			end
			return
		end
		if id == "DailyBundle" then
			local state = StoreController.GetState()
			for _, slot in (if state and state.snapshot then state.snapshot.slots else {}) do
				local b = slot.bundle
				if slot.id == "DailyBundle" and slot.enabled == true and type(b) == "table" and b.productId ~= 0 then
					-- Roblox's own prompt; the bundle is granted by the server's ProcessReceipt
					game:GetService("MarketplaceService"):PromptProductPurchase(player, b.productId)
				end
			end
			return
		end
		local potion = Config.Luck.PotionById(id)
		if potion then
			-- Roblox's own prompt; luck is granted by the server's ProcessReceipt
			game:GetService("MarketplaceService"):PromptProductPurchase(player, potion.productId)
			return
		end
		local snapshot = actions.Read()
		local capsule = snapshot and snapshot.capsule
		if
			id ~= "PetCapsule"
			or not capsule
			or capsule.canBuy ~= true
			or type(capsule.priceVersion) ~= "string"
		then
			return
		end
		actions.Request(
			"buyCapsule",
			{ quantity = 1, priceVersion = capsule.priceVersion },
			function(result: any)
				if result.phase == "Committed" then
					notify("+1 Pet Capsule", "success")
				else
					notify(ActionState.Message(result.reasonCode), "warning")
				end
				-- Cash and stock always come from the next authoritative snapshot.
				actions.Refresh(true)
				StoreController.Refresh()
			end
		)
		refreshShop()
	end)

	--------------------------------------------------------------------- Trade
	local tradeState: any = nil
	local waiting: { [number]: boolean } = {}
	local lobbyKey = ""
	local function refreshLobby()
		if Manager.Current ~= "trade" then
			return
		end
		local list, parts = {}, {}
		local others = Players:GetPlayers()
		table.sort(others, function(a, b)
			return a.UserId < b.UserId
		end)
		for _, other in others do
			if other ~= player then
				local rate = other:GetAttribute("IncomePerSecond")
				local colour = LOBBY_COLOURS[other.UserId % #LOBBY_COLOURS + 1]
				table.insert(list, {
					name = other.DisplayName,
					userId = other.UserId,
					rate = if typeof(rate) == "number" then rate else nil,
					color = Theme.hex(colour),
					waiting = waiting[other.UserId] == true,
				})
				table.insert(parts, `{other.UserId}:{rate}:{waiting[other.UserId]}`)
			end
		end
		local key = table.concat(parts, ";")
		if key ~= lobbyKey or #list == 0 then
			lobbyKey = key
			Lobby:SetPlayers(list)
		end
	end
	local function tradeAction(payload: { [string]: any })
		Remotes.Get("TradeAction"):FireServer(payload)
	end
	local function petEntry(pet: any): any
		local species = Config.Species[pet.speciesId]
		return { id = pet.id, name = shortName(species and species.displayName or "Pet"), lv = pet.level }
	end
	local function refreshRoom()
		local state = tradeState
		if not state or not state.active then
			return
		end
		local mine, offered = {}, {}
		for _, pet in state.mine do
			offered[pet.id] = true
			table.insert(mine, petEntry(pet))
		end
		local theirs = {}
		for _, pet in state.theirs do
			table.insert(theirs, petEntry(pet))
		end
		local myPets = {}
		local data = TabletData.Get()
		for _, pet in (data and data.pets or {}) :: any do
			if pet.state == "InBase" or offered[pet.id] then
				local entry = petEntry(pet)
				entry.inTrade = offered[pet.id] == true
				table.insert(myPets, entry)
			end
		end
		local note, noteColor = "Add pets, then press Ready.", Theme.Colors.Muted
		if state.note then
			note, noteColor = state.note, Theme.Colors.Gold
		elseif state.myConfirm and not state.theirConfirm then
			note = `Waiting for {state.partner} to confirm…`
		elseif state.myReady and state.theirReady then
			note, noteColor = "Both ready! Press Confirm.", Theme.Colors.Cash
		elseif state.myReady then
			note = `Waiting for {state.partner} to get ready…`
		end
		Room:SetState({
			partner = state.partner,
			mine = mine,
			theirs = theirs,
			myPets = myPets,
			ready = state.myReady,
			pReady = state.theirReady,
			conf = state.myConfirm,
			pConf = state.theirConfirm,
			note = note,
			noteColor = noteColor,
		})
		if not state.countdown then
			Room:HideCount()
		end
	end
	Remotes.Get("TradeUpdate").OnClientEvent:Connect(function(state: any)
		local started = state.active and not (tradeState and tradeState.active)
		tradeState = state
		if started then
			table.clear(waiting)
			TabletData.Invalidate()
			if player:GetAttribute("InBattle") ~= true then
				refreshRoom()
				Manager:Open("traderoom")
			end
		elseif state.active then
			refreshRoom()
		else
			TabletData.Invalidate()
			Room:HideCount()
			if Manager.Current == "traderoom" then
				Manager:Close()
			end
			if state.note then
				notify(state.note, "info")
			end
		end
		if state.active and state.countdown then
			task.spawn(function()
				local endsAt = os.clock() + state.countdown
				while tradeState == state and os.clock() < endsAt do
					Room:ShowCount(
						"Trading in…",
						tostring(math.ceil(endsAt - os.clock())),
						Theme.Colors.White
					)
					task.wait(1)
				end
			end)
		end
	end)
	Lobby.TradeRequested:Connect(function(userId: number)
		if player:GetAttribute("TradeUnlocked") ~= true then
			notify("Trading is not available yet.", "locked")
			return
		end
		Remotes.Get("TradeRequest"):FireServer(userId)
		waiting[userId] = true
		refreshLobby()
		task.delay(Config.Gameplay.trade.requestSeconds, function()
			if waiting[userId] then
				waiting[userId] = nil
				refreshLobby()
			end
		end)
	end)
	Lobby.TradeCancelled:Connect(function(userId: number)
		waiting[userId] = nil
		refreshLobby()
	end)
	Room.AddPet:Connect(function(id: string)
		tradeAction({ kind = "add", id = id })
	end)
	Room.RemovePet:Connect(function(id: string)
		tradeAction({ kind = "remove", id = id })
	end)
	Room.ReadyToggled:Connect(function()
		tradeAction({ kind = "ready" })
	end)
	Room.ConfirmPressed:Connect(function()
		tradeAction({ kind = "confirm" })
	end)
	Room.CancelPressed:Connect(function()
		if tradeState and tradeState.active then
			tradeAction({ kind = "cancel" })
		elseif Manager.Current == "traderoom" then
			Manager:Close()
		end
	end)
	Players.PlayerAdded:Connect(function()
		refreshLobby()
	end)
	Players.PlayerRemoving:Connect(function()
		task.defer(refreshLobby)
	end)

	------------------------------------------------------------------ Settings
	local music, sfx = Sfx.Group("Music"), Sfx.Group("SFX")
	local musicVolume = if music.Volume > 0 then music.Volume else 1
	local sfxVolume = if sfx.Volume > 0 then sfx.Volume else 1
	local VisualSettings = require(script.Parent.Parent.Visuals.VisualSettings) :: any
	local function refreshSettings()
		Settings:SetRows({
			{ key = "music", label = "Music", value = music.Volume > 0 },
			{ key = "sfx", label = "Sound Effects", value = sfx.Volume > 0 },
			{ key = "showPets", label = "Show Pets", value = PetVisibility.IsShown() },
			{
				key = "hidePetsFromOthers",
				label = "Hide Pets From Others",
				value = PetVisibility.IsHiddenFromOthers(),
			},
			{
				key = "shortIntro",
				label = "Short battle intro",
				value = (BattleSettings :: any).shortIntro == true,
			},
			{ key = "cameraShake", label = "Camera shake", value = (BattleSettings :: any).cameraShake == true },
			{ key = "petAuras", label = "Pet Auras", value = VisualSettings.AurasOn() },
			{
				key = "graphicsQuality",
				label = "Graphics Quality",
				value = VisualSettings.Quality(),
				options = VisualSettings.Levels,
			},
		})
	end
	refreshSettings()
	local stopPetSettings = PetVisibility.OnChanged(refreshSettings)
	Settings.Root.Destroying:Connect(stopPetSettings)
	Settings.Opened:Connect(refreshSettings)
	Settings.Changed:Connect(function(key: string, value: any)
		if key == "tutorial" then
			local folder = ReplicatedStorage:FindFirstChild("Tutorial")
			local replay = folder and folder:FindFirstChild("Replay")
			if replay and replay:IsA("BindableEvent") then
				Settings.CloseRequested:Fire()
				replay:Fire()
			end
		elseif key == "showPets" then
			PetVisibility.SetShown(value)
		elseif key == "hidePetsFromOthers" then
			PetVisibility.SetHiddenFromOthers(value)
		elseif key == "petAuras" then
			VisualSettings.SetAuras(value)
		elseif key == "graphicsQuality" then
			VisualSettings.SetQuality(value)
		elseif key == "music" then
			music.Volume = if value then musicVolume else 0
		elseif key == "sfx" then
			sfx.Volume = if value then sfxVolume else 0
		else
			(BattleSettings :: any)[key] = value
		end
	end)

	------------------------------------------------------------- item inventory
	local inventoryRequest = 0
	local inventoryReadAt = -math.huge
	local function fetchInventory(category: string, quiet: boolean?)
		if not Inventory or not InventoryContract.IsCategory(category) then
			return
		end
		inventoryRequest += 1
		local requestId = inventoryRequest
		if not quiet then
			Inventory:SetView(nil) -- loading; a throttled/unready response is never an empty inventory
		end
		task.spawn(function()
			while requestId == inventoryRequest and Manager.Current == "inventory" do
				local waitFor = 0.3 - (os.clock() - inventoryReadAt)
				if waitFor > 0 then
					task.wait(waitFor)
				end
				if requestId ~= inventoryRequest or Manager.Current ~= "inventory" then
					return
				end
				inventoryReadAt = os.clock()
				local ok, view = pcall(function()
					return Remotes.GetFunction("GetInventory"):InvokeServer(category)
				end)
				if requestId ~= inventoryRequest or Manager.Current ~= "inventory" or Inventory.Category ~= category then
					return -- late response from an old tab or a closed/reopened panel
				end
				if ok and typeof(view) == "table" and view.schemaVersion == 1
					and view.category == category and typeof(view.entries) == "table" then
					Inventory:SetView(view)
					return
				end
				task.wait(0.4)
			end
		end)
	end
	if Inventory then
		Inventory.Opened:Connect(function()
			fetchInventory(Inventory.Category)
		end)
		Inventory.TabRequested:Connect(fetchInventory)
		if Inventory.EquipTitle then
			Inventory.EquipTitle:Connect(function(titleId: string)
				Remotes.Get("EquipTitle"):FireServer(titleId)
				task.delay(0.35, function()
					fetchInventory(Inventory.Category) -- repaint "Wearing"
				end)
			end)
		end
		Inventory.UsePotion:Connect(function(potionId: string)
			Remotes.Get("UsePotion"):FireServer(potionId) -- the server answers with a notice and the new count
		end)
		Manager.Closed:Connect(function(name: string)
			if name == "inventory" then
				inventoryRequest += 1
			end
		end)
		-- (2026-12-18) Capsule counts changed on the server (shop purchase, NPC gift, reward, a throw):
		-- InventoryService mirrors them to Capsule_<id> attributes; repaint the open inventory in place.
		local capsuleRefresh = false
		player.AttributeChanged:Connect(function(attribute: string)
			if (string.sub(attribute, 1, 8) ~= "Capsule_" and string.sub(attribute, 1, 7) ~= "Potion_") or capsuleRefresh then
				return
			end
			capsuleRefresh = true
			task.delay(0.1, function() -- one fetch for a burst of attribute changes
				capsuleRefresh = false
				if Manager.Current == "inventory" then
					fetchInventory(Inventory.Category, true)
				end
			end)
		end)
	end

	---------------------------------------------------------------- navigation
	local function refreshCurrent()
		local current = Manager.Current
		if current == "pets" then
			task.spawn(refreshPets)
			refreshSale()
		elseif current == "index" then
			task.spawn(refreshIndex)
		elseif current == "shop" then
			refreshShop()
		elseif current == "trade" then
			refreshLobby()
		elseif current == "traderoom" then
			task.spawn(refreshRoom)
		end
	end
	local function open(name: string)
		if player:GetAttribute("InBattle") == true or GuiService.MenuIsOpen then
			return
		end
		local required = if name == "trade" then Config.Progression.unlocks.Trade
			else nil
		if required then
			local level = player:GetAttribute("PlayerLevel")
			if typeof(level) ~= "number" or level < required then
				H:ShakeTile(name)
				notify(
					if typeof(level) == "number"
						then `Reach Player Lv {required} to unlock`
						else "Loading your progress…",
					"locked"
				)
				return
			end
		end
		if name == "trade" and tradeState and tradeState.active then
			name = "traderoom"
		end
		Manager:Open(name)
	end
	Manager.Opened:Connect(function(name: string)
		player:SetAttribute("MenuOpen", true)
		TabletData.Invalidate()
		if name == "pets" then
			petsKey, petsAnimate = "", true
			feedback = nil
			actions.Refresh(true)
		elseif name == "index" then
			indexKey = ""
			Index._animate = true
		elseif name == "shop" then
			shopKey = ""
			Shop._animate = true
			Shop._scroll.CanvasPosition = Vector2.zero
			actions.Refresh(true)
		elseif name == "trade" then
			lobbyKey = ""
			Lobby._animate = true
		end
		refreshCurrent()
	end)
	Manager.Closed:Connect(function()
		player:SetAttribute("MenuOpen", false)
		dismissSale()
	end)
	H.Pets:Connect(function()
		open("pets")
	end)
	-- Another screen of this client asks for a menu by name (the Krampus party panel: "pets").
	player:GetAttributeChangedSignal("OpenMenu"):Connect(function()
		local name = player:GetAttribute("OpenMenu")
		if name then
			player:SetAttribute("OpenMenu", nil)
			open(name)
		end
	end)
	H.Inventory:Connect(function()
		if Inventory then
			open("inventory")
		else
			notify("Inventory is unavailable right now.", "info")
		end
	end)
	H.Index:Connect(function()
		open("index")
	end)
	H.Trade:Connect(function()
		open("trade")
	end)
	H.Shop:Connect(function()
		StoreController.Open("ItemShop")
	end)
	Manager.Closed:Connect(function(name)
		if name == "shop" then
			StoreController.Close()
		end
	end)
	Manager.Opened:Connect(function(name)
		if name ~= "shop" then
			StoreController.Close()
		end
	end)
	StoreController.Observe(function(state)
		if state and state.visible then
			if Manager.Current ~= "shop" then
				open("shop")
			end
			refreshShop()
		end
	end)
	-- the luck card follows the server's level live (x2 -> sells x4, and back when it runs out)
	local luckSeen = luckLevel()
	workspace:GetAttributeChangedSignal(Config.Luck.levelAttribute):Connect(refreshShop)
	workspace:GetAttributeChangedSignal(Config.Luck.attribute):Connect(refreshShop)
	task.spawn(function()
		while true do
			task.wait(1)
			local now = luckLevel()
			if now ~= luckSeen then
				luckSeen = now
				refreshShop() -- the boost ran out
			end
		end
	end)
	H.Settings:Connect(function()
		open("settings")
	end)
	H.Base:Connect(function()
		notify("Base travel is not available from this button yet.", "info")
	end)
	-- Sample updates (demo = true) are for Studio only: a real server never shows invented news.
	-- A mistake in the news must not take the rest of the HUD down with it.
	local newsOk, newsProblem = pcall(function()
		local updates = {}
		for _, update in require(ReplicatedStorage.Shared.Config.Updates) :: any do
			if not update.demo or game:GetService("RunService"):IsStudio() then
				table.insert(updates, update)
			end
		end
		if #updates > 0 then
			local News: any = (require(Screens.NewsPanel) :: any).new(stage, updates)
			News.CloseRequested:Connect(function()
				Manager:Close()
			end)
			Manager.Screens.news = News
		end
	end)
	if not newsOk then
		warn(`[DesignHud] News is not available: {newsProblem}`)
	end
	H.News:Connect(function()
		if Manager.Screens.news then
			open("news")
		else
			notify("No news right now.", "info")
		end
	end)

	---------------------------------------------------------------------- admin
	-- Only presentation: AdminService checks the UserId on every call.
	local adminReady = false
	local function mountAdmin()
		if adminReady or player:GetAttribute("IsAdmin") ~= true then
			return
		end
		adminReady = true
		local Admin: any = (require(Screens.AdminPanel) :: any).new(stage)
		local Powers: any = require(script.Parent.AdminPowers)
		Manager.Screens.admin = Admin
		Admin.Show = function() -- AdminTesting opens this panel on its Testing tab
			open("admin")
		end
		Admin.CloseRequested:Connect(function()
			Manager:Close()
		end)
		H:AddAdmin():Connect(function()
			open("admin")
		end)
		fitEdges()
		local function showPowers()
			Admin:SetPower("Fly", Powers.Flying)
			Admin:SetPower("Noclip", Powers.Noclip)
		end
		Admin.Opened:Connect(showPowers)
		Admin.Power:Connect(function(name: string)
			if name == "Fly" then
				Powers.SetFly(not Powers.Flying)
			else
				Powers.SetNoclip(not Powers.Noclip)
			end
			showPowers()
		end)
		local busy = false
		Admin.Action:Connect(function(kind: string, target: number?, a: any, b: any)
			if busy then
				return
			end
			busy = true
			local silent = kind == "log" or kind == "codes" -- only reading a list
			if not silent then
				Admin:SetStatus("…")
			end
			local sent, ok, message, log, codes = pcall(function()
				return Remotes.GetFunction("AdminAction"):InvokeServer(kind, target, a, b)
			end)
			busy = false
			if not silent or not sent then
				Admin:SetStatus(if sent then message else "No answer from the server.", sent and ok)
			end
			if sent and log then
				Admin:SetLog(log)
			end
			if sent and codes then
				Admin:SetCodes(codes)
			end
		end)
	end
	player:GetAttributeChangedSignal("IsAdmin"):Connect(mountAdmin)
	mountAdmin()
	local function leavePanel()
		if Manager.Current == "traderoom" then
			tradeAction({ kind = "cancel" })
		end
		Manager:Close()
	end
	player:GetAttributeChangedSignal("InBattle"):Connect(function()
		if player:GetAttribute("InBattle") == true then
			leavePanel()
			H:SetShown(false)
		elseif not Manager.Current then
			H:SetShown(true)
		end
	end)
	-- A conversation takes the whole screen: an open panel would stay under it and keep the world blurred.
	player.PlayerGui.ChildAdded:Connect(function(gui)
		if gui.Name == "CinematicDialogue" then
			leavePanel()
		end
	end)
	ContextActionService:BindAction("DesignHudPets", function(_, state)
		if
			state ~= Enum.UserInputState.Begin
			or UserInputService:GetFocusedTextBox()
			or GuiService.MenuIsOpen
		then
			return Enum.ContextActionResult.Pass
		end
		open("pets")
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.T)
	--------------------------------------------------------- server broadcasts
	actions.Subscribe(function()
		if Manager.Current == "pets" then
			task.spawn(refreshPets)
			refreshSale()
		elseif Manager.Current == "shop" then
			refreshShop()
		end
	end)
	local confirmations = HudState.NewConfirmations()
	Remotes.Get("ProgressionChanged").OnClientEvent:Connect(function(snapshot: any)
		-- A save fires after every reward. It refreshes the screen; a pop-up per save would stop play.
		if HudState.AcceptConfirmation(confirmations, snapshot) then
			refreshCurrent()
		end
	end)
	Notifications.SetPresenter(function(notification: any)
		local action = notification.action
		-- Only these two take the screen; everything else is a line of text at the top.
		if action and action.kind == "trade" then
			Popups:Push("trade", {
				text = notification.text,
				duration = Config.Gameplay.trade.requestSeconds,
				onAction = function()
					Remotes.Get("TradeRespond"):FireServer(action.animalId)
				end,
			})
		elseif notification.spawn then
			SpawnBanner:Push(notification.spawn)
		else
			Notices:Push(notification.text, notification.icon, notification.kind)
		end
	end)

	-- World actions: ContextActions keeps every rule; the design's button only presents them.
	H.ActionPress:Connect(function(input: InputObject)
		ContextActions.Press(input)
	end)
	H.Action:Connect(function()
		ContextActions.Activate()
	end)
	H.ActionNext:Connect(function()
		ContextActions.Next()
	end)
	ContextActions.SetPresenter(function(_view: any)
		-- World interaction is always beside its target, never a lower HUD fallback.
		H:SetProximity(nil)
		H:SetActionNext(nil)
	end)

	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, true)
	end)
	-- The HTML's Boosts sit where Roblox's Jump button is: lift Jump clear of them on touch screens.
	local function liftJump(touchGui: Instance)
		local frame = touchGui:WaitForChild("TouchControlFrame", 10)
		if not frame then
			return
		end
		local function watch(jump: GuiObject)
			local lifted: UDim2? = nil
			local function apply()
				-- Roblox re-places Jump when the viewport changes; only that position is lifted again.
				if jump.Position ~= lifted then
					lifted = jump.Position + UDim2.fromOffset(0, -46)
					jump.Position = lifted :: UDim2
				end
			end
			jump:GetPropertyChangedSignal("Position"):Connect(apply)
			apply()
		end
		frame.ChildAdded:Connect(function(child)
			if child.Name == "JumpButton" and child:IsA("GuiObject") then
				watch(child)
			end
		end)
		local jump = frame:FindFirstChild("JumpButton")
		if jump and jump:IsA("GuiObject") then
			watch(jump)
		end
	end
	playerGui.ChildAdded:Connect(function(child)
		if child.Name == "TouchGui" then
			task.spawn(liftJump, child)
		end
	end)
	local existingTouch = playerGui:FindFirstChild("TouchGui")
	if existingTouch then
		task.spawn(liftJump, existingTouch)
	end
	if Config.Debug.enabled then
		-- Studio QA only: lets a playtest drive and inspect the live screens.
		DesignHud.QA = { Open = open, Manager = Manager, H = H, Pets = Pets, Shop = Shop, Index = Index, Lobby = Lobby, Settings = Settings, Popups = Popups, Notices = Notices }
	end
	live()
	H:SetShown(player:GetAttribute("InBattle") ~= true)
	task.spawn(function()
		while true do
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			H:SetSpeed(if humanoid then humanoid.WalkSpeed else nil)
			local current = Manager.Current
			if current == "pets" or current == "shop" or select(2, actions.Read()) then
				actions.Refresh()
			end
			if current ~= "traderoom" then
				refreshCurrent()
			end
			task.wait(1)
		end
	end)
end

return DesignHud
