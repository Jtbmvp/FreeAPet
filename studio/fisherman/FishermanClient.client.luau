--!nonstrict
-- StarterPlayerScripts.FishermanClient (2026-12-13): the Fisherman at the Forest waterfall lake.
-- Head follows the nearest player (local Neck.C0, smooth, clamped), the server's dialogue pages
-- play in CinematicDialogue, and the Fisherman's Shop panel (game UI kit: DesignUI.Core.Html).
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local Folder = ReplicatedStorage:WaitForChild("Fisherman")
local D = require(Folder:WaitForChild("FishermanData"))
local Cinematic = require(ReplicatedStorage:WaitForChild("CinematicDialogue"))
local Remotes = Folder:WaitForChild("Remotes")
local DialogRemote = Remotes:WaitForChild("Dialog") :: RemoteEvent
local ActionRemote = Remotes:WaitForChild("Action") :: RemoteEvent
local BuyRemote = Remotes:WaitForChild("Buy") :: RemoteFunction

local npc = Workspace:WaitForChild(D.MODEL)
local head = npc:WaitForChild("Head") :: BasePart
local torso = npc:WaitForChild("Torso") :: BasePart
local neck = torso:WaitForChild("Neck") :: Motor6D
local npcRoot = npc:WaitForChild("HumanoidRootPart") :: BasePart

---------------------------------------------------------------- head look
local LOOK_RANGE = 20
local MAX_YAW, MAX_UP, MAX_DOWN = math.rad(75), math.rad(30), math.rad(35)
local REST_PITCH = -math.rad(12) -- watching the bobber
local neckBase = neck.C0
local yaw, pitch = 0, REST_PITCH
local dialogue: any = nil

RunService.RenderStepped:Connect(function(dt)
	if not neck.Parent or (Workspace.CurrentCamera.CFrame.Position - head.Position).Magnitude > 160 then
		return
	end
	local origin = torso.CFrame * neckBase.Position
	local target: Vector3? = nil
	if dialogue then
		target = Workspace.CurrentCamera.CFrame.Position -- talks to the camera, like the reference shot
	else
		local best = LOOK_RANGE
		for _, other in Players:GetPlayers() do
			local h = other.Character and other.Character:FindFirstChild("Head")
			local d = h and (h.Position - origin).Magnitude
			if d and d < best then
				best, target = d, h.Position
			end
		end
	end
	local ty, tp = 0, REST_PITCH
	if target then
		local d = torso.CFrame:VectorToObjectSpace(target - origin)
		local y = math.atan2(-d.X, -d.Z)
		if math.abs(y) < math.rad(125) then -- not right behind him
			ty = math.clamp(y, -MAX_YAW, MAX_YAW)
			tp = math.clamp(math.atan2(d.Y, Vector2.new(d.X, d.Z).Magnitude), -MAX_DOWN, MAX_UP)
		end
	end
	local a = 1 - math.exp(-dt * 5)
	yaw += (ty - yaw) * a
	pitch += (tp - pitch) * a
	neck.C0 = CFrame.new(neckBase.Position) * CFrame.fromEulerAnglesYXZ(pitch, yaw, 0) * neckBase.Rotation
end)

---------------------------------------------------------------- shop panel (same kit as the Quests panel)
local Core = player:WaitForChild("PlayerScripts"):WaitForChild("Client"):WaitForChild("DesignUI"):WaitForChild("Core")
local Theme = require(Core.Theme)
local Html = require(Core.Html)
local Layout = require(Core.Layout)
local C, G = Theme.Colors, Theme.Grad
local INK2 = Html.INK2
local Icons = Html.Icons
local CANVAS = Vector2.new(1920, 1080)
local W, H = 1060, 650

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
gui.Name = "FishermanShopGui"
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

local panel = Html.panel(holder, { name = "FishermanShop", x = 0, y = 0, w = W, h = H, grad = G.Gold, title = "FISHERMAN'S SHOP" })
local closeButton = Html.closeX(panel.Header, { x = W - 12 - 92, y = 10 })
local body = panel.Body -- (W - 12) x (H - 120)

type Card = { owned: TextLabel, buy: any, lock: Frame, price: TextLabel, model: Model?, base: CFrame?, center: Vector3? }
local cards: { [string]: Card } = {}
local CARD_W, CARD_H = 496, 410
local capsules = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Capsules")
local status = Html.label(body, { name = "Status", text = "", ts = 20, font = "Body", stroke = 4, x = 24, y = 470, w = 1000, h = 36, ax = "Right", z = 5 })
local wallet = Html.label(body, { name = "Wallet", text = "", ts = 22, stroke = 5, x = 24, y = 470, w = 700, h = 36, ax = "Left", z = 5, rich = true })
local buyFor: (string) -> () -- set below

for i, item in D.Shop do
	local x = 24 + (i - 1) * (CARD_W + 24)
	local card = Html.box(body, { name = item.id, x = x, y = 22, w = CARD_W, h = CARD_H, bg = "2E2F33", r = 12, b = 4, bc = INK2, z = 2 })
	local clip = Html.make("Frame", card, { Name = "Clip", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), ClipsDescendants = true, ZIndex = 2 })
	Html.studs(clip, 8).ImageTransparency = 0.7
	local well = Html.box(card, { name = "Preview", x = 18, y = 18, w = 190, h = 190, bg = "232428", r = 12, b = 3, bc = INK2, z = 3 })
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
	Html.label(card, { name = "Name", text = item.name, ts = 32, stroke = 7, x = 224, y = 20, w = 256, h = 44, ax = "Left", z = 5 })
	Html.label(card, { name = "Blurb", text = item.blurb, ts = 18, font = "Body", stroke = 3, color = C.Muted, x = 224, y = 68, w = 256, h = 84, ax = "Left", ay = "Top", wrap = true, z = 5 })
	Html.make("ImageLabel", card, { Name = "CashIcon", Image = Icons.cash or "", ScaleType = Enum.ScaleType.Fit, Position = UDim2.fromOffset(222, 154), Size = UDim2.fromOffset(46, 46), ZIndex = 5 })
	local price = Html.label(card, { name = "Price", text = money(item.price), ts = 30, font = "Num", stroke = 6, color = C.Cash, x = 272, y = 154, w = 200, h = 46, ax = "Left", z = 5 })
	local owned = Html.label(card, { name = "Owned", text = "Owned: 0", ts = 22, stroke = 5, x = 22, y = 222, w = 452, h = 34, ax = "Left", z = 5 })
	local buy = Html.plate(card, {
		name = "Buy", x = 22, y = 276, w = 452, h = 96, grad = G.Green, b = 4, r = 10, sh = 5, hi = 4, lo = 6,
		text = "BUY", ts = 34, stroke = 7, press = 4, pressScale = 0.95,
	})
	buy.Root.ZIndex = 6
	buy.Activated:Connect(function()
		buyFor(item.id)
	end)
	local lock = Html.box(card, { name = "Lock", w = CARD_W, h = CARD_H, bg = Color3.new(0, 0, 0), alpha = 0.62, r = 12, z = 20 })
	Html.make("TextButton", lock, { Name = "Block", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 20 })
	Html.label(lock, { name = "Locked", text = "LOCKED", ts = 40, stroke = 8, color = C.Gold, x = 0, y = 150, w = CARD_W, h = 50, z = 21 })
	Html.label(lock, { name = "Hint", text = "Talk to the Fisherman about it", ts = 22, font = "Body", stroke = 4, x = 20, y = 204, w = CARD_W - 40, h = 60, wrap = true, z = 21 })
	lock.Visible = false
	cards[item.id] = { owned = owned, buy = buy, lock = lock, price = price, model = model, base = base, center = center }
end

local shopOpen = false
local view: any = nil

local function render()
	if not view then
		return
	end
	wallet.Text = `Cash: <font color="#7CFF6B">{money(view.cash)}</font>   Pet Capsules: {view.basic}`
	for _, item in view.items do
		local card = cards[item.id]
		if card then
			card.owned.Text = `Owned: {item.owned}`
			card.lock.Visible = item.locked == true
			card.buy:SetGrad(if view.cash >= item.price then G.Green else G.Grey)
		end
	end
end

local function setStatus(text: string, ok: boolean)
	status.Text = text
	status.TextColor3 = if ok then C.Ok else Color3.fromHex("FF6B6B")
	local token = text
	task.delay(2.5, function()
		if status.Text == token then
			status.Text = ""
		end
	end)
end

local busy = false
buyFor = function(id: string)
	if busy or not shopOpen then
		return
	end
	busy = true
	local ok, result = pcall(BuyRemote.InvokeServer, BuyRemote, id)
	busy = false
	if not ok or typeof(result) ~= "table" then
		setStatus("Something went wrong, try again.", false)
		return
	end
	if typeof(result.view) == "table" then
		view = result.view
		render()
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
	ContextActionService:UnbindAction("FishermanShopClose")
	panel:Close()
	dim.Visible = false
	ActionRemote:FireServer("close")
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
	ContextActionService:BindActionAtPriority("FishermanShopClose", function(_, state)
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
	if not hrp or (hrp.Position - npcRoot.Position).Magnitude > D.SHOP_DISTANCE or player:GetAttribute("InBattle") then
		closeShop()
	end
end)

---------------------------------------------------------------- dialogue
local nodeToken = 0
local function endDialogue()
	if dialogue then
		dialogue:close()
		dialogue = nil
	end
end

DialogRemote.OnClientEvent:Connect(function(message)
	if typeof(message) ~= "table" then
		return
	end
	if message.kind == "node" and typeof(message.text) == "string" and typeof(message.options) == "table" then
		if shopOpen then
			closeShop()
		end
		if not dialogue or not dialogue:isOpen() then
			dialogue = Cinematic.open({ subject = npc, focus = head, side = "left" }) -- rod is in his right hand
		end
		nodeToken += 1
		local token = nodeToken
		local labels = {}
		for _, o in message.options do
			table.insert(labels, tostring(o.label))
		end
		local d = dialogue
		task.spawn(function()
			local pick = d:ask(message.text, labels)
			if token ~= nodeToken or d ~= dialogue then
				return
			end
			local option = pick and message.options[pick]
			if option then
				ActionRemote:FireServer(option.id)
			else
				dialogue = nil
				d:close()
				ActionRemote:FireServer("close")
			end
		end)
	elseif message.kind == "close" then
		nodeToken += 1
		endDialogue()
	elseif message.kind == "shop" and typeof(message.view) == "table" then
		nodeToken += 1
		endDialogue()
		task.delay(0.35, openShop, message.view)
	end
end)

player:GetAttributeChangedSignal("InBattle"):Connect(function()
	if player:GetAttribute("InBattle") == true then
		nodeToken += 1
		endDialogue()
		closeShop()
	end
end)
