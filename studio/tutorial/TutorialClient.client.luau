--!nonstrict
-- TutorialClient (MIDAS, 2026-11-30): optional ~2 min first-join tutorial.
--   1. After the starter pick (and any auto-opened daily popup), a studded "Welcome!" popup
--      asks Start Tutorial / Skip. Skip marks it done on the server.
--   2. Five short steps from the real loop: Travel to the Forest -> catch a wild pet ->
--      back to your base -> pets earn Cash -> Daily Reward. Each step has an instruction card,
--      a 3D beam + bouncing pointer (world targets) and/or a pulsing ring on the HUD button,
--      and auto-advances when the game state changes (attributes / existing remotes).
--   3. "You're ready!" card; the server pays the one-time reward ($250) and saves the flag.
-- Replay: Settings -> TUTORIAL fires ReplicatedStorage.Tutorial.Replay (BindableEvent).
-- Built with the game's DesignUI primitives (Html.panel / Html.plate / HudImages).
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local Folder = ReplicatedStorage:WaitForChild("Tutorial")
local Remotes = Folder:WaitForChild("Remotes")
local StateRemote = Remotes:WaitForChild("State") :: RemoteEvent
local RequestRemote = Remotes:WaitForChild("Request") :: RemoteEvent
local Replay = Folder:WaitForChild("Replay") :: BindableEvent
local GameRemotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local Core = player:WaitForChild("PlayerScripts"):WaitForChild("Client"):WaitForChild("DesignUI"):WaitForChild("Core")
local Theme = require(Core.Theme)
local Html = require(Core.Html)
local Motion = require(Core.Motion)
local Layout = require(Core.Layout)

local C, G = Theme.Colors, Theme.Grad
local INK2 = Html.INK2
local Icons = Html.Icons
local POINTER = "rbxassetid://111917590019000" -- red pointer (tools/daily-ui), points down
local GIFT = "rbxassetid://77038472660480"
local CANVAS = Vector2.new(1920, 1080)
local GOLD = Color3.fromHex("FFD23C")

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
local openSound = makeSound("rbxassetid://9126283592", 0.35) -- Config.Sounds.open
local stepSound = makeSound("rbxassetid://9119717523", 0.5, 1.5) -- Config.Sounds.click, higher
local doneSound = makeSound("rbxassetid://1840076509", 0.55) -- Config.Sounds.captured
local finalSound = makeSound("rbxassetid://9044739323", 0.7) -- Config.Sounds.levelUp
local function play(s: Sound)
	SoundService:PlayLocalSound(s)
end

---------------------------------------------------------------- screen (same canvas as the HUD)
local gui = Instance.new("ScreenGui")
gui.Name = "TutorialGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ScreenInsets = Enum.ScreenInsets.None
gui.DisplayOrder = 45
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

-- The ring/pointer over HUD buttons lives in its own ScreenGui that copies the target's insets.
local ringGui = Instance.new("ScreenGui")
ringGui.Name = "TutorialHighlight"
ringGui.ResetOnSpawn = false
ringGui.DisplayOrder = 44
ringGui.Parent = gui.Parent

local dim = Html.make("TextButton", gui, {
	Name = "Dim", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Visible = false,
})
local root = Html.make("Frame", gui, { Name = "Root", Size = UDim2.fromScale(1, 1) })
local stage = Html.make("Frame", root, {
	Name = "Stage", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(CANVAS.X, CANVAS.Y),
})
local stageScale = Html.make("UIScale", stage)
local fits = {}
local function fit()
	local a = root.AbsoluteSize
	if a.X <= 0 or a.Y <= 0 then
		return
	end
	local s = math.min(a.X / CANVAS.X, a.Y / CANVAS.Y)
	stageScale.Scale = s
	local maxScale = if Layout.isMobile() then 1.3 else 1
	for _, f in fits do
		local room = math.min((a.X / s - 40) / f.w, (a.Y / s - 40) / f.h)
		f.scale.Scale = math.clamp(room, 0.5, maxScale)
	end
end
root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)

---------------------------------------------------------------- state
local state: any = nil
local running = false -- steps on screen
local welcomeShown = false
local stepIndex = 0
local stepToken = 0
local captured = false
local finishing = false
local pendingFinal: ((number?) -> ())? = nil

local function request(action: string)
	RequestRemote:FireServer(action)
end

---------------------------------------------------------------- popups (welcome / final)
local function makePanel(name: string, w: number, h: number, grad: any, title: string, icon: string?): any
	local holder = Html.make("Frame", stage, {
		Name = name .. "Fit", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(w, h),
	})
	local scale = Html.make("UIScale", holder)
	table.insert(fits, { holder = holder, scale = scale, w = w, h = h + 70 })
	local p = Html.panel(holder, { name = name, x = 0, y = 0, w = w, h = h, grad = grad, title = title, icon = icon })
	p.Holder = holder
	return p
end

local openPopup: any = nil
local function showPopup(p: any)
	openPopup = p
	dim.Visible = true
	dim.BackgroundTransparency = 1
	Motion.tween(dim, 0.25, { BackgroundTransparency = 0.45 })
	p:Open()
	play(openSound)
end
local function hidePopup(after: (() -> ())?)
	local p = openPopup
	openPopup = nil
	if not p then
		if after then
			after()
		end
		return
	end
	Motion.tween(p.Scale, 0.14, { Scale = 0.85 }, "In")
	Motion.tween(dim, 0.14, { BackgroundTransparency = 1 })
	task.delay(0.15, function()
		p:Close()
		if not openPopup then
			dim.Visible = false
		end
		if after then
			after()
		end
	end)
end

-- Welcome: 980 x 500, body 968 x 380
local welcome = makePanel("TutorialWelcome", 980, 500, G.Gold, "Welcome!", "star")
local wBody = welcome.Body
Html.label(wBody, { text = "Welcome to FreeAPet!", ts = 58, font = "Num", stroke = 10, strokeColor = INK2, x = 0, y = 34, w = 968, h = 70 })
Html.label(wBody, {
	text = "Want a quick tutorial? It takes about 2 minutes\nand you get a little Cash at the end!",
	ts = 26, font = "Bold", color = C.Muted, x = 40, y = 118, w = 888, h = 80, wrap = true, lineHeight = 1.1,
})
local startBtn = Html.plate(wBody, {
	name = "Start", x = 84, y = 236, w = 470, h = 108, grad = G.Green, b = 5, r = 10, sh = 6, hi = 5, lo = 8,
	text = "START TUTORIAL", ts = 38, stroke = 8, press = 5, pressScale = 0.97,
})
local skipBtn = Html.plate(wBody, {
	name = "Skip", x = 584, y = 236, w = 300, h = 108, grad = G.Grey, b = 5, r = 10, sh = 6, hi = 5, lo = 8,
	text = "SKIP", ts = 38, stroke = 8, press = 5, pressScale = 0.97,
})

-- Final: 900 x 560, body 888 x 440
local final = makePanel("TutorialDone", 900, 560, G.Green, "You're ready!", "trophy")
local fBody = final.Body
local rays = Html.icon(fBody, "fx_rays", { name = "Rays", x = 444, y = 110, w = 300, h = 300 })
rays.AnchorPoint = Vector2.new(0.5, 0.5)
rays.ImageTransparency = 0.35
rays.ImageColor3 = GOLD
local cashIcon = Html.icon(fBody, "cash", { name = "CashIcon", x = 444 - 150, y = 110, w = 140, h = 140 })
cashIcon.AnchorPoint = Vector2.new(0.5, 0.5)
local cashText = Html.label(fBody, { name = "Amount", text = "+$250", ts = 84, font = "Num", color = C.Cash, stroke = 12, x = 380, y = 50, w = 420, h = 120, ax = "Left" })
local fText = Html.label(fBody, {
	text = "Explore biomes, battle wild pets and grow your base.\nTalk to NPCs with a  !  for quests.",
	ts = 25, font = "Bold", color = C.Muted, x = 40, y = 214, w = 808, h = 80, wrap = true, lineHeight = 1.1,
})
local goBtn = Html.plate(fBody, {
	name = "Go", x = (888 - 420) / 2, y = 312, w = 420, h = 104, grad = G.Green, b = 5, r = 10, sh = 6, hi = 5, lo = 8,
	text = "LET'S GO!", ts = 42, stroke = 8, press = 5, pressScale = 0.97,
})
local raysSpin = nil

---------------------------------------------------------------- step card (top centre)
local CW, CH = 880, 196
local cardHolder = Html.make("CanvasGroup", stage, {
	Name = "StepCard", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(960, 160), Size = UDim2.fromOffset(CW, CH + 14),
	Visible = false, GroupTransparency = 1, ZIndex = 10,
})
local cardScale = Html.make("UIScale", cardHolder)
Html.box(cardHolder, { name = "Shadow", y = 10, w = CW, h = CH, bg = INK2, alpha = 0.6, r = 12, z = 0 })
local card = Html.box(cardHolder, { name = "Face", w = CW, h = CH, bg = Html.GLASS, alpha = Html.GLASS_ALPHA, r = 12, z = 1 })
local header = Html.box(card, { name = "Header", x = 6, y = 6, w = CW - 12, h = 62, grad = G.Gold, r = 8, z = 2 })
Html.studs(header, UDim.new(0, 8))
Html.box(header, { name = "Line", pos = UDim2.new(0, 0, 1, -5), size = UDim2.new(1, 0, 0, 5), bg = INK2, z = 3 })
local stepLabel = Html.label(header, { name = "Step", text = "STEP 1/5", ts = 22, font = "Num", stroke = 6, strokeColor = INK2, x = 20, y = 4, w = 150, h = 50, ax = "Left", z = 4 })
local titleLabel = Html.label(header, { name = "Title", text = "", ts = 32, font = "Num", stroke = 8, strokeColor = INK2, x = 160, y = 2, w = 520, h = 54, ax = "Left", z = 4 })
local dots = {}
for i = 1, 5 do
	local d = Html.box(header, { name = "Dot" .. i, x = CW - 12 - 30 - (5 - i) * 30, y = 20, w = 20, h = 20, bg = INK2, alpha = 0.55, z = 4 })
	Html.corner(d, UDim.new(0.5, 0))
	dots[i] = d
end
Html.box(card, { name = "Border", w = CW, h = CH, r = 12, b = 6, bc = INK2, z = 8 })
local iconHolder = Html.make("Frame", card, { Name = "IconHolder", Position = UDim2.fromOffset(24, 80), Size = UDim2.fromOffset(100, 100), ZIndex = 3 })
local stepIcon = Html.make("ImageLabel", iconHolder, { Name = "Icon", Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Fit, ZIndex = 3 })
local bodyLabel = Html.label(card, {
	name = "Text", text = "", ts = 23, font = "Bold", x = 140, y = 80, w = CW - 140 - 250, h = 100, ax = "Left", wrap = true, lineHeight = 1.05, z = 3,
})
local skipTut = Html.plate(card, {
	name = "SkipTutorial", x = CW - 24 - 214, y = 104, w = 214, h = 62, grad = G.Grey, b = 4, r = 10, sh = 4, hi = 4, lo = 6, stud = false,
	text = "SKIP TUTORIAL", ts = 20, stroke = 5, hitY = 20, press = 4, pressScale = 0.97,
})
local check = Html.icon(card, "check", { name = "Check", x = 24 + 50, y = 80 + 50, w = 120, h = 120, z = 9 })
check.AnchorPoint = Vector2.new(0.5, 0.5)
check.Visible = false
Html.bob(iconHolder, 2.2, 6)

---------------------------------------------------------------- HUD highlight (pulsing ring + pointer)
local ring = Html.make("Frame", ringGui, { Name = "Ring", Visible = false, BackgroundColor3 = GOLD, BackgroundTransparency = 0.82 })
Html.make("UICorner", ring, { CornerRadius = UDim.new(0, 14) })
local ringStroke = Html.make("UIStroke", ring, { Color = GOLD, Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
local ringScale = Html.make("UIScale", ring)
local pointerUi = Html.make("ImageLabel", ringGui, { Name = "Pointer", Image = POINTER, Size = UDim2.fromOffset(46, 52), AnchorPoint = Vector2.new(0.5, 1), Visible = false, ScaleType = Enum.ScaleType.Fit })
Motion.loop(ringScale, { Scale = 1.08 }, 0.45, "Sine")
Motion.loop(ringStroke, { Thickness = 7, Transparency = 0.35 }, 0.45, "Sine")
Motion.loop(ring, { BackgroundTransparency = 0.95 }, 0.45, "Sine")
local uiTarget: GuiObject? = nil

local function visibleChain(g: GuiObject): boolean
	local a: Instance? = g
	while a and a:IsA("GuiObject") do
		if not a.Visible then
			return false
		end
		a = a.Parent
	end
	local sg = g:FindFirstAncestorWhichIsA("ScreenGui")
	return sg ~= nil and sg.Enabled
end

---------------------------------------------------------------- 3D guide (beam + bouncing pointer + highlight)
local anchor = Instance.new("Part")
anchor.Name = "TutorialTarget"
anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
anchor.Transparency = 1
anchor.Size = Vector3.new(0.2, 0.2, 0.2)
local a1 = Instance.new("Attachment")
a1.Parent = anchor
local a0 = Instance.new("Attachment")
a0.Name = "TutorialFrom"
local beam = Instance.new("Beam")
beam.Attachment0, beam.Attachment1 = a0, a1
beam.Color = ColorSequence.new(Color3.fromHex("FFE066"), GOLD)
beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.85), NumberSequenceKeypoint.new(0.15, 0.25), NumberSequenceKeypoint.new(0.85, 0.25), NumberSequenceKeypoint.new(1, 0.7) })
beam.Width0, beam.Width1 = 0.9, 0.9
beam.LightEmission, beam.LightInfluence = 0.6, 0
beam.FaceCamera = true
beam.Segments = 24
beam.CurveSize0, beam.CurveSize1 = 4, -4
beam.Parent = anchor
local marker = Instance.new("BillboardGui")
marker.Name = "TutorialMarker"
marker.AlwaysOnTop = true
marker.LightInfluence = 0
marker.Size = UDim2.fromOffset(110, 150)
marker.StudsOffset = Vector3.new(0, 5, 0)
marker.Adornee = anchor
local mPointer = Html.make("ImageLabel", marker, { Name = "Pointer", Image = POINTER, Size = UDim2.fromOffset(74, 84), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), ScaleType = Enum.ScaleType.Fit })
local mDist = Html.label(marker, { name = "Dist", text = "", ts = 22, font = "Num", stroke = 6, x = 0, y = 92, w = 110, h = 34 })
local highlight = Instance.new("Highlight")
highlight.Name = "TutorialHighlight"
highlight.FillColor, highlight.OutlineColor = GOLD, GOLD
highlight.FillTransparency, highlight.OutlineTransparency = 0.75, 0
highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
local worldTarget: any = nil -- Vector3 | Model | nil
Motion.loop(mPointer, { Position = UDim2.new(0.5, 0, 0, 14) }, 0.42, "Sine")
Motion.loop(highlight, { FillTransparency = 0.92 }, 0.5, "Sine")

local function targetPosition(t: any): Vector3?
	if typeof(t) == "Vector3" then
		return t
	elseif typeof(t) == "Instance" and t.Parent then
		if t:IsA("Model") then
			return t:GetPivot().Position
		elseif t:IsA("BasePart") then
			return t.Position
		end
	end
	return nil
end

local function clearGuides()
	uiTarget, worldTarget = nil, nil
	ring.Visible, pointerUi.Visible = false, false
	anchor.Parent = nil
	highlight.Parent = nil
	highlight.Adornee = nil
end

-- One loop places the ring over the HUD target and the beam/pointer on the world target.
RunService.RenderStepped:Connect(function()
	if not running or player:GetAttribute("InBattle") then
		ring.Visible, pointerUi.Visible = false, false
		if anchor.Parent then
			anchor.Parent = nil
		end
		return
	end
	local t = uiTarget
	if t and t.Parent and visibleChain(t) then
		local sg = t:FindFirstAncestorWhichIsA("ScreenGui")
		if sg then
			ringGui.IgnoreGuiInset, ringGui.ScreenInsets = sg.IgnoreGuiInset, sg.ScreenInsets
		end
		-- AbsolutePosition is in inset space; offsets are relative to this gui's own corner.
		local p, s = t.AbsolutePosition - ringGui.AbsolutePosition, t.AbsoluteSize
		local pad = 8
		ring.Position = UDim2.fromOffset(p.X - pad, p.Y - pad)
		ring.Size = UDim2.fromOffset(s.X + pad * 2, s.Y + pad * 2)
		ring.Visible = true
		local bob = math.sin(os.clock() * 7) * 6
		local vh = ringGui.AbsoluteSize.Y
		if p.Y + s.Y + 70 > vh then -- near the bottom: pointer above, pointing down
			pointerUi.Rotation = 0
			pointerUi.AnchorPoint = Vector2.new(0.5, 1)
			pointerUi.Position = UDim2.fromOffset(p.X + s.X / 2, p.Y - pad - 6 + bob)
		else -- default: pointer below the button, pointing up at it
			pointerUi.Rotation = 180
			pointerUi.AnchorPoint = Vector2.new(0.5, 0)
			pointerUi.Position = UDim2.fromOffset(p.X + s.X / 2, p.Y + s.Y + pad + 6 - bob)
		end
		pointerUi.Visible = true
	else
		ring.Visible, pointerUi.Visible = false, false
	end
	local pos = targetPosition(worldTarget)
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if pos and hrp then
		anchor.CFrame = CFrame.new(pos)
		if a0.Parent ~= hrp then
			a0.Parent = hrp
			a0.Position = Vector3.new(0, -2.4, 0)
		end
		if anchor.Parent ~= workspace then
			anchor.Parent = workspace
			marker.Parent = anchor
		end
		local d = (hrp.Position - pos).Magnitude
		mDist.Text = `{math.floor(d)}m`
		beam.Enabled = d > 9
		marker.Enabled = true
		if typeof(worldTarget) == "Instance" and worldTarget:IsA("Model") then
			if highlight.Adornee ~= worldTarget then
				highlight.Adornee = worldTarget
				highlight.Parent = worldTarget
			end
		end
	elseif anchor.Parent then
		anchor.Parent = nil
	end
end)

---------------------------------------------------------------- finding targets
local function hud(): Instance?
	local main = player.PlayerGui:FindFirstChild("FreeAPet")
	return main and main:FindFirstChild("HUD", true)
end
local function hudChild(name: string): GuiObject?
	local h = hud()
	local c = h and h:FindFirstChild(name)
	return if c and c:IsA("GuiObject") then c else nil
end
local function travelPanelOpen(): (boolean, Instance?)
	local g = player.PlayerGui:FindFirstChild("BiomeTeleportGui")
	local d = g and g:FindFirstChild("Dim", true)
	return d ~= nil and d.Visible, d
end
local function forestCard(): GuiObject?
	local open, d = travelPanelOpen()
	if not open or not d then
		return nil
	end
	for _, l in d:GetDescendants() do
		if l:IsA("TextLabel") and l.Name == "Title" and string.upper(l.Text) == "FOREST" then
			local cardFrame = l:FindFirstAncestorWhichIsA("Frame")
			while cardFrame and cardFrame.Parent and cardFrame.Parent.Name ~= "Cards" do
				cardFrame = cardFrame.Parent:IsA("GuiObject") and cardFrame.Parent or nil
			end
			return cardFrame
		end
	end
	return nil
end
local function dailyOpen(): boolean
	local g = player.PlayerGui:FindFirstChild("DailyRewardGui")
	local d = g and g:FindFirstChild("Dim")
	return d ~= nil and d.Visible
end
local function nearestWild(): Model?
	local folder = workspace:FindFirstChild("Animals")
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not folder or not hrp then
		return nil
	end
	local best, bestD = nil, math.huge
	for _, m in folder:GetChildren() do
		if m:IsA("Model") and m:GetAttribute("State") == "Wild" and m:GetAttribute("OwnerUserId") == nil then
			local d = (m:GetPivot().Position - hrp.Position).Magnitude
			if d < bestD then
				best, bestD = m, d
			end
		end
	end
	return best
end
local function myBase(): Model?
	local idx = player:GetAttribute("PlotIndex")
	local map = workspace:FindFirstChild("Map")
	local bases = map and map:FindFirstChild("Bases")
	local b = bases and idx and bases:FindFirstChild("Base_" .. tostring(idx))
	return if b and b:IsA("Model") then b else nil
end
local function inBiome(): boolean
	local z = player:GetAttribute("Zone")
	return typeof(z) == "string" and z ~= "Base" and z ~= "Lobby" and z ~= ""
end

---------------------------------------------------------------- steps
local cashAtStep = 0
local stepStarted = 0
local STEPS = {
	{
		title = "Travel to the Forest",
		text = "Tap TRAVEL and pick the Forest. Wild pets live out there!",
		icon = "star",
		ui = function()
			return forestCard() or hudChild("TravelButton")
		end,
		done = inBiome,
	},
	{
		title = "Catch a wild pet",
		text = "Walk up to a wild pet to battle it. Weaken it, then throw a Capsule!",
		icon = "capsule",
		world = nearestWild,
		done = function()
			return captured
		end,
	},
	{
		title = "Back to your base",
		text = "Your new pet went straight home. Follow the arrow to your base!",
		icon = "pets",
		world = function()
			local b = myBase()
			return b and b:GetPivot().Position + Vector3.new(0, 1, 0)
		end,
		done = function()
			return player:GetAttribute("InOwnBase") == true
		end,
	},
	{
		title = "Pets earn Cash",
		text = "Every pet in your base makes Cash each second. Watch it grow!",
		icon = "cash",
		ui = function()
			return hudChild("CashBlock")
		end,
		enter = function()
			cashAtStep = player:GetAttribute("Cash") or 0
		end,
		done = function()
			return os.clock() - stepStarted > 3.5 and (player:GetAttribute("Cash") or 0) > cashAtStep
		end,
	},
	{
		title = "Daily Reward",
		text = "Open the gift for free prizes every day, and spin the Lucky Wheel!",
		image = GIFT,
		ui = function()
			return hudChild("MIDAS_Daily")
		end,
		done = dailyOpen,
	},
}

local function setCardVisible(on: boolean)
	if on then
		if not cardHolder.Visible then
			cardHolder.Visible = true
			cardHolder.GroupTransparency = 1
			cardHolder.Position = UDim2.fromOffset(960, 132)
			cardScale.Scale = 0.92
		end
		Motion.tween(cardHolder, 0.35, { GroupTransparency = 0, Position = UDim2.fromOffset(960, 160) }, "Back")
		Motion.tween(cardScale, 0.35, { Scale = 1 }, "Back")
	else
		Motion.tween(cardHolder, 0.2, { GroupTransparency = 1, Position = UDim2.fromOffset(960, 140) }, "In").Completed:Once(function()
			if cardHolder.GroupTransparency >= 0.99 then
				cardHolder.Visible = false
			end
		end)
	end
end

local function stopTutorial()
	running = false
	stepToken += 1
	clearGuides()
	setCardVisible(false)
	ContextActionService:UnbindAction("TutorialSkip")
end

local finish
local function showStep(i: number)
	stepIndex = i
	stepToken += 1
	local token = stepToken
	local s = STEPS[i]
	clearGuides()
	check.Visible = false
	stepLabel.Text = `STEP {i}/{#STEPS}`
	titleLabel.Text = s.title
	bodyLabel.Text = s.text
	stepIcon.Image = s.image or Icons[s.icon] or ""
	Html.grad(header, G.Gold[1], G.Gold[2])
	for k, d in dots do
		d.BackgroundColor3 = if k < i then C.Ok elseif k == i then C.White else INK2
		d.BackgroundTransparency = if k <= i then 0 else 0.55
	end
	stepStarted = os.clock()
	if s.enter then
		s.enter()
	end
	-- Slide the new card in (a small drop + pop).
	cardHolder.Position = UDim2.fromOffset(960, 136)
	cardHolder.GroupTransparency = 0.6
	cardScale.Scale = 0.94
	setCardVisible(true)
	play(stepSound)

	task.spawn(function()
		local wasHidden = false
		while running and token == stepToken do
			local battling = player:GetAttribute("InBattle") == true
			-- The battle UI owns the screen; over a panel only the ring/pointer guides.
			local hidden = battling or travelPanelOpen() or dailyOpen()
			if hidden ~= wasHidden then
				wasHidden = hidden
				setCardVisible(not hidden)
			end
			if not battling then
				uiTarget = if s.ui then s.ui() else nil
				worldTarget = if s.world then s.world() else nil
				if os.clock() - stepStarted > 0.8 and s.done() then
					break
				end
			end
			task.wait(0.2)
		end
		if not running or token ~= stepToken then
			return
		end
		-- Step complete: green header + check pop, then the next step.
		clearGuides()
		Html.grad(header, G.GreenB[1], G.GreenB[2])
		dots[i].BackgroundColor3 = C.Ok
		check.Visible = true
		check.Size = UDim2.fromOffset(40, 40)
		Motion.tween(check, 0.3, { Size = UDim2.fromOffset(120, 120) }, "Back")
		Motion.bump(cardScale, 1.04, 0.25)
		play(doneSound)
		task.wait(1.1)
		if not running or token ~= stepToken then
			return
		end
		if i < #STEPS then
			showStep(i + 1)
		else
			finish()
		end
	end)
end

local function showFinal(given: number?)
	if given and given > 0 then
		cashText.Text = "+$0"
		cashText.Visible, cashIcon.Visible, rays.Visible = true, true, true
		fText.Position = UDim2.fromOffset(40, 214)
	else
		cashText.Visible, cashIcon.Visible, rays.Visible = false, false, false
		fText.Position = UDim2.fromOffset(40, 90)
	end
	showPopup(final)
	play(finalSound)
	if raysSpin then
		raysSpin:Cancel()
	end
	rays.Rotation = 0
	raysSpin = Motion.spin(rays, 9)
	if given and given > 0 then
		Motion.countTo(cashText, 0, given, 0.9, function(v)
			return "+$" .. tostring(math.floor(v))
		end)
	end
end

function finish()
	stopTutorial()
	finishing = true
	local shown = false
	pendingFinal = function(given)
		if shown then
			return
		end
		shown = true
		pendingFinal = nil
		finishing = false
		showFinal(given)
	end
	request("complete")
	task.delay(3, function()
		if pendingFinal then
			pendingFinal(nil)
		end
	end)
end

local function startTutorial()
	if running then
		return
	end
	running = true
	captured = false
	request("start")
	ContextActionService:BindActionAtPriority("TutorialSkip", function(_, inputState)
		if inputState == Enum.UserInputState.Begin and running and not openPopup then
			stopTutorial()
			request("skip")
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, 3100, Enum.KeyCode.ButtonSelect)
	showStep(1)
end

---------------------------------------------------------------- buttons
startBtn.Activated:Connect(function()
	hidePopup(startTutorial)
end)
skipBtn.Activated:Connect(function()
	request("skip")
	hidePopup()
end)
skipTut.Activated:Connect(function()
	if running then
		stopTutorial()
		request("skip")
	end
end)
goBtn.Activated:Connect(function()
	if raysSpin then
		raysSpin:Cancel()
		raysSpin = nil
	end
	hidePopup()
end)

---------------------------------------------------------------- game signals
GameRemotes.Get("Battle").OnClientEvent:Connect(function(view)
	if type(view) == "table" and view.result == "captured" then
		captured = true
	end
end)
GameRemotes.Get("StarterResult").OnClientEvent:Connect(function()
	task.delay(1, request, "state")
end)
Replay.Event:Connect(function()
	if running or openPopup or finishing then
		return
	end
	welcomeShown = true
	startTutorial()
end)

-- The welcome waits for a quiet screen: starter picked, no battle, no daily popup, no menu.
local function screenIsFree(): boolean
	if player:GetAttribute("InBattle") or player:GetAttribute("MenuOpen") or dailyOpen() then
		return false
	end
	local starter = player.PlayerGui:FindFirstChild("StarterChoiceDesign")
	if starter and starter:IsA("ScreenGui") and starter.Enabled then
		return false
	end
	-- The game's own popups (offline earnings "Welcome back!", level up...) go first.
	local popups = player.PlayerGui:FindFirstChild("FreeAPetPopups")
	local popup = popups and popups:FindFirstChild("Popup", true)
	if popup and popup:IsA("GuiObject") and popup.Visible then
		return false
	end
	local open = travelPanelOpen()
	return not open
end

local waiting = false
local function maybeWelcome()
	if waiting or welcomeShown or running or not state or state.done or not state.starterDone then
		return
	end
	waiting = true
	task.spawn(function()
		task.wait(2.5)
		local quiet = 0
		while state and not state.done and not welcomeShown and not running do
			quiet = if screenIsFree() then quiet + 0.25 else 0
			if quiet >= 1.5 then
				welcomeShown = true
				showPopup(welcome)
				break
			end
			task.wait(0.25)
		end
		waiting = false
	end)
end

StateRemote.OnClientEvent:Connect(function(view)
	state = view
	if pendingFinal and view.done then
		pendingFinal(view.given)
	end
	maybeWelcome()
end)

fit()
request("state")
