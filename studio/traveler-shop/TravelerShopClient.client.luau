--!nonstrict
-- StarterPlayerScripts.TravelerShopClient (2026-12-15): the shared Traveler's Shop panel (game UI kit:
-- DesignUI.Core.Html). Any story NPC's server script opens it; locked capsules show which NPC
-- unlocks them. Moved here from FishermanClient (was the Fisherman's Shop, 2 cards -> 2x2 grid).
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local Folder = ReplicatedStorage:WaitForChild("TravelerShop")
local D = require(Folder:WaitForChild("ShopData"))
local RobuxShop = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("RobuxShop"))
local Remotes = Folder:WaitForChild("Remotes")
local OpenRemote = Remotes:WaitForChild("Open") :: RemoteEvent
local CloseRemote = Remotes:WaitForChild("Close") :: RemoteEvent
local BuyRemote = Remotes:WaitForChild("Buy") :: RemoteFunction

local Core = player:WaitForChild("PlayerScripts"):WaitForChild("Client"):WaitForChild("DesignUI"):WaitForChild("Core")
local Theme = require(Core.Theme)
local Html = require(Core.Html)
local Layout = require(Core.Layout)
local C, G = Theme.Colors, Theme.Grad
local INK2 = Html.INK2
local Icons = Html.Icons
local CANVAS = Vector2.new(1920, 1080)
local CARD_W, CARD_H, GAP = 496, 300, 20
-- grid grows with the stock: 2 columns up to 4 items, then 3 (2026-12-18: 6 items with the Ice Fisherman)
local COLS = if #D.Items > 4 then 3 else 2
local ROWS = math.max(1, math.ceil(#D.Items / COLS))
local W, H = 44 + COLS * CARD_W + (COLS - 1) * 24, 120 + 22 + CARD_H * ROWS + GAP * (ROWS - 1) + 64

local function sound(id: string, volume: number): Sound
	local s = Instance.new("Sound")
	s.SoundId, s.Volume = id, volume
	local group = SoundService:FindFirstChild("UI")
	if group and group:IsA("SoundGroup") then
		s.SoundGroup = group
	end
	s.Parent = SoundService
	return s
end
local openSound = sound("rbxassetid://9126283592", 0.3) -- Config.Sounds.open
local buySound = sound("rbxassetid://1840076509", 0.5) -- Config.Sounds.captured
local errorSound = sound("rbxassetid://9119717523", 0.35) -- Config.Sounds.click

local function money(n: number): string
	return "$" .. tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
end

local gui = Instance.new("ScreenGui")
gui.Name = "TravelerShopGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ScreenInsets = Enum.ScreenInsets.None
gui.DisplayOrder = 37
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")
local dim = Html.make("TextButton", gui, {
	Name = "Dim", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Visible = false,
})
local rootFrame = Html.make("Frame", gui, { Name = "Root", Size = UDim2.fromScale(1, 1) })
local stage = Html.make("Frame", rootFrame, {
	Name = "Stage", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(CANVAS.X, CANVAS.Y),
})
local stageScale = Html.make("UIScale", stage)
local holder = Html.make("Frame", stage, {
	Name = "ShopFit", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(W, H),
})
local holderScale = Html.make("UIScale", holder)
local function fit()
	local a = rootFrame.AbsoluteSize
	if a.X <= 0 or a.Y <= 0 then
		return
	end
	local s = math.min(a.X / CANVAS.X, a.Y / CANVAS.Y)
	stageScale.Scale = s
	local room = math.min((a.X / s - 40) / W, (a.Y / s - 40) / (H + 70))
	holderScale.Scale = math.clamp(room, 0.5, if Layout.isMobile() then 1.3 else 1)
end
rootFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()

local panel = Html.panel(holder, { name = "TravelerShop", x = 0, y = 0, w = W, h = H, grad = G.Gold, title = D.TITLE })
local closeButton = Html.closeX(panel.Header, { x = W - 12 - 92, y = 10 })
local body = panel.Body -- (W - 12) x (H - 120)
-- (2026-12-22, B11) Without this, a click on empty panel space reaches "Dim" behind it and closes the shop.
Html.make("TextButton", body.Parent, { Name = "Block", Text = "", AutoButtonColor = false, Selectable = false, Size = UDim2.fromScale(1, 1), ZIndex = 0 })

type Card = { owned: TextLabel, buy: any, lock: Frame, model: Model?, base: CFrame?, center: Vector3? }
local cards: { [string]: Card } = {}
local capsules = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Capsules")
local footY = 22 + CARD_H * ROWS + GAP * (ROWS - 1) + 12
local status = Html.label(body, { name = "Status", text = "", ts = 20, font = "Body", stroke = 4, x = 24, y = footY, w = W - 60, h = 36, ax = "Right", z = 5 })
local wallet = Html.label(body, { name = "Wallet", text = "", ts = 22, stroke = 5, x = 24, y = footY, w = 700, h = 36, ax = "Left", z = 5, rich = true })
local buyFor: (string, string?) -> () -- set below

for i, item in D.Items do
	local x = 24 + ((i - 1) % COLS) * (CARD_W + 24)
	local y = 22 + math.floor((i - 1) / COLS) * (CARD_H + GAP)
	local card = Html.box(body, { name = item.id, x = x, y = y, w = CARD_W, h = CARD_H, bg = "2E2F33", r = 12, b = 4, bc = INK2, z = 2 })
	local clip = Html.make("Frame", card, { Name = "Clip", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), ClipsDescendants = true, ZIndex = 2 })
	Html.studs(clip, 8).ImageTransparency = 0.7
	local well = Html.box(card, { name = "Preview", x = 16, y = 16, w = 160, h = 160, bg = "232428", r = 12, b = 3, bc = INK2, z = 3 })
	local vp = Html.make("ViewportFrame", well, {
		Name = "Viewport", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 4,
		Ambient = Color3.fromRGB(200, 200, 200), LightColor = Color3.new(1, 1, 1), LightDirection = Vector3.new(-1, -1.4, -1),
	})
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.Parent = vp
	vp.CurrentCamera = cam
	local source = capsules:FindFirstChild(item.id)
	local model: Model? = nil
	local base, center
	if source then
		model = source:Clone()
		for _, d in model:GetDescendants() do
			if d:IsA("BaseScript") then
				d:Destroy()
			elseif d:IsA("BasePart") then
				d.Anchored = true
			end
		end
		model.Parent = vp
		local cf, size = model:GetBoundingBox()
		center = cf.Position
		base = model:GetPivot()
		local radius = size.Magnitude / 2
		cam.CFrame = CFrame.lookAt(center + Vector3.new(0, radius * 0.45, radius * 3.6), center)
	end
	Html.label(card, { name = "Name", text = item.name, ts = 30, stroke = 7, x = 190, y = 16, w = 290, h = 40, ax = "Left", z = 5 })
	Html.label(card, { name = "Blurb", text = item.blurb, ts = 17, font = "Body", stroke = 3, color = C.Muted, x = 190, y = 58, w = 290, h = 64, ax = "Left", ay = "Top", wrap = true, z = 5 })
	Html.make("ImageLabel", card, { Name = "CashIcon", Image = Icons.cash or "", ScaleType = Enum.ScaleType.Fit, Position = UDim2.fromOffset(188, 128), Size = UDim2.fromOffset(42, 42), ZIndex = 5 })
	Html.label(card, { name = "Price", text = money(item.price), ts = 28, font = "Num", stroke = 6, color = C.Cash, x = 234, y = 128, w = 200, h = 42, ax = "Left", z = 5 })
	local owned = Html.label(card, { name = "Owned", text = "Owned: 0", ts = 20, stroke = 5, x = 20, y = 184, w = 456, h = 30, ax = "Left", z = 5 })
	local buy = Html.plate(card, {
		name = "Buy", x = 20, y = 220, w = 220, h = 62, grad = G.Green, b = 4, r = 10, sh = 5, hi = 4, lo = 6,
		text = "BUY", ts = 30, stroke = 7, press = 4, pressScale = 0.95,
	})
	buy.Root.ZIndex = 6
	buy.Activated:Connect(function()
		buyFor(item.id)
	end)
	-- the same capsule with Robux (Config.RobuxShop); the lock overlay below covers both buttons
	local product = RobuxShop.capsules[item.id]
	if product and product.productId ~= 0 then
		local robux = Html.plate(card, {
			name = "BuyRobux", x = 256, y = 220, w = 220, h = 62, grad = G.Gold, b = 4, r = 10, sh = 5, hi = 4, lo = 6,
			text = `R$ {product.robux}`, ts = 30, stroke = 7, press = 4, pressScale = 0.95,
		})
		robux.Root.ZIndex = 6
		robux.Activated:Connect(function()
			buyFor(item.id, "Robux")
		end)
	else
		buy.Root.Size = UDim2.fromOffset(456, 62)
	end
	local lock = Html.box(card, { name = "Lock", w = CARD_W, h = CARD_H, bg = Color3.new(0, 0, 0), alpha = 0.62, r = 12, z = 20 })
	Html.make("TextButton", lock, { Name = "Block", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 20 })
	Html.label(lock, { name = "Locked", text = "LOCKED", ts = 38, stroke = 8, color = C.Gold, x = 0, y = 96, w = CARD_W, h = 48, z = 21 })
	Html.label(lock, { name = "Hint", text = item.hint, ts = 21, font = "Body", stroke = 4, x = 20, y = 146, w = CARD_W - 40, h = 56, wrap = true, z = 21 })
	lock.Visible = false
	cards[item.id] = { owned = owned, buy = buy, lock = lock, model = model, base = base, center = center }
end

local shopOpen = false
local view: any = nil
local anchor: BasePart? = nil

local function render()
	if not view then
		return
	end
	wallet.Text = `Cash: <font color="#7CFF6B">{money(view.cash)}</font>   Pet Capsules: {view.basic}`
	for _, entry in view.items do
		local card, item = cards[entry.id], D.ById[entry.id]
		if card and item then
			card.owned.Text = `Owned: {entry.owned}`
			card.lock.Visible = entry.locked == true
			card.buy:SetGrad(if view.cash >= item.price then G.Green else G.Grey)
		end
	end
end

local function setStatus(text: string, ok: boolean)
	status.Text = text
	status.TextColor3 = if ok then C.Ok else Color3.fromHex("FF6B6B")
	task.delay(2.5, function()
		if status.Text == text then
			status.Text = ""
		end
	end)
end

local busy = false
buyFor = function(id: string, currency: string?)
	if busy or not shopOpen then
		return
	end
	busy = true
	local ok, result = pcall(BuyRemote.InvokeServer, BuyRemote, id, currency)
	busy = false
	if not ok or typeof(result) ~= "table" then
		setStatus("Something went wrong, try again.", false)
		return
	end
	if typeof(result.view) == "table" then
		view = result.view
		render()
	end
	if result.robux then
		return -- Roblox's prompt is open; the count moves when the server grants it
	end
	if result.ok then
		buySound:Play()
	else
		errorSound:Play()
	end
	setStatus(tostring(result.msg or ""), result.ok == true)
end

local function closeShop()
	if not shopOpen then
		return
	end
	shopOpen = false
	ContextActionService:UnbindAction("TravelerShopClose")
	panel:Close()
	dim.Visible = false
	CloseRemote:FireServer()
end

local function openShop(v: any)
	view = v
	status.Text = ""
	render()
	if shopOpen then
		return
	end
	shopOpen = true
	dim.Visible = true
	panel:Open()
	openSound:Play()
	ContextActionService:BindActionAtPriority("TravelerShopClose", function(_, state)
		if state == Enum.UserInputState.Begin then
			closeShop()
		end
		return Enum.ContextActionResult.Sink
	end, false, 3150, Enum.KeyCode.Escape, Enum.KeyCode.ButtonB)
end
closeButton.Activated:Connect(closeShop)
dim.Activated:Connect(closeShop)

RunService.RenderStepped:Connect(function()
	if not shopOpen then
		return
	end
	local t = os.clock()
	for _, card in cards do
		if card.model and card.base and card.center then
			local pivotToCenter = CFrame.new(card.center)
			card.model:PivotTo(pivotToCenter * CFrame.Angles(0, t * 0.9, 0) * pivotToCenter:Inverse() * card.base)
		end
	end
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not hrp or not anchor or (hrp.Position - anchor.Position).Magnitude > D.SHOP_DISTANCE or player:GetAttribute("InBattle") then
		closeShop()
	end
end)

OpenRemote.OnClientEvent:Connect(function(message)
	if typeof(message) ~= "table" or typeof(message.view) ~= "table" or typeof(message.anchor) ~= "Instance" then
		return
	end
	anchor = message.anchor
	task.delay(0.35, openShop, message.view) -- after the dialogue camera eases back
end)

-- a Robux purchase is granted by the server a moment later: follow the counts it publishes
player.AttributeChanged:Connect(function(name: string)
	if not shopOpen or not view or string.sub(name, 1, 8) ~= "Capsule_" then
		return
	end
	local id = string.sub(name, 9)
	for _, entry in view.items do
		if entry.id == id then
			entry.owned = player:GetAttribute(name) or entry.owned
			render()
		end
	end
end)

player:GetAttributeChangedSignal("InBattle"):Connect(function()
	if player:GetAttribute("InBattle") == true then
		closeShop()
	end
end)
