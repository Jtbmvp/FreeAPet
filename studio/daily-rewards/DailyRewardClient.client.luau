--!nonstrict
-- DailyRewardClient (MIDAS, 2026-11-29): HUD tiles "Daily" + "Spin" (copies of the
-- HUD's own square tiles, with a red dot when something is ready), the 7-day
-- calendar popup (opens by itself on join when a reward is ready) and the lucky
-- wheel. The server decides everything; the wheel only animates to the index the
-- server sent. Buttons get the game click from StarterPlayerScripts.UIButtonSounds.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local Folder = ReplicatedStorage:WaitForChild("DailyRewards")
local RewardData = require(Folder:WaitForChild("RewardData"))
local Remotes = Folder:WaitForChild("Remotes")
local StateRemote = Remotes:WaitForChild("State") :: RemoteEvent
local RequestRemote = Remotes:WaitForChild("Request") :: RemoteEvent
local ResultRemote = Remotes:WaitForChild("Result") :: RemoteEvent

-- Theme (Client.DesignUI.Core.Theme values)
local C = {
	Outline = Color3.fromHex("0D1119"),
	Dark = Color3.fromHex("15171C"),
	Bar = Color3.fromHex("1A1D23"),
	White = Color3.new(1, 1, 1),
	Muted = Color3.fromHex("CFCFD3"),
	Gold = Color3.fromHex("FFD23C"),
	Ok = Color3.fromHex("6AE454"),
	Badge = Color3.fromHex("E7413B"),
}
local GRAD = {
	Green = { Color3.fromHex("7FE46C"), Color3.fromHex("4FC441") },
	Gold = { Color3.fromHex("FFD75A"), Color3.fromHex("F0AA1C") },
	Grey = { Color3.fromHex("8C8D91"), Color3.fromHex("6C6D71") },
	Close = { Color3.fromHex("E8423B"), Color3.fromHex("C92A24") },
	Purple = { Color3.fromHex("A06CF0"), Color3.fromHex("7D45D6") },
	Pink = { Color3.fromHex("F06CBA"), Color3.fromHex("D6479A") },
	Strip = { Color3.fromHex("5C5C5E"), Color3.fromHex("444446") },
}
local FONT_TITLE = Font.fromName("Montserrat", Enum.FontWeight.Heavy)
local FONT_BODY = Font.fromName("Montserrat", Enum.FontWeight.Bold)
local FONT_NUM = Font.fromName("FredokaOne")
local REF = Vector2.new(750, 369)

---------------------------------------------------------------- sounds
local soundGroup = SoundService:FindFirstChild("UI")
local function makeSound(id: string, volume: number, speed: number?): Sound
	local s = Instance.new("Sound")
	s.SoundId, s.Volume, s.PlaybackSpeed = id, volume, speed or 1
	if soundGroup and soundGroup:IsA("SoundGroup") then
		s.SoundGroup = soundGroup
	end
	s.Parent = SoundService
	return s
end
local tickSound = makeSound("rbxassetid://9119717523", 0.35, 1.3) -- Config.Sounds.click
local winSound = makeSound("rbxassetid://1840076509", 0.6) -- Config.Sounds.captured
local bigWinSound = makeSound("rbxassetid://9044739323", 0.7) -- Config.Sounds.levelUp
local openSound = makeSound("rbxassetid://9126283592", 0.3) -- Config.Sounds.open

---------------------------------------------------------------- helpers
local function corner(parent: Instance, radius: number | UDim)
	local c = Instance.new("UICorner")
	c.CornerRadius = if typeof(radius) == "UDim" then radius else UDim.new(0, radius)
	c.Parent = parent
end
local function stroke(parent: Instance, thickness: number, color: Color3?)
	local s = Instance.new("UIStroke")
	s.Thickness, s.Color = thickness, color or C.Outline
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end
local function gradient(parent: Instance, pair: { Color3 })
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(pair[1], pair[2])
	g.Rotation = 90
	g.Parent = parent
	return g
end
local function label(parent: Instance, text: string, font: Font, size: number, color: Color3?, align: Enum.TextXAlignment?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text, l.FontFace, l.TextSize = text, font, size
	l.TextColor3 = color or C.White
	l.TextXAlignment = align or Enum.TextXAlignment.Center
	l.Parent = parent
	local s = Instance.new("UIStroke")
	s.Thickness, s.Color, s.Parent = 1.2, C.Outline, l
	return l
end
local function frame(parent: Instance, size: UDim2, pos: UDim2, color: Color3?, transparency: number?): Frame
	local f = Instance.new("Frame")
	f.Size, f.Position = size, pos
	f.BackgroundColor3 = color or C.Dark
	f.BackgroundTransparency = transparency or 0
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end
local function button(parent: Instance, text: string, pair: { Color3 }, size: UDim2, textSize: number?): (TextButton, TextLabel, UIGradient)
	local b = Instance.new("TextButton")
	b.Name = text:gsub("%W", "") .. "Button"
	b.AutoButtonColor = false
	b.Size = size
	b.BackgroundColor3 = C.White
	b.Text = ""
	b.Parent = parent
	corner(b, 8)
	stroke(b, 2)
	local g = gradient(b, pair)
	local t = label(b, text, FONT_TITLE, textSize or 14)
	t.Size = UDim2.fromScale(1, 1)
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
	return b, t, g
end
local function setGradient(g: UIGradient, pair: { Color3 })
	g.Color = ColorSequence.new(pair[1], pair[2])
end
local function clockText(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	return string.format("%02d:%02d:%02d", seconds // 3600, (seconds % 3600) // 60, seconds % 60)
end

---------------------------------------------------------------- screen
local gui = Instance.new("ScreenGui")
gui.Name = "DailyRewardGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 36
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local stage = frame(gui, UDim2.fromOffset(REF.X, REF.Y), UDim2.fromScale(0.5, 0.5), nil, 1)
stage.Name = "Stage"
stage.AnchorPoint = Vector2.new(0.5, 0.5)
local stageScale = Instance.new("UIScale")
stageScale.Parent = stage
local function rescale()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local vp = camera.ViewportSize
	stageScale.Scale = math.clamp(math.min(vp.X / REF.X, vp.Y / REF.Y), 0.6, 4)
	stage.Size = UDim2.fromOffset(vp.X / stageScale.Scale, vp.Y / stageScale.Scale)
end
rescale()
Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)

local dim = frame(stage, UDim2.fromScale(1, 1), UDim2.new(), Color3.new(0, 0, 0), 1)
dim.Name = "Dim"
dim.Visible = false

local state: any = nil
local stateAt = 0
local openPanel: Frame? = nil
local spinning = false

local function serverNow(): number
	return if state then state.serverTime + (os.clock() - stateAt) else os.time()
end

local function panelShell(name: string, size: Vector2, title: string, pair: { Color3 }): (Frame, Frame)
	local p = frame(stage, UDim2.fromOffset(size.X, size.Y), UDim2.fromScale(0.5, 0.5))
	p.Name = name
	p.AnchorPoint = Vector2.new(0.5, 0.5)
	p.Visible = false
	corner(p, 14)
	stroke(p, 3)
	local header = frame(p, UDim2.new(1, 0, 0, 34), UDim2.new(), C.White)
	header.Name = "Header"
	corner(header, 14)
	gradient(header, pair)
	local cover = frame(header, UDim2.new(1, 0, 0, 12), UDim2.new(0, 0, 1, -12), C.White) -- square bottom corners
	gradient(cover, { pair[2], pair[2] })
	local t = label(header, title, FONT_TITLE, 18)
	t.Size = UDim2.fromScale(1, 1)
	local close = button(header, "X", GRAD.Close, UDim2.fromOffset(28, 28), 15)
	close.Name = "CloseButton"
	close.AnchorPoint = Vector2.new(1, 0.5)
	close.Position = UDim2.new(1, -5, 0.5, 0)
	local scale = Instance.new("UIScale")
	scale.Parent = p
	return p, close :: any
end

local function hidePanel()
	if not openPanel or spinning then
		return
	end
	local p = openPanel
	openPanel = nil
	ContextActionService:UnbindAction("DailyRewardClose")
	local scale = p:FindFirstChildOfClass("UIScale")
	if scale then
		TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.85 }):Play()
	end
	TweenService:Create(dim, TweenInfo.new(0.12), { BackgroundTransparency = 1 }):Play()
	task.delay(0.13, function()
		if openPanel ~= p then
			p.Visible = false
			if not openPanel then
				dim.Visible = false
			end
		end
	end)
end

local function showPanel(p: Frame)
	if openPanel == p then
		return
	end
	if openPanel then
		openPanel.Visible = false
	end
	openPanel = p
	p.Visible, dim.Visible = true, true
	dim.BackgroundTransparency = 1
	TweenService:Create(dim, TweenInfo.new(0.2), { BackgroundTransparency = 0.45 }):Play()
	local scale = p:FindFirstChildOfClass("UIScale")
	if scale then
		scale.Scale = 0.8
		TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	SoundService:PlayLocalSound(openSound)
	ContextActionService:BindActionAtPriority("DailyRewardClose", function(_, inputState)
		if inputState == Enum.UserInputState.Begin then
			hidePanel()
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, 3150, Enum.KeyCode.Escape, Enum.KeyCode.ButtonB)
end

---------------------------------------------------------------- daily panel
local daily, dailyClose = panelShell("Daily", Vector2.new(520, 236), "🎁  DAILY REWARDS", GRAD.Gold)
dailyClose.Activated:Connect(hidePanel)
local streakText = label(daily, "", FONT_BODY, 12, C.Muted)
streakText.Position, streakText.Size = UDim2.fromOffset(0, 38), UDim2.new(1, 0, 0, 16)
local cardRow = frame(daily, UDim2.new(1, -24, 0, 112), UDim2.fromOffset(12, 58), nil, 1)
local rowLayout = Instance.new("UIListLayout")
rowLayout.FillDirection = Enum.FillDirection.Horizontal
rowLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
rowLayout.Padding = UDim.new(0, 6)
rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
rowLayout.Parent = cardRow
type Card = { frame: Frame, grad: UIGradient, stroke: UIStroke, check: TextLabel, dayText: TextLabel, scale: UIScale }
local cards: { Card } = {}
for day, prize in RewardData.Days do
	local big = day == 7
	local f = frame(cardRow, UDim2.fromOffset(if big then 82 else 62, 112), UDim2.new(), C.White)
	f.LayoutOrder = day
	corner(f, 10)
	local s = stroke(f, 2)
	local g = gradient(f, GRAD.Strip)
	local dayText = label(f, `DAY {day}`, FONT_TITLE, 11)
	dayText.Position, dayText.Size = UDim2.fromOffset(0, 4), UDim2.new(1, 0, 0, 14)
	local icon = label(f, RewardData.Icon(prize), FONT_TITLE, if big then 34 else 28)
	icon.Position, icon.Size = UDim2.fromOffset(0, 20), UDim2.new(1, 0, 0, 40)
	local desc = label(f, RewardData.Describe(prize):gsub(" %+ ", "\n+ "), FONT_BODY, 9)
	desc.Position, desc.Size = UDim2.fromOffset(2, 62), UDim2.new(1, -4, 0, 46)
	desc.TextWrapped = true
	desc.TextYAlignment = Enum.TextYAlignment.Top
	local check = label(f, "✔", FONT_TITLE, 36, C.Ok)
	check.Size = UDim2.fromScale(1, 1)
	check.Visible = false
	local scale = Instance.new("UIScale")
	scale.Parent = f
	table.insert(cards, { frame = f, grad = g, stroke = s, check = check, dayText = dayText, scale = scale })
end
local claimButton, claimLabel, claimGrad = button(daily, "CLAIM", GRAD.Green, UDim2.fromOffset(180, 36), 16)
claimButton.AnchorPoint = Vector2.new(0.5, 1)
claimButton.Position = UDim2.new(0.5, 0, 1, -12)

local function refreshDaily()
	if not state then
		return
	end
	local d = state.daily
	local claimed = d.claimedDay or 0
	for day, card in cards do
		local done = day <= claimed and not d.streakLost and not (d.ready and d.nextDay == 1)
		local today = day == d.nextDay
		setGradient(card.grad, if today and d.ready then GRAD.Gold elseif done then GRAD.Green elseif day == 7 then GRAD.Purple else GRAD.Strip)
		card.check.Visible = done
		card.stroke.Color = if today then C.White else C.Outline
		card.stroke.Thickness = if today then 3 else 2
	end
	if d.ready then
		streakText.Text = if d.streakLost then "You missed a day... the streak starts again at Day 1!" else `Day {d.nextDay} reward is ready!`
		claimLabel.Text = "CLAIM"
		setGradient(claimGrad, GRAD.Green)
		claimButton.Active = true
	else
		streakText.Text = `Streak: {claimed} day{if claimed == 1 then "" else "s"}  •  come back every day, don't break it!`
		claimLabel.Text = "NEXT IN " .. clockText(d.nextAt - serverNow())
		setGradient(claimGrad, GRAD.Grey)
		claimButton.Active = false
	end
end
claimButton.Activated:Connect(function()
	if state and state.daily.ready then
		RequestRemote:FireServer("claim")
	end
end)

---------------------------------------------------------------- wheel panel
local wheelPanel, wheelClose = panelShell("Wheel", Vector2.new(540, 286), "🎡  LUCKY WHEEL", GRAD.Purple)
wheelClose.Activated:Connect(hidePanel)
local WHEEL = 230
local wheelHolder = frame(wheelPanel, UDim2.fromOffset(WHEEL, WHEEL), UDim2.fromOffset(18, 44), nil, 1)
local rim = frame(wheelHolder, UDim2.new(1, 10, 1, 10), UDim2.fromOffset(-5, -5), C.Gold)
corner(rim, UDim.new(0.5, 0))
stroke(rim, 3)
local disc = Instance.new("CanvasGroup") -- circular mask for the segment rays
disc.Name = "Disc"
disc.Size = UDim2.fromScale(1, 1)
disc.BackgroundColor3 = C.Dark
disc.Parent = wheelHolder
corner(disc, UDim.new(0.5, 0))
local SEGMENTS = #RewardData.Wheel
local STEP = 360 / SEGMENTS
local RAYS = 14
for i, segment in RewardData.Wheel do
	local start = (i - 1) * STEP
	for r = 0, RAYS - 1 do
		local angle = start + (r + 0.5) * STEP / RAYS
		local ray = frame(disc, UDim2.fromOffset(WHEEL * 0.075, WHEEL), UDim2.fromScale(0.5, 0.5), nil, 1)
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Rotation = angle
		local fill = frame(ray, UDim2.fromScale(1, 0.5), UDim2.new(), segment.color)
		fill.BorderSizePixel = 0
	end
	-- divider + label (rotated containers spin around the disc centre)
	local divider = frame(disc, UDim2.fromOffset(2, WHEEL), UDim2.fromScale(0.5, 0.5), nil, 1)
	divider.AnchorPoint, divider.Rotation = Vector2.new(0.5, 0.5), start
	frame(divider, UDim2.fromScale(1, 0.5), UDim2.new(), C.Outline)
	local holder = frame(disc, UDim2.fromOffset(WHEEL, WHEEL), UDim2.fromScale(0.5, 0.5), nil, 1)
	holder.AnchorPoint, holder.Rotation = Vector2.new(0.5, 0.5), start + STEP / 2
	local icon = label(holder, segment.icon, FONT_TITLE, 20)
	icon.Position, icon.Size = UDim2.new(0.5, -20, 0, 10), UDim2.fromOffset(40, 24)
	local text = label(holder, segment.label, FONT_TITLE, 9)
	text.Position, text.Size = UDim2.new(0.5, -30, 0, 34), UDim2.fromOffset(60, 22)
	text.TextWrapped = true
end
local hub = frame(wheelHolder, UDim2.fromOffset(40, 40), UDim2.fromScale(0.5, 0.5), C.White)
hub.AnchorPoint = Vector2.new(0.5, 0.5)
corner(hub, UDim.new(0.5, 0))
stroke(hub, 3)
gradient(hub, GRAD.Gold)
local hubStar = label(hub, "★", FONT_TITLE, 20)
hubStar.Size = UDim2.fromScale(1, 1)
local pointer = label(wheelHolder, "▼", FONT_TITLE, 34, C.Badge)
pointer.AnchorPoint = Vector2.new(0.5, 0.5)
pointer.Position, pointer.Size = UDim2.new(0.5, 0, 0, -6), UDim2.fromOffset(40, 36)
pointer.ZIndex = 5
local pointerStroke = pointer:FindFirstChildOfClass("UIStroke")
if pointerStroke then
	pointerStroke.Thickness = 3
end

-- odds list
local odds = frame(wheelPanel, UDim2.fromOffset(250, 160), UDim2.fromOffset(276, 42), nil, 1)
local oddsTitle = label(odds, "PRIZES & ODDS", FONT_TITLE, 12, C.Gold, Enum.TextXAlignment.Left)
oddsTitle.Size = UDim2.new(1, 0, 0, 16)
local total = RewardData.TotalWeight()
for i, segment in RewardData.Wheel do
	local y = 18 + (i - 1) * 17
	local sw = frame(odds, UDim2.fromOffset(12, 12), UDim2.fromOffset(0, y + 2), segment.color)
	corner(sw, 3)
	stroke(sw, 1.5)
	local name = label(odds, `{segment.icon} {segment.label}`, FONT_BODY, 11, C.White, Enum.TextXAlignment.Left)
	name.Position, name.Size = UDim2.fromOffset(18, y), UDim2.fromOffset(170, 16)
	local pct = label(odds, string.format("%g%%", math.floor(segment.weight / total * 1000 + 0.5) / 10), FONT_NUM, 12, C.Gold, Enum.TextXAlignment.Right)
	pct.Position, pct.Size = UDim2.fromOffset(180, y), UDim2.fromOffset(66, 16)
end
local spinsText = label(wheelPanel, "", FONT_BODY, 11, C.Muted, Enum.TextXAlignment.Left)
spinsText.Position, spinsText.Size = UDim2.fromOffset(276, 196), UDim2.fromOffset(250, 30)
spinsText.TextWrapped = true
spinsText.RichText = true
local spinButton, spinLabel, spinGrad = button(wheelPanel, "SPIN!", GRAD.Green, UDim2.fromOffset(200, 38), 18)
spinButton.Position = UDim2.fromOffset(300, 234)
local resultText = label(wheelPanel, "", FONT_TITLE, 13, C.Gold)
resultText.Position, resultText.Size = UDim2.fromOffset(18, 268), UDim2.fromOffset(WHEEL, 16)

local function spinsAvailable(): number
	if not state then
		return 0
	end
	return (if state.wheel.free then 1 else 0) + (state.wheel.extra or 0)
end

local function refreshWheel()
	if not state then
		return
	end
	local w = state.wheel
	local freeLine = if w.free then "<font color=\"#6AE454\">Free spin ready!</font>" else `Next free spin in {clockText(w.freeAt - serverNow())}`
	spinsText.Text = `{freeLine}\nExtra spins: <font color="#FFD23C">{w.extra or 0}</font>  (earned from the daily streak)`
	local n = spinsAvailable()
	if spinning then
		spinLabel.Text = "..."
		setGradient(spinGrad, GRAD.Grey)
	elseif n > 0 then
		spinLabel.Text = if n > 1 then `SPIN! ({n})` else "SPIN!"
		setGradient(spinGrad, GRAD.Green)
	else
		spinLabel.Text = "NO SPINS"
		setGradient(spinGrad, GRAD.Grey)
	end
end
spinButton.Activated:Connect(function()
	if not spinning and spinsAvailable() > 0 then
		spinning = true
		resultText.Text = ""
		refreshWheel()
		RequestRemote:FireServer("spin")
		task.delay(4, function() -- no answer (busy/lag): unlock
			if spinning and disc:GetAttribute("Animating") ~= true then
				spinning = false
				refreshWheel()
			end
		end)
	end
end)

local function playSpin(index: number, text: string, isBig: boolean)
	disc:SetAttribute("Animating", true)
	local startRot = disc.Rotation % 360
	-- segment i centre sits at (i - 0.5) * STEP clockwise; bring it under the pointer
	local centre = (index - 0.5) * STEP
	local jitter = (math.random() - 0.5) * STEP * 0.6
	local target = -centre + jitter
	local delta = ((target - startRot) % 360) + 360 * 5
	local duration = 4.6
	local t0 = os.clock()
	local lastSegment = math.floor(startRot / STEP)
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local a = math.clamp((os.clock() - t0) / duration, 0, 1)
		local eased = 1 - (1 - a) ^ 4 -- ease-out quart
		local rot = startRot + delta * eased
		disc.Rotation = rot
		local seg = math.floor(rot / STEP)
		if seg ~= lastSegment then
			lastSegment = seg
			SoundService:PlayLocalSound(tickSound)
			pointer.Rotation = -18
			TweenService:Create(pointer, TweenInfo.new(0.12), { Rotation = 0 }):Play()
		end
		if a >= 1 then
			conn:Disconnect()
			disc:SetAttribute("Animating", false)
			spinning = false
			SoundService:PlayLocalSound(if isBig then bigWinSound else winSound)
			resultText.Text = "You won: " .. text
			local s = Instance.new("UIScale")
			s.Scale = 1.4
			s.Parent = resultText
			TweenService:Create(s, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			refreshWheel()
		end
	end)
end

---------------------------------------------------------------- HUD tiles
local tiles: { [string]: { frame: Frame, dot: Frame } } = {}
local TILE_DEFS = {
	{ id = "Daily", text = "Daily", icon = "🎁", pos = UDim2.fromOffset(8, 752), pair = GRAD.Gold, panel = daily },
	{ id = "Spin", text = "Spin", icon = "🎡", pos = UDim2.fromOffset(152, 752), pair = GRAD.Pink, panel = wheelPanel },
}

local function findHud(): Frame?
	local root = player.PlayerGui:FindFirstChild("FreeAPet")
	local hud = root and root:FindFirstChild("HUD", true)
	return if hud and hud:IsA("Frame") then hud else nil
end

local function makeTile(hud: Frame, def: any)
	local template = hud:FindFirstChild("index") or hud:FindFirstChild("pets")
	if not template then
		return
	end
	local tile = template:Clone() :: Frame
	tile.Name = "MIDAS_" .. def.id
	tile.Position = def.pos
	tile.Visible = true
	for _, d in tile:GetDescendants() do
		if d:IsA("LuaSourceContainer") then
			d:Destroy()
		end
	end
	local face = tile:FindFirstChild("Face", true)
	local grad = face and face:FindFirstChildOfClass("UIGradient")
	if grad then
		grad.Color = ColorSequence.new(def.pair[1], def.pair[2])
	end
	local content = tile:FindFirstChild("Content", true)
	if content then
		local name = content:FindFirstChild("Name")
		if name and name:IsA("TextLabel") then
			name.Text = def.text
		end
		local lock = content:FindFirstChild("Lock")
		if lock then
			lock:Destroy()
		end
		local icon = content:FindFirstChild("Icon")
		if icon and icon:IsA("ImageLabel") then
			icon.Image = ""
			local emoji = Instance.new("TextLabel")
			emoji.Name = "Emoji"
			emoji.BackgroundTransparency = 1
			emoji.Size, emoji.Position = UDim2.fromOffset(128, 84), UDim2.fromOffset(0, 4)
			emoji.Text, emoji.TextSize, emoji.FontFace = def.icon, 64, FONT_TITLE
			emoji.Parent = content
		end
	end
	local dot = Instance.new("Frame")
	dot.Name = "Dot"
	dot.Size, dot.Position = UDim2.fromOffset(34, 34), UDim2.fromOffset(102, -8)
	dot.BackgroundColor3 = C.Badge
	dot.ZIndex = 10
	dot.Visible = false
	corner(dot, UDim.new(0.5, 0))
	stroke(dot, 4)
	local mark = label(dot, "!", FONT_TITLE, 26)
	mark.Size, mark.ZIndex = UDim2.fromScale(1, 1), 11
	dot.Parent = tile
	local hit = tile:FindFirstChild("Hit")
	if hit and hit:IsA("GuiButton") then
		hit.Activated:Connect(function()
			if player:GetAttribute("InBattle") ~= true then
				RequestRemote:FireServer("state")
				showPanel(def.panel)
			end
		end)
	end
	tile.Parent = hud
	tiles[def.id] = { frame = tile, dot = dot }
end

local function refreshDots()
	local dailyTile, spinTile = tiles.Daily, tiles.Spin
	if dailyTile then
		dailyTile.dot.Visible = state ~= nil and state.daily.ready
	end
	if spinTile then
		spinTile.dot.Visible = spinsAvailable() > 0
	end
end

task.spawn(function()
	while true do
		local hud = findHud()
		if hud then
			for _, def in TILE_DEFS do
				local t = tiles[def.id]
				if not t or t.frame.Parent ~= hud then
					if t then
						t.frame:Destroy()
					end
					makeTile(hud, def)
				end
			end
			refreshDots()
		end
		task.wait(1)
	end
end)

-- live timers / pulsing dots
local pulse = 0
RunService.Heartbeat:Connect(function(dt)
	pulse += dt
	if openPanel == daily then
		refreshDaily()
		local d = state and state.daily
		if d and d.ready then
			local card = cards[d.nextDay]
			if card then
				card.scale.Scale = 1 + math.sin(pulse * 5) * 0.04
			end
		end
	elseif openPanel == wheelPanel and math.floor(pulse * 2) ~= math.floor((pulse - dt) * 2) then
		refreshWheel()
	end
	for _, t in tiles do
		if t.dot.Visible then
			t.dot.Size = UDim2.fromOffset(34 + math.sin(pulse * 6) * 3, 34 + math.sin(pulse * 6) * 3)
		end
	end
	-- the free spin / daily reward timer can run out while playing
	if state then
		local n = serverNow()
		if not state.daily.ready and state.daily.nextAt > 0 and n >= state.daily.nextAt then
			state.daily.ready = true
			RequestRemote:FireServer("state")
		end
		if not state.wheel.free and state.wheel.freeAt > 0 and n >= state.wheel.freeAt then
			state.wheel.free = true
			RequestRemote:FireServer("state")
		end
	end
end)

player:GetAttributeChangedSignal("InBattle"):Connect(function()
	if player:GetAttribute("InBattle") == true then
		hidePanel()
	end
end)

---------------------------------------------------------------- remotes
local poppedOnJoin = false
StateRemote.OnClientEvent:Connect(function(view)
	if typeof(view) ~= "table" or typeof(view.daily) ~= "table" or typeof(view.wheel) ~= "table" then
		return
	end
	state, stateAt = view, os.clock()
	refreshDaily()
	refreshWheel()
	refreshDots()
	if not poppedOnJoin then
		poppedOnJoin = true
		if view.daily.ready then
			task.delay(3, function() -- let the HUD and the join toasts settle first
				if state.daily.ready and not openPanel and player:GetAttribute("InBattle") ~= true then
					showPanel(daily)
				end
			end)
		end
	end
end)

ResultRemote.OnClientEvent:Connect(function(result)
	if typeof(result) ~= "table" then
		return
	end
	if result.kind == "daily" and result.ok then
		local card = cards[result.day]
		if card then
			card.scale.Scale = 1.25
			TweenService:Create(card.scale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
		SoundService:PlayLocalSound(if result.given and result.given.pet then bigWinSound else winSound)
	elseif result.kind == "spin" then
		if result.ok and typeof(result.index) == "number" and RewardData.Wheel[result.index] then
			if openPanel ~= wheelPanel then
				showPanel(wheelPanel)
			end
			playSpin(result.index, result.text or RewardData.Wheel[result.index].label, result.given and result.given.pet ~= nil)
		elseif disc:GetAttribute("Animating") ~= true then
			spinning = false
			resultText.Text = if result.reason == "BUSY" then "Busy, try again in a moment" else "No spins left"
			refreshWheel()
		end
	end
end)

RequestRemote:FireServer("state")
