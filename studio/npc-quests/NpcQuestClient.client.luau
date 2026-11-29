--!nonstrict
-- NpcQuestClient (MIDAS, 2026-11-29): dialogue card, quest tracker, reward card (Cash + Capsules),
-- NPC "!"/"?" markers and per-player quest items. Only asks the server
-- (NpcQuests.Remotes.Action); the server decides everything.
-- Style follows the game HUD (DesignUI Theme: dark outlined panels, Montserrat
-- Heavy, gold/green gradients). Buttons get the game click via UIButtonSounds.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local Folder = ReplicatedStorage:WaitForChild("NpcQuests")
local QuestData = require(Folder:WaitForChild("QuestData"))

local Remotes = Folder:WaitForChild("Remotes")
local DialogRemote = Remotes:WaitForChild("Dialog") :: RemoteEvent
local ActionRemote = Remotes:WaitForChild("Action") :: RemoteEvent
local StateRemote = Remotes:WaitForChild("State") :: RemoteEvent
local ReadyRemote = Remotes:WaitForChild("Ready") :: RemoteEvent

-- Theme (same values as Client.DesignUI.Core.Theme)
local C = {
	Outline = Color3.fromHex("0D1119"),
	Dark = Color3.fromHex("15171C"),
	Bar = Color3.fromHex("1A1D23"),
	White = Color3.new(1, 1, 1),
	Muted = Color3.fromHex("CFCFD3"),
	Gold = Color3.fromHex("FFD23C"),
	Ok = Color3.fromHex("6AE454"),
}
local GRAD = {
	Green = { Color3.fromHex("7FE46C"), Color3.fromHex("4FC441") },
	Gold = { Color3.fromHex("FFD75A"), Color3.fromHex("F0AA1C") },
	Grey = { Color3.fromHex("8C8D91"), Color3.fromHex("6C6D71") },
	Blue = { Color3.fromHex("5AA8F0"), Color3.fromHex("3382D6") },
	Header = { Color3.fromHex("6E6F73"), Color3.fromHex("535457") },
}
local FONT_TITLE = Font.fromName("Montserrat", Enum.FontWeight.Heavy)
local FONT_BODY = Font.fromName("Montserrat", Enum.FontWeight.SemiBold)
local FONT_NUM = Font.fromName("FredokaOne")
local REF = Vector2.new(750, 369)

local state: { [string]: any } = {}
local current: any = nil -- open dialogue message
local pageIndex = 1
local typing = 0

---------------------------------------------------------------- UI helpers
local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end
local function stroke(parent: Instance, thickness: number, color: Color3?)
	local s = Instance.new("UIStroke")
	s.Thickness = thickness
	s.Color = color or C.Outline
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end
local function gradient(parent: Instance, pair: { Color3 })
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(pair[1], pair[2])
	g.Rotation = 90
	g.Parent = parent
end
local function label(parent: Instance, text: string, font: Font, size: number, color: Color3?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = text
	l.FontFace = font
	l.TextSize = size
	l.TextColor3 = color or C.White
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Center
	l.Parent = parent
	local s = Instance.new("UIStroke")
	s.Thickness = 1.2
	s.Color = C.Outline
	s.Parent = l
	return l
end
local function button(parent: Instance, text: string, pair: { Color3 }, width: number): TextButton
	local b = Instance.new("TextButton")
	b.Name = text:gsub("%W", "") .. "Button"
	b.AutoButtonColor = false
	b.Size = UDim2.fromOffset(width, 26)
	b.BackgroundColor3 = C.White
	b.Text = ""
	b.Parent = parent
	corner(b, 7)
	stroke(b, 2)
	gradient(b, pair)
	local t = label(b, text, FONT_TITLE, 12)
	t.Size = UDim2.fromScale(1, 1)
	t.TextXAlignment = Enum.TextXAlignment.Center
	local scale = Instance.new("UIScale")
	scale.Parent = b
	b.MouseEnter:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.08), { Scale = 1.05 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.08), { Scale = 1 }):Play()
	end)
	b.MouseButton1Down:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.06), { Scale = 0.94 }):Play()
	end)
	b.MouseButton1Up:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.08), { Scale = 1 }):Play()
	end)
	return b
end

---------------------------------------------------------------- Screen
local gui = Instance.new("ScreenGui")
gui.Name = "NpcQuestGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 35
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local stage = Instance.new("Frame") -- reference-unit canvas, scaled like the HUD Stage
stage.Name = "Stage"
stage.BackgroundTransparency = 1
stage.AnchorPoint = Vector2.new(0.5, 0.5)
stage.Position = UDim2.fromScale(0.5, 0.5)
stage.Size = UDim2.fromOffset(REF.X, REF.Y)
stage.Parent = gui
local stageScale = Instance.new("UIScale")
stageScale.Parent = stage
local function rescale()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local vp = camera.ViewportSize
	local s = math.min(vp.X / REF.X, vp.Y / REF.Y)
	stageScale.Scale = math.clamp(s, 0.6, 4)
	stage.Size = UDim2.fromOffset(vp.X / stageScale.Scale, vp.Y / stageScale.Scale)
end
rescale()
Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)

---------------------------------------------------------------- Dialogue card
local card = Instance.new("Frame")
card.Name = "Dialog"
card.AnchorPoint = Vector2.new(0.5, 1)
card.Position = UDim2.new(0.5, 0, 1, -14)
card.Size = UDim2.fromOffset(440, 112)
card.BackgroundColor3 = C.Dark
card.BackgroundTransparency = 0.06
card.Visible = false
card.Parent = stage
corner(card, 12)
stroke(card, 2.5)

local nameTag = Instance.new("Frame")
nameTag.Name = "NameTag"
nameTag.Position = UDim2.fromOffset(14, -13)
nameTag.Size = UDim2.fromOffset(160, 24)
nameTag.BackgroundColor3 = C.White
nameTag.Parent = card
corner(nameTag, 8)
stroke(nameTag, 2)
gradient(nameTag, GRAD.Gold)
local nameText = label(nameTag, "", FONT_TITLE, 12)
nameText.Position = UDim2.fromOffset(9, 0)
nameText.Size = UDim2.new(1, -12, 1, 0)
nameText.RichText = true
nameText.TextScaled = false

local body = label(card, "", FONT_BODY, 12, C.White)
body.Name = "Body"
body.Position = UDim2.fromOffset(16, 18)
body.Size = UDim2.new(1, -32, 0, 54)
body.TextWrapped = true
body.TextYAlignment = Enum.TextYAlignment.Top
body.RichText = true
local bodyStroke = body:FindFirstChildOfClass("UIStroke")
if bodyStroke then
	bodyStroke.Thickness = 0.8
end

local progressText = label(card, "", FONT_NUM, 12, C.Gold)
progressText.Name = "Progress"
progressText.Position = UDim2.fromOffset(16, 78)
progressText.Size = UDim2.fromOffset(200, 22)

local buttonRow = Instance.new("Frame")
buttonRow.Name = "Buttons"
buttonRow.BackgroundTransparency = 1
buttonRow.AnchorPoint = Vector2.new(1, 1)
buttonRow.Position = UDim2.new(1, -12, 1, -10)
buttonRow.Size = UDim2.fromOffset(300, 26)
buttonRow.Parent = card
local rowLayout = Instance.new("UIListLayout")
rowLayout.FillDirection = Enum.FillDirection.Horizontal
rowLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
rowLayout.Padding = UDim.new(0, 8)
rowLayout.Parent = buttonRow

local nextButton = button(buttonRow, "Next", GRAD.Blue, 80)
nextButton.LayoutOrder = 1
local acceptButton = button(buttonRow, "Accept", GRAD.Green, 96)
acceptButton.LayoutOrder = 2
local claimButton = button(buttonRow, "Claim reward", GRAD.Gold, 120)
claimButton.LayoutOrder = 3
local closeButton = button(buttonRow, "Close", GRAD.Grey, 80)
closeButton.LayoutOrder = 4

local cardScale = Instance.new("UIScale")
cardScale.Parent = card

local function closeDialog(tell: boolean)
	if not current then
		return
	end
	if tell then
		ActionRemote:FireServer(current.npcId, "close")
	end
	current = nil
	typing += 1
	ContextActionService:UnbindAction("NpcQuestClose")
	local tween = TweenService:Create(cardScale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.85 })
	tween:Play()
	task.delay(0.14, function()
		if not current then
			card.Visible = false
		end
	end)
end

local function typeText(text: string)
	typing += 1
	local token = typing
	body.Text = text
	body.MaxVisibleGraphemes = 0
	local total = utf8.len(text) or #text
	task.spawn(function()
		local shown = 0
		while shown < total and token == typing do
			shown = math.min(total, shown + 2)
			body.MaxVisibleGraphemes = shown
			task.wait(0.016)
		end
		if token == typing then
			body.MaxVisibleGraphemes = -1
		end
	end)
end

local function renderPage()
	if not current then
		return
	end
	local pages = current.pages
	local last = pageIndex >= #pages
	typeText(pages[pageIndex])
	nextButton.Visible = not last
	acceptButton.Visible = last and current.stage == "offer"
	claimButton.Visible = last and current.stage == "ready"
	closeButton.Visible = true
	if current.stage == "active" or current.stage == "ready" then
		progressText.Text = `{current.label}: {math.min(current.progress, current.goal)}/{current.goal}`
	elseif current.stage == "offer" and last then
		local rewardText = current.rewardText or "Cash + Pet Capsules"
		progressText.Text = `Reward: {rewardText}`
	else
		progressText.Text = ""
	end
end

local function openDialog(message: any)
	current = message
	pageIndex = 1
	nameText.Text = `{message.name}  <font transparency="0.25" size="10">{string.upper(message.title)}</font>`
	card.Visible = true
	cardScale.Scale = 0.85
	TweenService:Create(cardScale, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	renderPage()
	ContextActionService:BindActionAtPriority("NpcQuestClose", function(_, inputState)
		if inputState == Enum.UserInputState.Begin then
			closeDialog(true)
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, 3200, Enum.KeyCode.Escape, Enum.KeyCode.ButtonB)
end

nextButton.Activated:Connect(function()
	if not current then
		return
	end
	if body.MaxVisibleGraphemes ~= -1 then
		typing += 1
		body.MaxVisibleGraphemes = -1 -- first click finishes the line
		return
	end
	pageIndex = math.min(#current.pages, pageIndex + 1)
	renderPage()
end)
acceptButton.Activated:Connect(function()
	if current then
		ActionRemote:FireServer(current.npcId, "accept")
	end
end)
claimButton.Activated:Connect(function()
	if current then
		ActionRemote:FireServer(current.npcId, "claim")
	end
end)
closeButton.Activated:Connect(function()
	closeDialog(true)
end)

---------------------------------------------------------------- Reward card
local reward = Instance.new("Frame")
reward.Name = "Reward"
reward.AnchorPoint = Vector2.new(0.5, 0.5)
reward.Position = UDim2.fromScale(0.5, 0.47)
reward.Size = UDim2.fromOffset(230, 210)
reward.BackgroundColor3 = C.Dark
reward.Visible = false
reward.Parent = stage
corner(reward, 14)
stroke(reward, 3)
local rewardScale = Instance.new("UIScale")
rewardScale.Parent = reward
local rewardHeader = Instance.new("Frame")
rewardHeader.Size = UDim2.new(1, 0, 0, 30)
rewardHeader.BackgroundColor3 = C.White
rewardHeader.Parent = reward
corner(rewardHeader, 14)
gradient(rewardHeader, GRAD.Gold)
local rewardTitle = label(rewardHeader, "QUEST REWARD!", FONT_TITLE, 14)
rewardTitle.Size = UDim2.fromScale(1, 1)
rewardTitle.TextXAlignment = Enum.TextXAlignment.Center
-- Cash and Pet Capsule icons (Shared.Config.HudImages, same art as the HUD).
local okImages, HudImages = pcall(require, ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("HudImages"))
local function prizeSlot(x: number, key: string, color: Color3): TextLabel
	local icon = Instance.new("ImageLabel")
	icon.BackgroundTransparency = 1
	icon.Position = UDim2.fromOffset(x, 38)
	icon.Size = UDim2.fromOffset(62, 62)
	icon.ScaleType = Enum.ScaleType.Fit
	icon.Image = if okImages and type(HudImages) == "table" then HudImages[key] or "" else ""
	icon.Parent = reward
	local amount = label(reward, "", FONT_NUM, 18, color)
	amount.Position = UDim2.fromOffset(x - 14, 100)
	amount.Size = UDim2.fromOffset(90, 22)
	amount.TextXAlignment = Enum.TextXAlignment.Center
	return amount
end
local cashAmount = prizeSlot(36, "cash", C.Ok)
local capsuleAmount = prizeSlot(132, "capsule", C.White)
local rewardName = label(reward, "", FONT_TITLE, 16, C.Gold)
rewardName.Position = UDim2.fromOffset(0, 128)
rewardName.Size = UDim2.new(1, 0, 0, 24)
rewardName.TextXAlignment = Enum.TextXAlignment.Center
local rewardLine = label(reward, "", FONT_BODY, 10, C.Muted)
rewardLine.Position = UDim2.fromOffset(12, 152)
rewardLine.Size = UDim2.new(1, -24, 0, 22)
rewardLine.TextWrapped = true
rewardLine.TextXAlignment = Enum.TextXAlignment.Center
local rewardOk = button(reward, "Awesome!", GRAD.Green, 110)
rewardOk.AnchorPoint = Vector2.new(0.5, 1)
rewardOk.Position = UDim2.new(0.5, 0, 1, -8)

local function showReward(message: any)
	local cash, capsules = tonumber(message.cash) or 0, tonumber(message.capsules) or 0
	cashAmount.Text = `${cash}`
	capsuleAmount.Text = `x{capsules}`
	rewardName.Text = QuestData.DescribeReward({ cash = cash, capsules = capsules })
	rewardLine.Text = `"{message.text}"  {message.name}`
	reward.Visible = true
	rewardScale.Scale = 0.6
	TweenService:Create(rewardScale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end
rewardOk.Activated:Connect(function()
	reward.Visible = false
end)

---------------------------------------------------------------- Tracker
local tracker = Instance.new("Frame")
tracker.Name = "Tracker"
tracker.AnchorPoint = Vector2.new(1, 0)
tracker.Position = UDim2.new(1, -10, 0, 96) -- placeTracker() moves it left of the leaderboard
tracker.Size = UDim2.fromOffset(150, 0)
tracker.AutomaticSize = Enum.AutomaticSize.Y
tracker.BackgroundColor3 = C.Dark
tracker.BackgroundTransparency = 0.25
tracker.Visible = false
tracker.Parent = stage
corner(tracker, 9)
stroke(tracker, 2)
local trackerPad = Instance.new("UIPadding")
trackerPad.PaddingTop, trackerPad.PaddingBottom = UDim.new(0, 5), UDim.new(0, 6)
trackerPad.PaddingLeft, trackerPad.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
trackerPad.Parent = tracker
local trackerList = Instance.new("UIListLayout")
trackerList.SortOrder = Enum.SortOrder.LayoutOrder
trackerList.Padding = UDim.new(0, 3)
trackerList.Parent = tracker
local trackerTitle = label(tracker, "QUESTS", FONT_TITLE, 10, C.Gold)
trackerTitle.Size = UDim2.new(1, 0, 0, 14)
trackerTitle.LayoutOrder = 0
local rows: { [string]: TextLabel } = {}

-- The HUD leaderboard is always on the top right (DesignUI HUD), so the tracker sits just
-- left of it (or left of its collapsed tab), top-aligned, following pins and tweens.
local function placeTracker()
	if not tracker.Visible then
		return
	end
	local main = player.PlayerGui:FindFirstChild("FreeAPet")
	local hud = main and main:FindFirstChild("HUD", true)
	local board = hud and hud:FindFirstChild("Leaderboard")
	local tab = hud and hud:FindFirstChild("LbTab")
	local ref = if board and board:IsA("GuiObject") and board.Visible then board elseif tab and tab:IsA("GuiObject") and tab.Visible then tab else nil
	if ref then
		local s = stageScale.Scale
		local x = (ref.AbsolutePosition.X - stage.AbsolutePosition.X) / s - 6
		local y = (ref.AbsolutePosition.Y - stage.AbsolutePosition.Y) / s
		tracker.Position = UDim2.fromOffset(x, y)
	else
		tracker.Position = UDim2.new(1, -10, 0, 96)
	end
end
RunService.Heartbeat:Connect(placeTracker)

local function refreshTracker()
	local any = false
	for order, id in QuestData.Order do
		local npc = QuestData.Npcs[id]
		local view = state[id]
		local row = rows[id]
		local show = view and (view.stage == "active" or view.stage == "ready")
		if show and not row then
			row = label(tracker, "", FONT_BODY, 10)
			row.Size = UDim2.new(1, 0, 0, 0)
			row.AutomaticSize = Enum.AutomaticSize.Y
			row.TextWrapped = true
			row.RichText = true
			row.LayoutOrder = order
			rows[id] = row
		end
		if row then
			row.Visible = show == true
			if show then
				any = true
				if view.stage == "ready" then
					row.Text = `{npc.quest.icon} <font color="#6AE454">Done!</font> Talk to {npc.name}`
				else
					row.Text = `{npc.quest.icon} {npc.quest.label} <font color="#FFD23C">{view.progress}/{view.goal}</font>`
				end
			end
		end
	end
	tracker.Visible = any and player:GetAttribute("InBattle") ~= true
end
player:GetAttributeChangedSignal("InBattle"):Connect(function()
	refreshTracker()
	if player:GetAttribute("InBattle") == true then
		closeDialog(true)
	end
end)

---------------------------------------------------------------- NPC markers
local markers: { [string]: TextLabel } = {}
local npcRoots: { [string]: BasePart } = {}

local function refreshMarkers()
	for id, text in markers do
		local view = state[id]
		local stageName = view and view.stage or "offer"
		if stageName == "offer" then
			text.Text, text.TextColor3, text.Visible = "!", C.Gold, true
		elseif stageName == "ready" then
			text.Text, text.TextColor3, text.Visible = "?", C.Ok, true
		elseif stageName == "active" then
			text.Text, text.TextColor3, text.Visible = "...", C.Muted, true
		else
			text.Visible = false
		end
	end
end

local function attachMarker(id: string, model: Model)
	local head = model:FindFirstChild("Head") :: BasePart?
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not head or not root then
		return
	end
	npcRoots[id] = root
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "QuestMarker"
	billboard.Adornee = head
	billboard.AlwaysOnTop = true
	billboard.Size = UDim2.fromOffset(40, 40)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, 4.6, 0)
	billboard.MaxDistance = 80
	billboard.Parent = gui
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(1, 1)
	text.FontFace = FONT_TITLE
	text.TextScaled = true
	text.Text = "!"
	text.TextColor3 = C.Gold
	text.Parent = billboard
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Color = C.Outline
	s.Parent = text
	markers[id] = text
	refreshMarkers()
end

for _, id in QuestData.Order do
	task.spawn(function()
		local interiors = Workspace:WaitForChild("Map"):WaitForChild("Interiors", 60)
		local room = interiors and interiors:WaitForChild(QuestData.Npcs[id].interior, 60)
		local model = room and room:WaitForChild("QuestNpc", 60)
		if model then
			attachMarker(id, model)
		end
	end)
end

---------------------------------------------------------------- Quest items (local view)
type Item = { set: string, key: string, model: Model, hit: BasePart, prompt: ProximityPrompt, spin: Model?, flame: Instance?, base: CFrame? }
local itemList: { Item } = {}

local function setVisual(item: Item, visible: boolean)
	for _, part in item.model:GetDescendants() do
		if part:IsA("BasePart") and part ~= item.hit then
			part.LocalTransparencyModifier = if visible then 0 else 1
		elseif part:IsA("ParticleEmitter") or part:IsA("PointLight") then
			part.Enabled = visible
		end
	end
end

local function refreshItems()
	for _, item in itemList do
		local owner: string? = nil
		for id, npc in QuestData.Npcs do
			if npc.quest.itemSet == item.set then
				owner = id
			end
		end
		local view = owner and state[owner]
		local active = view ~= nil and view.stage == "active"
		local found = false
		if view and view.found then
			found = table.find(view.found, item.key) ~= nil
		end
		if item.set == "SpiritFlame" then
			-- Braziers stay; the ghost flame burns only for whoever lit it.
			local lit = found or (view ~= nil and (view.stage == "ready" or view.stage == "done"))
			if item.flame then
				for _, d in item.flame:GetDescendants() do
					if d:IsA("ParticleEmitter") or d:IsA("PointLight") or d:IsA("Fire") then
						d.Enabled = lit
					elseif d:IsA("BasePart") then
						d.LocalTransparencyModifier = if lit then 0 else 1
					end
				end
			end
			item.prompt.Enabled = active and not found
		else
			local show = active and not found
			setVisual(item, show)
			item.prompt.Enabled = show
		end
	end
end

task.spawn(function()
	local root = Workspace:WaitForChild("NpcQuestItems", 60)
	if not root then
		return
	end
	for _, set in root:GetChildren() do
		for _, model in set:GetChildren() do
			local hit = model:WaitForChild("Hit", 10)
			local prompt = hit and hit:FindFirstChildOfClass("ProximityPrompt")
			if model:IsA("Model") and hit and prompt then
				local spin = model:FindFirstChild("Spin")
				table.insert(itemList, {
					set = set.Name,
					key = tostring(model:GetAttribute("ItemIndex")),
					model = model,
					hit = hit,
					prompt = prompt,
					spin = if spin and spin:IsA("Model") then spin else nil,
					base = if spin and spin:IsA("Model") then spin:GetPivot() else nil,
					flame = model:FindFirstChild("Flame"),
				})
			end
		end
	end
	refreshItems()
end)

-- Gentle spin and bob for visible crystals / scarabs near the player.
RunService.Heartbeat:Connect(function()
	local t = os.clock()
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	for _, item in itemList do
		if item.spin and item.base and item.prompt.Enabled and (item.hit.Position - hrp.Position).Magnitude < 160 then
			item.spin:PivotTo(item.base * CFrame.new(0, math.sin(t * 2 + item.hit.Position.X) * 0.35, 0) * CFrame.Angles(0, t * 1.2, 0))
		end
	end
	-- Walked away from the NPC: close the card.
	if current then
		local npcRoot = npcRoots[current.npcId]
		if npcRoot and (npcRoot.Position - hrp.Position).Magnitude > QuestData.TALK_DISTANCE + 4 then
			closeDialog(true)
		end
	end
end)

---------------------------------------------------------------- Remotes
DialogRemote.OnClientEvent:Connect(function(message)
	if typeof(message) ~= "table" then
		return
	end
	if message.kind == "open" then
		if player:GetAttribute("MenuOpen") then
			ActionRemote:FireServer(message.npcId, "close")
			return
		end
		openDialog(message)
	elseif message.kind == "accepted" then
		closeDialog(false)
		if tracker.Visible then
			local s = Instance.new("UIScale")
			s.Scale = 1.15
			s.Parent = tracker
			TweenService:Create(s, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			task.delay(0.35, function()
				s:Destroy()
			end)
		end
	elseif message.kind == "reward" then
		closeDialog(false)
		showReward(message)
	elseif message.kind == "busy" and current then
		typeText("One moment... (your save is busy, try again in a second)")
	end
end)

StateRemote.OnClientEvent:Connect(function(view)
	if typeof(view) ~= "table" then
		return
	end
	state = view
	refreshTracker()
	refreshMarkers()
	refreshItems()
end)

ReadyRemote:FireServer()
