--!nonstrict
-- TutorialClient (MIDAS, 2026-11-30): optional ~2 min first-join tutorial.
--   1. After the starter pick (and any auto-opened daily popup), a studded "Welcome!" popup
--      asks Start Tutorial / Skip. Skip marks it done on the server.
--   2. Five short steps from the real loop: Travel to the Forest -> catch a wild pet ->
--      back to your base -> pets earn Cash -> Daily Reward. Each step has an instruction card,
--      a chunky bobbing 3D arrow + ground chevron trail (world targets) and/or a pulsing ring on the HUD button,
--      and auto-advances when the game state changes (attributes / existing remotes).
--   3. "You're ready!" card; the server pays the one-time reward ($2500) and saves the flag.
-- Replay: Settings -> TUTORIAL fires ReplicatedStorage.Tutorial.Replay (BindableEvent).
-- Built with the game's DesignUI primitives (Html.panel / Html.plate / HudImages).
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local Folder = ReplicatedStorage:WaitForChild("Tutorial")
local Remotes = Folder:WaitForChild("Remotes")
local StateRemote = Remotes:WaitForChild("State") :: RemoteEvent
local RequestRemote = Remotes:WaitForChild("Request") :: RemoteEvent
local Replay = Folder:WaitForChild("Replay") :: BindableEvent
local Format = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Format"))
local GameRemotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local Core = player:WaitForChild("PlayerScripts"):WaitForChild("Client"):WaitForChild("DesignUI"):WaitForChild("Core")
local Theme = require(Core.Theme)
local Html = require(Core.Html)
local Motion = require(Core.Motion)
local Layout = require(Core.Layout)

local C, G = Theme.Colors, Theme.Grad
local INK2 = Html.INK2
local Icons = Html.Icons
local GIFT = Icons.gift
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
Html.label(wBody, { text = "Welcome to Pet Battles!", ts = 58, font = "Num", stroke = 10, strokeColor = INK2, x = 0, y = 34, w = 968, h = 70 })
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
local cashText = Html.label(fBody, { name = "Amount", text = "+$2,500", ts = 84, font = "Num", color = C.Cash, stroke = 12, x = 380, y = 50, w = 420, h = 120, ax = "Left" })
local fText = Html.label(fBody, {
	text = "Explore biomes, collect wild pets and grow your base.\nTalk to NPCs with a  !  for quests.",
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

---------------------------------------------------------------- HUD highlight (pulsing ring + blocky pointer)
local ring = Html.make("Frame", ringGui, { Name = "Ring", Visible = false, BackgroundColor3 = GOLD, BackgroundTransparency = 0.82 })
Html.make("UICorner", ring, { CornerRadius = UDim.new(0, 14) })
local ringStroke = Html.make("UIStroke", ring, { Color = GOLD, Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
local ringScale = Html.make("UIScale", ring)
Motion.loop(ringScale, { Scale = 1.08 }, 0.45, "Sine")
Motion.loop(ringStroke, { Thickness = 7, Transparency = 0.35 }, 0.45, "Sine")
Motion.loop(ring, { BackgroundTransparency = 0.95 }, 0.45, "Sine")

-- Stud-style pixel arrow (points down): dark outline layer under a gold layer, no inner seams.
local ARROW_ROWS = { { 2, 3 }, { 2, 3 }, { 2, 3 }, { 0, 7 }, { 1, 5 }, { 2, 3 }, { 3, 1 } } -- { first column, width }
local function pixelArrow(parent: Instance, cell: number, outline: number): Frame
	local size = 7 * cell + outline * 2
	local f = Html.make("Frame", parent, { Name = "Pointer", Size = UDim2.fromOffset(size, size), Visible = false })
	for layer = 1, 3 do
		for r, row in ARROW_ROWS do
			local x, y, w = outline + row[1] * cell, outline + (r - 1) * cell, row[2] * cell
			if layer == 1 then -- outline
				Html.make("Frame", f, { Position = UDim2.fromOffset(x - outline, y - outline), Size = UDim2.fromOffset(w + outline * 2, cell + outline * 2), BackgroundColor3 = INK2, BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = 1 })
			elseif layer == 2 then -- gold body
				Html.make("Frame", f, { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, cell), BackgroundColor3 = GOLD, BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = 2 })
			elseif w > cell then -- shine on the left edge, shade on the bottom of each row
				Html.make("Frame", f, { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(math.max(3, cell // 3), cell), BackgroundColor3 = Color3.fromHex("FFF1A8"), BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = 3 })
				Html.make("Frame", f, { Position = UDim2.fromOffset(x, y + cell - math.max(2, cell // 4)), Size = UDim2.fromOffset(w, math.max(2, cell // 4)), BackgroundColor3 = Color3.fromHex("E09A12"), BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = 3 })
			end
		end
	end
	return f
end
local pointerUi = pixelArrow(ringGui, 9, 4)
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

---------------------------------------------------------------- 3D guide (chunky bobbing arrow + chevron trail + highlight)
local INK3 = Color3.fromHex("2A1A0A")
local guide = Instance.new("Folder")
guide.Name = "TutorialGuide"

local function block(parent: Instance, size: Vector3, color: Color3, cf: CFrame, neon: boolean?): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size, p.Color, p.CFrame = size, color, cf
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Arrow model (built around the origin, tip at y = 0, pointing down): stepped blocks like the UI arrow.
local arrow = Instance.new("Model")
arrow.Name = "Arrow"
local arrowParts: { { part: Part, offset: CFrame } } = {}
do
	local u = 0.8 -- one "pixel"
	local depth = 1.6
	for r, row in ARROW_ROWS do
		local w = row[2] * u
		local y = (7 - r + 0.5) * u
		local cx = (row[1] + row[2] / 2 - 3.5) * u
		local off = CFrame.new(cx, y, 0)
		local p = block(arrow, Vector3.new(w, u, depth), GOLD, off)
		table.insert(arrowParts, { part = p, offset = off })
		if row[2] > 1 then -- bright top strip so every step reads as a chunky brick
			local o2 = off * CFrame.new(0, u * 0.42, 0)
			table.insert(arrowParts, { part = block(arrow, Vector3.new(w - 0.1, 0.12, depth + 0.02), Color3.fromHex("FFF1A8"), o2), offset = o2 })
		end
	end
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Shadows = GOLD, 2.5, 14, false
	light.Parent = arrowParts[1].part
	arrow.PrimaryPart = arrowParts[1].part
	arrow.Parent = guide
end
local arrowOutline = Instance.new("Highlight")
arrowOutline.Name = "Outline"
arrowOutline.FillTransparency, arrowOutline.OutlineTransparency = 1, 0
arrowOutline.OutlineColor = INK3
arrowOutline.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
arrowOutline.Adornee = arrow
arrowOutline.Parent = arrow

local marker = Instance.new("BillboardGui")
marker.Name = "TutorialDistance"
marker.AlwaysOnTop = true
marker.LightInfluence = 0
marker.Size = UDim2.fromOffset(120, 40)
marker.StudsOffset = Vector3.new(0, 7.2, 0)
marker.Adornee = arrowParts[1].part
marker.Parent = guide
local mDist = Html.label(marker, { name = "Dist", text = "", ts = 24, font = "Num", stroke = 6, strokeColor = INK2, x = 0, y = 0, w = 120, h = 40 })

-- Chevron trail on the ground (">" shapes scrolling toward the target), pooled.
local TRAIL_N, TRAIL_GAP = 16, 3.6
local trail = {}
for i = 1, TRAIL_N do
	local m = Instance.new("Model")
	m.Name = "Chevron" .. i
	local arms = {}
	for _, side in { -1, 1 } do
		table.insert(arms, { side = side, dark = block(m, Vector3.new(0.75, 0.1, 2.0), INK3, CFrame.new()), gold = block(m, Vector3.new(0.45, 0.1, 1.7), GOLD, CFrame.new(), true) })
	end
	m.Parent = guide
	trail[i] = arms
end
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

local highlight = Instance.new("Highlight")
highlight.Name = "TutorialHighlight"
highlight.FillColor, highlight.OutlineColor = GOLD, GOLD
highlight.FillTransparency, highlight.OutlineTransparency = 0.75, 0
highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
local worldTarget: any = nil -- Vector3 | Model | nil
Motion.loop(highlight, { FillTransparency = 0.92 }, 0.5, "Sine")

local function targetPosition(t: any): (Vector3?, number)
	if typeof(t) == "Vector3" then
		return t, 2
	elseif typeof(t) == "Instance" and t.Parent then
		if t:IsA("Model") then
			local cf, size = t:GetBoundingBox()
			return cf.Position, size.Y / 2 + 1.5
		elseif t:IsA("BasePart") then
			return t.Position, t.Size.Y / 2 + 1.5
		end
	end
	return nil, 0
end

local function setTrailHidden(i: number)
	for _, a in trail[i] do
		a.dark.Transparency, a.gold.Transparency = 1, 1
	end
end

local function clearGuides()
	uiTarget, worldTarget = nil, nil
	ring.Visible, pointerUi.Visible = false, false
	guide.Parent = nil
	highlight.Parent = nil
	highlight.Adornee = nil
end

local function groundY(x: number, z: number, fromY: number): number
	local hit = workspace:Raycast(Vector3.new(x, fromY + 6, z), Vector3.new(0, -40, 0), rayParams)
	return if hit then hit.Position.Y else fromY - 3
end

-- The battle and its result screen own the screen: the tutorial waits for both.
local function fighting(): boolean
	return player:GetAttribute("InBattle") == true or player:GetAttribute("BattleResult") == true
end

-- One loop places the ring over the HUD target and the arrow/trail on the world target.
RunService.RenderStepped:Connect(function()
	if not running or fighting() then
		ring.Visible, pointerUi.Visible = false, false
		if guide.Parent then
			guide.Parent = nil
		end
		return
	end
	local now = os.clock()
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
		local bob = math.abs(math.sin(now * 5)) * 12
		local vh = ringGui.AbsoluteSize.Y
		if p.Y + s.Y + 80 > vh then -- near the bottom: arrow above, pointing down
			pointerUi.Rotation = 0
			pointerUi.AnchorPoint = Vector2.new(0.5, 1)
			pointerUi.Position = UDim2.fromOffset(p.X + s.X / 2, p.Y - pad - 4 - bob)
		else -- default: arrow below the button, pointing up at it
			pointerUi.Rotation = 180
			pointerUi.AnchorPoint = Vector2.new(0.5, 0)
			pointerUi.Position = UDim2.fromOffset(p.X + s.X / 2, p.Y + s.Y + pad + 4 + bob)
		end
		pointerUi.Visible = true
	else
		ring.Visible, pointerUi.Visible = false, false
	end
	local pos, lift = targetPosition(worldTarget)
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if pos and hrp then
		if guide.Parent ~= workspace then
			guide.Parent = workspace
		end
		rayParams.FilterDescendantsInstances = { character, guide }
		-- Arrow: bobs and turns slowly above the target.
		local base = CFrame.new(pos + Vector3.new(0, lift + 0.6 + math.abs(math.sin(now * 3)) * 1.1, 0)) * CFrame.Angles(0, now * 1.6, 0)
		for _, ap in arrowParts do
			ap.part.CFrame = base * ap.offset
		end
		local d = (hrp.Position - pos).Magnitude
		mDist.Text = `{math.floor(d)}m`
		-- Trail: chevrons from the player toward the target, scrolling forward.
		local flat = Vector3.new(pos.X - hrp.Position.X, 0, pos.Z - hrp.Position.Z)
		local len = flat.Magnitude
		local dir = if len > 0.01 then flat / len else Vector3.zAxis
		local maxLen = math.min(len - 5, TRAIL_N * TRAIL_GAP)
		local phase = (now * 5) % TRAIL_GAP
		for i = 1, TRAIL_N do
			local along = 3 + (i - 1) * TRAIL_GAP + phase
			if along > maxLen then
				setTrailHidden(i)
			else
				local x, z = hrp.Position.X + dir.X * along, hrp.Position.Z + dir.Z * along
				local tip = Vector3.new(x, groundY(x, z, hrp.Position.Y) + 0.08, z)
				local fade = math.clamp(math.min((along - 3) / 2.5, (maxLen - along) / 3), 0, 1)
				for _, a in trail[i] do
					local back = CFrame.fromAxisAngle(Vector3.yAxis, math.rad(40) * a.side):VectorToWorldSpace(-dir)
					local cf = CFrame.lookAt(tip + back * 0.85, tip + back * 2)
					a.dark.CFrame = cf
					a.gold.CFrame = cf * CFrame.new(0, 0.04, 0)
					a.dark.Transparency = 1 - fade * 0.85
					a.gold.Transparency = 1 - fade * 0.95
				end
			end
		end
		if typeof(worldTarget) == "Instance" and worldTarget:IsA("Model") then
			if highlight.Adornee ~= worldTarget then
				highlight.Adornee = worldTarget
				highlight.Parent = worldTarget
			end
		end
	elseif guide.Parent then
		guide.Parent = nil
	end
end)

---------------------------------------------------------------- finding targets
local function hud(): Instance?
	local main = player.PlayerGui:FindFirstChild("PetBattles")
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
-- The travel window: the place on the road first, then its TRAVEL button once that place is chosen.
local function travelTarget(place: string): GuiObject?
	if not travelPanelOpen() then
		return nil
	end
	local g = player.PlayerGui:FindFirstChild("BiomeTeleportGui")
	local window = g and g:FindFirstChild("Window", true)
	local road, hero = window and window:FindFirstChild("Road"), window and window:FindFirstChild("Hero")
	local words = hero and hero:FindFirstChild("Words")
	local chosen = words and words:FindFirstChild("Name")
	local spot = if chosen and chosen:IsA("TextLabel") and string.lower(chosen.Text) == string.lower(place)
		then hero and hero:FindFirstChild("Go")
		else road and road:FindFirstChild(place)
	return if spot and spot:IsA("GuiObject") then spot else nil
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
local function inLobby(): boolean
	return player:GetAttribute("Zone") == "Base"
end
local function inBiome(): boolean
	local z = player:GetAttribute("Zone")
	return typeof(z) == "string" and z ~= "Base" and z ~= "Lobby" and z ~= ""
end

---------------------------------------------------------------- steps
local function battlesOn(): boolean
	return workspace:GetAttribute("BattlesEnabled") == true
end
-- How to start a battle, for the device in use: it is a hold, and a short press does nothing.
local function battleText(): string
	local input = UserInputService.PreferredInput
	local how = if input == Enum.PreferredInput.Touch
		then "hold the Interact button"
		elseif input == Enum.PreferredInput.Gamepad then "hold X"
		else "hold E"
	return `Walk up to a wild pet and {how} to battle it. Weaken it, then throw a Capsule!`
end
local cashAtStep = 0
local stepStarted = 0
local STEPS = {
	{
		title = "Travel to the Forest",
		text = "Tap TRAVEL and pick the Forest. Wild pets live out there!",
		icon = "star",
		ui = function()
			return travelTarget("Forest") or hudChild("TravelButton")
		end,
		done = inBiome,
	},
	{
		title = "Catch a wild pet",
		text = "Walk up to a wild pet to battle it. Weaken it, then throw a Capsule!",
		liveText = function()
			return if battlesOn()
				then battleText()
				else "Walk up to a wild pet and use CATCH to pick it up!"
		end,
		icon = "capsule",
		world = nearestWild,
		done = function()
			-- Battles off: wild pets are picked up and carried home instead.
			return captured or (not battlesOn() and (player:GetAttribute("CarryCount") or 0) > 0)
		end,
	},
	{
		title = "Back to your base",
		-- First Travel -> Lobby (bases live in the Lobby), then the arrow leads to the player's own base.
		text = "Your new pet went straight home! Tap TRAVEL and pick the Lobby.",
		liveText = function()
			return if inLobby()
				then "Welcome back to the Lobby! Now follow the arrow to your base."
				elseif battlesOn() then "Your new pet went straight home! Tap TRAVEL and pick the Lobby."
				else "Now carry your new pet home! Tap TRAVEL and pick the Lobby."
		end,
		icon = "pets",
		ui = function()
			if inLobby() then
				return nil
			end
			return travelTarget("Lobby") or hudChild("TravelButton")
		end,
		world = function()
			local b = inLobby() and myBase()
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
		text = "Open the calendar for free prizes every day, and spin the Lucky Wheel!",
		image = GIFT,
		ownIcon = true,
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
	if s.ownIcon then -- the picture of the very button to press
		local button = s.ui()
		local picture = button and button:FindFirstChild("Icon", true)
		if picture and picture:IsA("ImageLabel") and picture.Image ~= "" then
			stepIcon.Image = picture.Image
		end
	end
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
			local battling = fighting()
			-- The battle UI owns the screen; over a panel only the ring/pointer guides.
			local hidden = battling or travelPanelOpen() or dailyOpen()
			if hidden ~= wasHidden then
				wasHidden = hidden
				setCardVisible(not hidden)
			end
			if not battling then
				if s.liveText then
					bodyLabel.Text = s.liveText()
				end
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
			return "+$" .. Format.Commas(v)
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
	if fighting() or player:GetAttribute("MenuOpen") or player:GetAttribute("LoadingScreen") or dailyOpen() then
		return false
	end
	local starter = player.PlayerGui:FindFirstChild("StarterChoiceDesign")
	if starter and starter:IsA("ScreenGui") and starter.Enabled then
		return false
	end
	-- The game's own popups (offline earnings "Welcome back!", level up...) go first.
	local popups = player.PlayerGui:FindFirstChild("PetBattlesPopups")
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
