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

---------------------------------------------------------------- Tracker (2026-11-29 redesign)
-- Sits right under the HUD leaderboard (same width, same dark/outlined panel), with the game's
-- stud texture, a gold header, and one row per quest: biome badge (image icon, no emoji),
-- name, progress bar and count. Waypoints + toasts below.
local Icons = if okImages and type(HudImages) == "table" then HudImages else {}
local QUEST_LOOK = {
	Igloo = { icon = "fx_sparkle", tint = Color3.fromHex("E8F8FF"), grad = { Color3.fromHex("8ED8FF"), Color3.fromHex("3E9BE0") }, item = "Frost Crystal" },
	Castle = { icon = "fx_glow", tint = Color3.fromHex("CFE4FF"), grad = { Color3.fromHex("B49CFF"), Color3.fromHex("6F4FD8") }, item = "Spirit Brazier lit" },
	Cabin = { icon = "pets", tint = Color3.new(1, 1, 1), grad = { Color3.fromHex("8FE07A"), Color3.fromHex("3FA548") }, item = "Forest pet" },
	Pyramid = { icon = "star", tint = Color3.new(1, 1, 1), grad = { Color3.fromHex("FFD86A"), Color3.fromHex("E09A1E") }, item = "Golden Scarab" },
}
local function lookOf(id: string)
	return QUEST_LOOK[id] or { icon = "star", tint = C.White, grad = GRAD.Gold, item = "item" }
end

local tracker = Instance.new("Frame")
tracker.Name = "Tracker"
tracker.AnchorPoint = Vector2.new(1, 0)
tracker.Position = UDim2.new(1, -10, 0, 120) -- placeTracker() puts it under the leaderboard
tracker.Size = UDim2.fromOffset(170, 0) -- height follows the content (placeTracker)
tracker.BackgroundTransparency = 1
tracker.Visible = false
tracker.Parent = stage

local shadow = Instance.new("Frame")
shadow.Name = "Shadow"
shadow.Size = UDim2.fromScale(1, 1)
shadow.Position = UDim2.fromOffset(0, 3)
shadow.BackgroundColor3 = C.Outline
shadow.BackgroundTransparency = 0.4
shadow.ZIndex = 0
shadow.Parent = tracker
corner(shadow, 8)

local face = Instance.new("Frame")
face.Name = "Face"
face.Size = UDim2.fromScale(1, 1)
face.BackgroundColor3 = Color3.fromHex("28282A")
face.BackgroundTransparency = 0.12
face.ZIndex = 1
face.Parent = tracker
corner(face, 8)
local studs = Instance.new("ImageLabel")
studs.Name = "Studs"
studs.BackgroundTransparency = 1
studs.Size = UDim2.fromScale(1, 1)
studs.Image = Icons.stud or ""
studs.ScaleType = Enum.ScaleType.Tile
studs.TileSize = UDim2.fromOffset(18, 18)
studs.ImageTransparency = 0.72
studs.ZIndex = 1
studs.Parent = face
corner(studs, 8)
local border = Instance.new("Frame")
border.Name = "Border"
border.Size = UDim2.fromScale(1, 1)
border.BackgroundTransparency = 1
border.ZIndex = 6
border.Parent = tracker
corner(border, 8)
stroke(border, 2.5)

local content = Instance.new("Frame")
content.Name = "Content"
content.BackgroundTransparency = 1
content.Size = UDim2.fromScale(1, 0)
content.AutomaticSize = Enum.AutomaticSize.Y
content.ZIndex = 2
content.Parent = tracker
local contentList = Instance.new("UIListLayout")
contentList.SortOrder = Enum.SortOrder.LayoutOrder
contentList.Padding = UDim.new(0, 4)
contentList.Parent = content
local contentPad = Instance.new("UIPadding")
contentPad.PaddingBottom = UDim.new(0, 6)
contentPad.Parent = content

local head = Instance.new("Frame")
head.Name = "Head"
head.Size = UDim2.new(1, 0, 0, 20)
head.BackgroundColor3 = C.White
head.ZIndex = 2
head.LayoutOrder = 0
head.Parent = content
corner(head, 8)
gradient(head, GRAD.Gold)
local gloss = Instance.new("Frame")
gloss.Name = "Gloss"
gloss.BackgroundColor3 = C.White
gloss.BackgroundTransparency = 0.72
gloss.Position = UDim2.fromOffset(4, 2)
gloss.Size = UDim2.new(1, -8, 0.4, 0)
gloss.ZIndex = 3
gloss.Parent = head
corner(gloss, 6)
local headIcon = Instance.new("ImageLabel")
headIcon.BackgroundTransparency = 1
headIcon.Image = Icons.star or ""
headIcon.Position = UDim2.fromOffset(5, 1)
headIcon.Size = UDim2.fromOffset(18, 18)
headIcon.ZIndex = 4
headIcon.Parent = head
local trackerTitle = label(head, "Quests", FONT_TITLE, 11)
trackerTitle.Position = UDim2.fromOffset(27, 0)
trackerTitle.Size = UDim2.new(1, -60, 1, 0)
trackerTitle.ZIndex = 4
local titleStroke = trackerTitle:FindFirstChildOfClass("UIStroke")
if titleStroke then
	titleStroke.Thickness = 1.8
end
local countPill = Instance.new("Frame")
countPill.Name = "Count"
countPill.AnchorPoint = Vector2.new(1, 0.5)
countPill.Position = UDim2.new(1, -5, 0.5, 0)
countPill.Size = UDim2.fromOffset(22, 14)
countPill.BackgroundColor3 = Color3.fromHex("E6E8EC")
countPill.ZIndex = 4
countPill.Parent = head
corner(countPill, 7)
stroke(countPill, 1.5)
local countText = label(countPill, "0", FONT_NUM, 10, C.Outline)
countText.Size = UDim2.fromScale(1, 1)
countText.TextXAlignment = Enum.TextXAlignment.Center
countText.ZIndex = 5
local countStroke = countText:FindFirstChildOfClass("UIStroke")
if countStroke then
	countStroke.Enabled = false
end

type Row = { frame: Frame, name: TextLabel, count: TextLabel, fill: Frame, fillGrad: UIGradient, check: ImageLabel, last: number? }
local rows: { [string]: Row } = {}

local function makeRow(id: string, order: number): Row
	local npc = QuestData.Npcs[id]
	local look = lookOf(id)
	local f = Instance.new("Frame")
	f.Name = id
	f.BackgroundTransparency = 1
	f.Size = UDim2.new(1, 0, 0, 30)
	f.LayoutOrder = order
	f.ZIndex = 2
	f.Parent = content
	local fpad = Instance.new("UIPadding")
	fpad.PaddingLeft, fpad.PaddingRight = UDim.new(0, 6), UDim.new(0, 7)
	fpad.Parent = f
	local badge = Instance.new("Frame")
	badge.Name = "Badge"
	badge.Size = UDim2.fromOffset(26, 26)
	badge.Position = UDim2.fromOffset(0, 2)
	badge.BackgroundColor3 = C.White
	badge.ZIndex = 3
	badge.Parent = f
	corner(badge, 7)
	stroke(badge, 2)
	gradient(badge, look.grad)
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.Position = UDim2.fromScale(0.5, 0.5)
	img.Size = UDim2.fromScale(0.82, 0.82)
	img.Image = Icons[look.icon] or ""
	img.ImageColor3 = look.tint
	img.ScaleType = Enum.ScaleType.Fit
	img.ZIndex = 4
	img.Parent = badge
	local name = label(f, npc.quest.label, FONT_TITLE, 9)
	name.Position = UDim2.fromOffset(32, 1)
	name.Size = UDim2.new(1, -32, 0, 14)
	name.TextTruncate = Enum.TextTruncate.AtEnd
	name.ZIndex = 3
	local track = Instance.new("Frame")
	track.Name = "Bar"
	track.Position = UDim2.fromOffset(32, 15)
	track.Size = UDim2.new(1, -32, 0, 12)
	track.BackgroundColor3 = Color3.fromHex("15171C")
	track.ZIndex = 3
	track.Parent = f
	corner(track, 5)
	stroke(track, 1.5)
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(0.06, 1)
	fill.BackgroundColor3 = C.White
	fill.ZIndex = 4
	fill.Parent = track
	corner(fill, 5)
	local fillGrad = Instance.new("UIGradient")
	fillGrad.Rotation = 90
	fillGrad.Color = ColorSequence.new(GRAD.Gold[1], GRAD.Gold[2])
	fillGrad.Parent = fill
	local shine = Instance.new("Frame")
	shine.BackgroundColor3 = C.White
	shine.BackgroundTransparency = 0.65
	shine.Position = UDim2.fromOffset(2, 1)
	shine.Size = UDim2.new(1, -4, 0, 2)
	shine.ZIndex = 5
	shine.Parent = fill
	corner(shine, 1)
	local count = label(track, "0/0", FONT_NUM, 10, C.White)
	count.Size = UDim2.fromScale(1, 1)
	count.TextXAlignment = Enum.TextXAlignment.Center
	count.ZIndex = 6
	local check = Instance.new("ImageLabel")
	check.Name = "Check"
	check.BackgroundTransparency = 1
	check.AnchorPoint = Vector2.new(1, 0.5)
	check.Position = UDim2.new(1, 4, 0, 8)
	check.Size = UDim2.fromOffset(16, 16)
	check.Image = Icons.check or ""
	check.Visible = false
	check.ZIndex = 4
	check.Parent = f
	return { frame = f, name = name, count = count, fill = fill, fillGrad = fillGrad, check = check }
end

-- The HUD leaderboard is always on the top right (DesignUI HUD): the tracker sits directly
-- under it (or under its collapsed tab), right-aligned and the same width, following tweens.
local function placeTracker()
	if not tracker.Visible then
		return
	end
	local main = player.PlayerGui:FindFirstChild("FreeAPet")
	local hud = main and main:FindFirstChild("HUD", true)
	local board = hud and hud:FindFirstChild("Leaderboard")
	local tab = hud and hud:FindFirstChild("LbTab")
	local ref = if board and board:IsA("GuiObject") and board.Visible then board elseif tab and tab:IsA("GuiObject") and tab.Visible then tab else nil
	local s = stageScale.Scale
	local h = content.AbsoluteSize.Y / s
	if ref then
		local right = (ref.AbsolutePosition.X + ref.AbsoluteSize.X - stage.AbsolutePosition.X) / s
		local bottom = (ref.AbsolutePosition.Y + ref.AbsoluteSize.Y - stage.AbsolutePosition.Y) / s
		local width = if ref == board then ref.AbsoluteSize.X / s else 170
		tracker.Position = UDim2.fromOffset(right, bottom + 8)
		tracker.Size = UDim2.fromOffset(math.clamp(width, 150, 230), h)
	else
		tracker.Position = UDim2.new(1, -10, 0, 120)
		tracker.Size = UDim2.fromOffset(170, h)
	end
end
RunService.Heartbeat:Connect(placeTracker)

local function refreshTracker()
	local n, readyCount = 0, 0
	for order, id in QuestData.Order do
		local npc = QuestData.Npcs[id]
		local view = state[id]
		local show = view and (view.stage == "active" or view.stage == "ready")
		local row = rows[id]
		if show and not row then
			row = makeRow(id, order)
			rows[id] = row
		end
		if row then
			row.frame.Visible = show == true
			if show then
				n += 1
				local goal = math.max(tonumber(view.goal) or 1, 1)
				local progress = math.clamp(tonumber(view.progress) or 0, 0, goal)
				local ready = view.stage == "ready"
				if ready then
					readyCount += 1
				end
				local a = if ready then 1 else progress / goal
				if row.last ~= a then
					row.last = a
					TweenService:Create(row.fill, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(math.max(a, 0.06), 1) }):Play()
				end
				local pair = if ready then GRAD.Green else GRAD.Gold
				row.fillGrad.Color = ColorSequence.new(pair[1], pair[2])
				row.check.Visible = ready
				row.count.Text = if ready then "DONE" else `{progress}/{goal}`
				row.name.Text = if ready then `Return to {npc.name}` else npc.quest.label
				row.name.TextColor3 = if ready then C.Ok else C.White
				row.name.Size = UDim2.new(1, if ready then -46 else -32, 0, 14)
			end
		end
	end
	countText.Text = tostring(n)
	-- HUD Quests button (DailyRewardClient) reads the counts and toggles QuestsHidden.
	player:SetAttribute("QuestActive", n)
	player:SetAttribute("QuestReady", readyCount)
	tracker.Visible = n > 0 and player:GetAttribute("InBattle") ~= true and player:GetAttribute("QuestsHidden") ~= true
	placeTracker()
end
player:GetAttributeChangedSignal("QuestsHidden"):Connect(function()
	refreshTracker()
end)
player:GetAttributeChangedSignal("InBattle"):Connect(function()
	refreshTracker()
	if player:GetAttribute("InBattle") == true then
		closeDialog(true)
	end
end)

---------------------------------------------------------------- Feedback: sounds + toasts
local SFX = { -- Shared.Config.Sounds ids (licensed library audio)
	pickup = "rbxassetid://9112872239",
	complete = "rbxassetid://1840076509",
	accept = "rbxassetid://9120733724",
}
local function playSfx(key: string, volume: number)
	local s = Instance.new("Sound")
	s.SoundId = SFX[key]
	s.Volume = volume
	local group = game:GetService("SoundService"):FindFirstChild("SFX")
	if group and group:IsA("SoundGroup") then
		s.SoundGroup = group
	end
	s.Parent = gui
	s:Play()
	task.delay(8, s.Destroy, s)
end

local toast = Instance.new("Frame")
toast.Name = "Toast"
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.Position = UDim2.new(0.5, 0, 0, 64)
toast.Size = UDim2.fromOffset(240, 40)
toast.BackgroundColor3 = Color3.fromHex("28282A")
toast.BackgroundTransparency = 0.08
toast.Visible = false
toast.Parent = stage
corner(toast, 10)
stroke(toast, 2.5)
local toastStuds = studs:Clone()
toastStuds.Parent = toast
local toastBadge = Instance.new("Frame")
toastBadge.Size = UDim2.fromOffset(30, 30)
toastBadge.Position = UDim2.fromOffset(6, 5)
toastBadge.BackgroundColor3 = C.White
toastBadge.ZIndex = 2
toastBadge.Parent = toast
corner(toastBadge, 8)
stroke(toastBadge, 2)
local toastBadgeGrad = Instance.new("UIGradient")
toastBadgeGrad.Rotation = 90
toastBadgeGrad.Parent = toastBadge
local toastIcon = Instance.new("ImageLabel")
toastIcon.BackgroundTransparency = 1
toastIcon.AnchorPoint = Vector2.new(0.5, 0.5)
toastIcon.Position = UDim2.fromScale(0.5, 0.5)
toastIcon.Size = UDim2.fromScale(0.8, 0.8)
toastIcon.ZIndex = 3
toastIcon.Parent = toastBadge
local toastTitle = label(toast, "", FONT_TITLE, 13)
toastTitle.Position = UDim2.fromOffset(44, 3)
toastTitle.Size = UDim2.new(1, -50, 0, 18)
toastTitle.ZIndex = 2
toastTitle.RichText = true
local toastSub = label(toast, "", FONT_BODY, 10, C.Muted)
toastSub.Position = UDim2.fromOffset(44, 20)
toastSub.Size = UDim2.new(1, -50, 0, 16)
toastSub.ZIndex = 2
local toastScale = Instance.new("UIScale")
toastScale.Parent = toast
local toastToken = 0

local function showToast(id: string, title: string, sub: string, big: boolean)
	local look = lookOf(id)
	toastToken += 1
	local token = toastToken
	toastBadgeGrad.Color = ColorSequence.new(look.grad[1], look.grad[2])
	toastIcon.Image = if big then (Icons.check or "") else (Icons[look.icon] or "")
	toastIcon.ImageColor3 = if big then C.White else look.tint
	toastTitle.Text = title
	toastSub.Text = sub
	toast.Size = UDim2.fromOffset(if big then 270 else 230, 40)
	toast.Visible = true
	toastScale.Scale = 0.7
	TweenService:Create(toastScale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = if big then 1.1 else 1 }):Play()
	task.delay(if big then 3.2 else 2, function()
		if token ~= toastToken then
			return
		end
		TweenService:Create(toastScale, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.6 }):Play()
		task.delay(0.16, function()
			if token == toastToken then
				toast.Visible = false
			end
		end)
	end)
end

local function bumpRow(id: string)
	local row = rows[id]
	if not row then
		return
	end
	local s = row.frame:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	s.Parent = row.frame
	s.Scale = 1.08
	TweenService:Create(s, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

local firstState = true
local function feedback(old: { [string]: any }, new: { [string]: any })
	if firstState then
		firstState = false
		return
	end
	for id, view in new do
		local before = old[id]
		local npc = QuestData.Npcs[id]
		if npc and typeof(view) == "table" then
			local wasStage = before and before.stage
			if view.stage == "ready" and wasStage == "active" then
				playSfx("complete", 0.55)
				showToast(id, `<font color="#6AE454">QUEST COMPLETE!</font>`, `Return to {npc.name} for your reward`, true)
				bumpRow(id)
			elseif view.stage == "active" and wasStage == "active" and (tonumber(view.progress) or 0) > (tonumber(before.progress) or 0) then
				playSfx("pickup", 0.6)
				showToast(id, `+1 {lookOf(id).item}`, `{npc.quest.label}  {view.progress}/{view.goal}`, false)
				bumpRow(id)
			elseif view.stage == "active" and wasStage ~= "active" then
				playSfx("accept", 0.45)
			end
		end
	end
end

---------------------------------------------------------------- Waypoints (helpers; the loop is after the quest items)
local waypointGuis: { [string]: BillboardGui } = {}
local highlight = Instance.new("Highlight")
highlight.Name = "QuestItemHighlight"
highlight.FillTransparency = 0.75
highlight.OutlineColor = C.Gold
highlight.FillColor = C.Gold
highlight.DepthMode = Enum.HighlightDepthMode.Occluded
highlight.Enabled = false
highlight.Parent = gui

local function waypointFor(id: string): BillboardGui
	local w = waypointGuis[id]
	if w then
		return w
	end
	local look = lookOf(id)
	local bb = Instance.new("BillboardGui")
	bb.Name = "QuestWaypoint_" .. id
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.Size = UDim2.fromOffset(46, 58)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 4, 0)
	bb.MaxDistance = 700
	bb.Enabled = false
	bb.Parent = gui
	local b = Instance.new("Frame")
	b.Name = "Badge"
	b.AnchorPoint = Vector2.new(0.5, 0)
	b.Position = UDim2.new(0.5, 0, 0, 6)
	b.Size = UDim2.fromOffset(28, 28)
	b.BackgroundColor3 = C.White
	b.Rotation = 45
	b.Parent = bb
	corner(b, 7)
	stroke(b, 2.5)
	gradient(b, look.grad)
	local i = Instance.new("ImageLabel")
	i.Name = "Icon"
	i.BackgroundTransparency = 1
	i.AnchorPoint = Vector2.new(0.5, 0)
	i.Position = UDim2.new(0.5, 0, 0, 9)
	i.Size = UDim2.fromOffset(22, 22)
	i.Image = Icons[look.icon] or ""
	i.ImageColor3 = look.tint
	i.ZIndex = 2
	i.Parent = bb
	local d = label(bb, "", FONT_NUM, 12)
	d.Name = "Dist"
	d.AnchorPoint = Vector2.new(0.5, 1)
	d.Position = UDim2.fromScale(0.5, 1)
	d.Size = UDim2.new(1, 24, 0, 14)
	d.TextXAlignment = Enum.TextXAlignment.Center
	waypointGuis[id] = bb
	return bb
end

local doorCache: { [string]: BasePart } = {}
local function doorFor(npc: any): BasePart?
	local key = string.gsub(npc.interior, "Interior$", "") .. "In"
	local cached = doorCache[key]
	if cached and cached.Parent then
		return cached
	end
	local map = Workspace:FindFirstChild("Map")
	local root = map and map:FindFirstChild("Interiors")
	if root then
		for _, d in root:GetDescendants() do
			if d:IsA("BasePart") and d:GetAttribute("InteriorDoor") == key then
				doorCache[key] = d
				return d
			end
		end
	end
	return nil
end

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
	-- Walked away from the NPC: close the card (checked below, after the waypoints).
	if current then
		local npcRoot = npcRoots[current.npcId]
		if npcRoot and (npcRoot.Position - hrp.Position).Magnitude > QuestData.TALK_DISTANCE + 4 then
			closeDialog(true)
		end
	end
end)

-- Waypoints: nearest item still to find (+ a highlight when close), or the interior door / NPC
-- once the quest is ready to hand in. Updated ~7 times a second.
local lastWaypoint = 0
RunService.Heartbeat:Connect(function()
	local now = os.clock()
	if now - lastWaypoint < 0.15 then
		return
	end
	lastWaypoint = now
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hidden = player:GetAttribute("InBattle") == true or player:GetAttribute("TravelPortalActive") == true
	local inside = player:GetAttribute("InInterior")
	local near: BasePart? = nil
	local nearDist = 45
	for id, npc in QuestData.Npcs do
		local view = state[id]
		local target: BasePart? = nil
		if hrp and not hidden and view and view.stage == "active" and npc.quest.itemSet then
			local best = math.huge
			for _, item in itemList do
				if item.set == npc.quest.itemSet and item.prompt.Enabled then
					local d = (item.hit.Position - hrp.Position).Magnitude
					if d < best then
						best, target = d, item.hit
					end
				end
			end
			if target and best < nearDist then
				near, nearDist = target, best
			end
		elseif hrp and not hidden and view and view.stage == "ready" then
			local room = string.gsub(npc.interior, "Interior$", "")
			if inside == nil then
				target = doorFor(npc)
			elseif inside == room then
				target = npcRoots[id]
			end
		end
		local w = if target then waypointFor(id) else waypointGuis[id]
		if w then
			if target and hrp then
				local d = (target.Position - hrp.Position).Magnitude
				w.Adornee = target
				w.Enabled = d > 9
				local dist = w:FindFirstChild("Dist")
				if dist and dist:IsA("TextLabel") then
					dist.Text = `{math.floor(d)}m`
				end
			else
				w.Enabled = false
			end
		end
	end
	local model = near and near.Parent
	highlight.Adornee = model
	highlight.Enabled = model ~= nil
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
	local old = state
	state = view
	refreshTracker()
	refreshMarkers()
	refreshItems()
	feedback(old, view)
end)

ReadyRemote:FireServer()
