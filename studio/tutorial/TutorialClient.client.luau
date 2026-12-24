--!nonstrict
-- TutorialClient: the first minutes of the game, taught while playing.
--   After the first pet, one question: START TUTORIAL or SKIP. Then a thin bar at the top says ONE short thing,
--   a soft outline glides to the button that matters, small dots on the ground lead to the pet. Skip is always there.
--   Steps: Travel to the Forest, find an Acorn Squirrel, battle it and catch it when it is weak, then see it
--   in Pets and equip it. That is the end.
--   Afterwards, a few one-time tips appear only when their moment comes (Trade, PvP, the Desert...).
-- Every step is a `view`: it reads the game a few times a second and answers what to say and where to point, so
-- leaving the path (closing a window, losing a fight, going back) never breaks it.
-- Server: ServerScriptService.TutorialServer (saved flags, reward). Replay: Settings > TUTORIAL.
local ContextActionService = game:GetService("ContextActionService")
local PathfindingService = game:GetService("PathfindingService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Folder = ReplicatedStorage:WaitForChild("Tutorial")
local TutorialRemotes = Folder:WaitForChild("Remotes")
local StateRemote = TutorialRemotes:WaitForChild("State") :: RemoteEvent
local RequestRemote = TutorialRemotes:WaitForChild("Request") :: RemoteEvent
local Replay = Folder:WaitForChild("Replay") :: BindableEvent
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared:WaitForChild("Format"))
local GameRemotes = require(Shared:WaitForChild("Remotes"))
local Species = require(Shared:WaitForChild("Config")).Species
local TabletData = require(player:WaitForChild("PlayerScripts"):WaitForChild("Client"):WaitForChild("UI"):WaitForChild("TabletData"))

local Core = player:WaitForChild("PlayerScripts"):WaitForChild("Client"):WaitForChild("DesignUI"):WaitForChild("Core")
local Theme = require(Core.Theme)
local Html = require(Core.Html)
local Icons = Html.Icons
local Motion = require(Core.Motion)
local Juice = require(Core.Juice)
local PetStage = require(Core.PetStage)

local WHITE = Color3.new(1, 1, 1)
local WARM = Color3.fromHex("FFE9A8")
local AMBER = Color3.fromHex("FFB52E") -- reads on grass, sand and snow alike
local GREEN = Color3.fromHex("8CF25A")
local INK = Color3.fromHex("100D19")
local KEYWORD = "#FFD86B"

local function make(class: string, parent: Instance?, props: any): any
	local i = Instance.new(class)
	if i:IsA("GuiObject") then
		i.BorderSizePixel = 0
	end
	for k, v in props do
		(i :: any)[k] = v
	end
	i.Parent = parent
	return i
end
local function request(action: string, detail: any?)
	RequestRemote:FireServer(action, detail)
end

---------------------------------------------------------------- sounds (quiet)
local uiGroup = SoundService:FindFirstChild("UI")
local function sound(id: string, volume: number, speed: number?): () -> ()
	local s = make("Sound", nil, { SoundId = id, Volume = volume, PlaybackSpeed = speed or 1 })
	if uiGroup and uiGroup:IsA("SoundGroup") then
		s.SoundGroup = uiGroup
	end
	s.Parent = SoundService
	return function()
		SoundService:PlayLocalSound(s)
	end
end
local softSound = sound("rbxassetid://9119717523", 0.25, 1.5)
local doneSound = sound("rbxassetid://1840076509", 0.35, 1.1)
local finalSound = sound("rbxassetid://9044739323", 0.55)

---------------------------------------------------------------- the bar
local gui = make("ScreenGui", playerGui, {
	Name = "TutorialGui", ResetOnSpawn = false, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.None,
	DisplayOrder = 46, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
local FACE_H, BAR_H, TEXT_X, SKIP_W = 50, 70, 54, 66
local bar = make("CanvasGroup", gui, {
	Name = "Bar", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 70), Size = UDim2.fromOffset(300, BAR_H),
	BackgroundTransparency = 1, GroupTransparency = 1, Visible = false,
})
local barScale = make("UIScale", bar, {})
local face = make("Frame", bar, {
	Name = "Face", Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 0, FACE_H), BackgroundColor3 = INK, BackgroundTransparency = 0.06,
})
make("UICorner", face, { CornerRadius = UDim.new(1, 0) })
local edge = make("UIStroke", face, { Color = WHITE, Transparency = 0.82, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
local icon = make("ImageLabel", face, {
	Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 30, 0.5, 0), Size = UDim2.fromOffset(34, 34),
	BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit,
})
local iconScale = make("UIScale", icon, {})
local window = make("Frame", face, {
	Name = "Words", Position = UDim2.fromOffset(TEXT_X, 0), Size = UDim2.new(1, -TEXT_X - SKIP_W, 1, 0), BackgroundTransparency = 1, ClipsDescendants = true,
})
local function words(): TextLabel
	return make("TextLabel", window, {
		Size = UDim2.new(0, 900, 1, 0), BackgroundTransparency = 1, RichText = true, Text = "", TextSize = 21, TextColor3 = WHITE,
		FontFace = Theme.Fonts.Bold, TextXAlignment = Enum.TextXAlignment.Left, TextTransparency = 1,
	})
end
local lineA, lineB = words(), words()
local divider = make("Frame", face, {
	Name = "Divider", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(1, -SKIP_W, 0.5, 0), Size = UDim2.fromOffset(1, 22),
	BackgroundColor3 = WHITE, BackgroundTransparency = 0.82,
})
local skip = make("TextButton", face, {
	Name = "Skip", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, SKIP_W, 1, 0), BackgroundTransparency = 1,
	Text = "Skip", TextSize = 17, TextColor3 = Color3.fromHex("B9B6C9"), FontFace = Theme.Fonts.Bold, AutoButtonColor = false, Selectable = false,
})
skip.MouseEnter:Connect(function()
	skip.TextColor3 = WHITE
end)
skip.MouseLeave:Connect(function()
	skip.TextColor3 = Color3.fromHex("B9B6C9")
end)
local STEP_COUNT = 4
local dashes = make("Frame", bar, {
	Name = "Progress", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, FACE_H + 9), Size = UDim2.fromOffset(STEP_COUNT * 18, 4), BackgroundTransparency = 1,
})
local fills = {}
for i = 1, STEP_COUNT do
	local track = make("Frame", dashes, { Position = UDim2.fromOffset((i - 1) * 18 + 2, 0), Size = UDim2.fromOffset(14, 4), BackgroundColor3 = INK, BackgroundTransparency = 0.35 })
	make("UICorner", track, { CornerRadius = UDim.new(1, 0) })
	local fill = make("Frame", track, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE })
	make("UICorner", fill, { CornerRadius = UDim.new(1, 0) })
	fills[i] = fill
end

local shown, barY, saidText = false, 70, ""
local function screenSize(): Vector2
	return gui.AbsoluteSize
end
local function fit()
	local v = screenSize()
	if v.X > 0 then
		barScale.Scale = math.clamp(math.min(v.X / 1180, v.Y / 690), 0.8, 1.3)
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()

local function showBar(on: boolean)
	if on == shown then
		return
	end
	shown = on
	if on then
		bar.Visible = true
		bar.Position = UDim2.new(0.5, 0, 0, barY - 14)
		Motion.tween(bar, 0.4, { GroupTransparency = 0, Position = UDim2.new(0.5, 0, 0, barY) }, "Quart")
	else
		Motion.tween(bar, 0.22, { GroupTransparency = 1, Position = UDim2.new(0.5, 0, 0, barY - 10) }, "Quad").Completed:Once(function()
			if not shown then
				bar.Visible = false
			end
		end)
	end
end
local function moveBar(y: number)
	y = math.floor(y + 0.5)
	if y == barY then
		return
	end
	barY = y
	if shown then
		Motion.tween(bar, 0.4, { Position = UDim2.new(0.5, 0, 0, y) }, "Quart")
	end
end
-- *word* = the word to look for on the screen.
local function rich(text: string): string
	return (text:gsub("%*(.-)%*", `<font color="{KEYWORD}">%1</font>`))
end
local function say(text: string, image: string?)
	if image and image ~= "" and icon.Image ~= image then
		icon.Image = image
		iconScale.Scale = 0.7
		Motion.tween(iconScale, 0.35, { Scale = 1 }, "Back")
	end
	if text == saidText then
		return
	end
	saidText = text
	lineA, lineB = lineB, lineA
	lineA.Text = rich(text)
	local wide = math.ceil(lineA.TextBounds.X / barScale.Scale)
	local size = UDim2.fromOffset(TEXT_X + wide + (if skip.Visible then 20 + SKIP_W else 26), BAR_H)
	if shown then
		lineA.Position = UDim2.fromOffset(0, 14)
		Motion.tween(lineB, 0.16, { TextTransparency = 1, Position = UDim2.fromOffset(0, -12) }, "Quad")
		Motion.tween(lineA, 0.3, { TextTransparency = 0, Position = UDim2.fromOffset(0, 0) }, "Quart", 0.08)
		Motion.tween(bar, 0.35, { Size = size }, "Quart")
	else
		lineB.TextTransparency = 1
		lineA.TextTransparency, lineA.Position = 0, UDim2.new()
		bar.Size = size
	end
end
-- The small button at the end: "Skip", "OK" or none.
local function button(text: string?)
	skip.Visible, divider.Visible = text ~= nil, text ~= nil
	skip.Text = text or ""
	window.Size = UDim2.new(1, -TEXT_X - (if text then SKIP_W else 8), 1, 0)
end
local function progress(done: number)
	for i, fill in fills do
		Motion.tween(fill, 0.35, { Size = UDim2.fromScale(if i <= done then 1 else 0, 1) }, "Quart")
	end
end

---------------------------------------------------------------- the outline that glides between buttons
local guideGui = make("ScreenGui", playerGui, {
	Name = "TutorialGuide", ResetOnSpawn = false, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = 45,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
local function outline(name: string, thickness: number, color: Color3): (Frame, UIStroke, UICorner)
	local f = make("Frame", guideGui, { Name = name, BackgroundTransparency = 1, Visible = false })
	local c = make("UICorner", f, { CornerRadius = UDim.new(0, 12) })
	local s = make("UIStroke", f, { Color = color, Thickness = thickness, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	return f, s, c
end
local halo, haloStroke, haloCorner = outline("Halo", 9, WARM)
local ring, ringStroke, ringCorner = outline("Ring", 3, WHITE)
local wave, waveStroke, waveCorner = outline("Wave", 2, WHITE)
local focus: any = nil -- GuiObject | { GuiObject } (drawn around all of them) | nil
local focusAt, focusAlpha = 0, 0
local current: { number }? = nil -- x, y, w, h now on screen

local function onScreen(g: GuiObject): boolean
	local a: Instance? = g
	while a and a:IsA("GuiObject") do
		if not a.Visible then
			return false
		end
		a = a.Parent
	end
	local sg = g:FindFirstAncestorWhichIsA("ScreenGui")
	return sg ~= nil and sg.Enabled and g.AbsoluteSize.X > 2
end
local function rectOf(t: any): { number }?
	local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
	for _, g in if type(t) == "table" then t else { t } do
		if not g.Parent or not onScreen(g) then
			return nil
		end
		local p, s = g.AbsolutePosition - guideGui.AbsolutePosition, g.AbsoluteSize
		if g:IsA("TextLabel") and g.TextXAlignment == Enum.TextXAlignment.Left then
			s = Vector2.new(math.min(s.X, g.TextBounds.X), s.Y)
		end
		x0, y0, x1, y1 = math.min(x0, p.X), math.min(y0, p.Y), math.max(x1, p.X + s.X), math.max(y1, p.Y + s.Y)
	end
	return { x0 - 6, y0 - 6, x1 - x0 + 12, y1 - y0 + 12 }
end
local function put(f: Frame, c: UICorner, r: { number }, grow: number)
	f.Position = UDim2.fromOffset(r[1] - grow, r[2] - grow)
	f.Size = UDim2.fromOffset(r[3] + grow * 2, r[4] + grow * 2)
	c.CornerRadius = UDim.new(0, math.min(14, r[4] * 0.3) + grow)
end
local function pointAt(t: any)
	local same = t == focus or (type(t) == "table" and type(focus) == "table" and t[1] == focus[1])
	if not same then
		focusAt = os.clock()
	end
	focus = t
end

local function drawFocus(dt: number)
	local goal = focus and rectOf(focus)
	if goal then
		local now = current
		if not now or focusAlpha < 0.02 then
			now = { goal[1] - 16, goal[2] - 16, goal[3] + 32, goal[4] + 32 }
		end
		local k = if Motion.Reduced then 1 else 1 - math.exp(-dt * 13)
		for i = 1, 4 do
			now[i] += (goal[i] - now[i]) * k
		end
		current = now
	end
	focusAlpha += ((if goal then 1 else 0) - focusAlpha) * (1 - math.exp(-dt * 11))
	local visible = focusAlpha > 0.02 and current ~= nil
	ring.Visible, halo.Visible, wave.Visible = visible, visible, visible and not Motion.Reduced
	if not visible then
		return
	end
	local r = current :: { number }
	local time = os.clock() - focusAt
	local breath = 0.5 + 0.5 * math.sin(time * 3.2)
	put(ring, ringCorner, r, 0)
	put(halo, haloCorner, r, 3)
	ringStroke.Transparency = 1 - focusAlpha * (0.8 + 0.2 * breath)
	haloStroke.Transparency = 1 - focusAlpha * (0.14 + 0.16 * breath)
	-- A slow wave leaves the button; it comes more often for someone who has been looking for a while.
	local period = if time > 9 then 1.1 else 2.2
	local w = (time % period) / period
	put(wave, waveCorner, r, w * 20)
	waveStroke.Transparency = 1 - focusAlpha * 0.55 * (1 - w) ^ 2
end

---------------------------------------------------------------- the way in the world: dots on the ground, a small pin, a thin outline
local DOTS, GAP, REACH = 13, 3.6, 46
local world = make("Folder", nil, { Name = "TutorialDots" })
local dots: { Part } = {}
for i = 1, DOTS do
	dots[i] = make("Part", world, {
		Name = "Dot", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.08, 0.75, 0.75), Color = AMBER, Material = Enum.Material.Neon,
		Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1,
	})
end
local lit = make("Highlight", nil, {
	Name = "TutorialOutline", FillTransparency = 1, OutlineColor = WHITE, OutlineTransparency = 0.15, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
})
local pin = make("Frame", guideGui, { Name = "Pin", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(13, 13), BackgroundColor3 = WHITE, Visible = false })
make("UICorner", pin, { CornerRadius = UDim.new(1, 0) })
local pinEdge = make("UIStroke", pin, { Color = INK, Thickness = 3, Transparency = 0.25 })
local pinText = make("TextLabel", pin, {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 5), Size = UDim2.fromOffset(80, 18), BackgroundTransparency = 1,
	Text = "", TextSize = 16, TextColor3 = WHITE, FontFace = Theme.Fonts.Bold,
})
local pinTextEdge = make("UIStroke", pinText, { Color = INK, Thickness = 2, Transparency = 0.25 })
local pinAlpha, pinPos = 0, nil :: Vector2?

local goalThing: any = nil -- Vector3 | Model | nil
local route: { Vector3 } = {}
local routeBusy, routeAt, routeGoal = false, 0, nil :: Vector3?
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

local function rootPart(): BasePart?
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end
local function placeOf(t: any): (Vector3?, number)
	if typeof(t) == "Vector3" then
		return t, 4
	elseif typeof(t) == "Instance" and t.Parent and t:IsA("Model") then
		local cf, size = t:GetBoundingBox()
		return cf.Position, size.Y / 2 + 1.6
	end
	return nil, 0
end
-- Around walls and rocks when a way is known; a straight line until then.
local function findRoute(from: Vector3, to: Vector3)
	if routeBusy or (os.clock() - routeAt < 1.2 and routeGoal and (routeGoal - to).Magnitude < 8) then
		return
	end
	routeBusy, routeAt, routeGoal = true, os.clock(), to
	task.spawn(function()
		local path = PathfindingService:CreatePath({ AgentRadius = 2, AgentCanJump = true, WaypointSpacing = 5 })
		local ok = pcall(function()
			path:ComputeAsync(from, to)
		end)
		local found = {}
		if ok and path.Status == Enum.PathStatus.Success then
			for _, w in path:GetWaypoints() do
				table.insert(found, w.Position)
			end
		end
		route = found
		path:Destroy()
		routeBusy = false
	end)
end
local function line(from: Vector3, to: Vector3): { Vector3 }
	local points = { from }
	if routeGoal and (routeGoal - to).Magnitude < 25 and #route > 1 then
		local best, bestD = 1, math.huge
		for i, p in route do
			local d = Vector3.new(p.X - from.X, 0, p.Z - from.Z).Magnitude
			if d < bestD then
				best, bestD = i, d
			end
		end
		if bestD < 16 then
			for i = best + 1, #route do
				table.insert(points, route[i])
			end
		end
	end
	table.insert(points, to)
	return points
end
local function clearWorld()
	world.Parent = nil
	lit.Parent, lit.Adornee = nil, nil
end
local flow = 0
local function drawWorld(dt: number)
	local root = rootPart()
	local pos, lift = placeOf(goalThing)
	local away = if pos and root then (root.Position - pos).Magnitude else 0
	local camera = workspace.CurrentCamera
	if not pos or not root or not camera then
		clearWorld()
	else
		if world.Parent ~= workspace then
			world.Parent = workspace
		end
		rayParams.FilterDescendantsInstances = { player.Character :: any, world, workspace:FindFirstChild("Animals") :: any }
		findRoute(root.Position, pos)
		local points = line(root.Position, pos)
		local total, lengths = 0, {}
		for i = 2, #points do
			local a, b = points[i - 1], points[i]
			lengths[i] = Vector3.new(b.X - a.X, 0, b.Z - a.Z).Magnitude
			total += lengths[i]
		end
		if not Motion.Reduced then
			flow = (flow + dt * 2.6) % GAP
		end
		local last = math.min(total - 4, REACH)
		local seg, before = 2, 0
		for i, dot in dots do
			local along = 3.4 + (i - 1) * GAP + flow
			while seg < #points and along > before + lengths[seg] do
				before += lengths[seg]
				seg += 1
			end
			local fade = math.clamp(math.min((along - 3.4) / 3, (last - along) / 8), 0, 1)
			if fade <= 0 then
				dot.Transparency = 1
				continue
			end
			local a, b = points[seg - 1], points[seg]
			local p = a:Lerp(b, math.clamp((along - before) / math.max(lengths[seg], 0.01), 0, 1))
			local hit = workspace:Raycast(Vector3.new(p.X, math.max(p.Y, root.Position.Y) + 5, p.Z), Vector3.new(0, -36, 0), rayParams)
			if hit then
				dot.CFrame = CFrame.new(hit.Position + hit.Normal * 0.06) * CFrame.lookAt(Vector3.zero, hit.Normal).Rotation * CFrame.Angles(0, math.rad(90), 0)
				dot.Transparency = 1 - fade * 0.8
			else
				dot.Transparency = 1
			end
		end
		local model = if typeof(goalThing) == "Instance" then goalThing else nil
		if lit.Adornee ~= model then
			lit.Adornee, lit.Parent = model, model
		end
	end
	-- Pin: over the goal, or at the edge of the screen on the side it is.
	local at, seen = Vector3.zero, false
	if pos and camera then
		at, seen = camera:WorldToViewportPoint(pos + Vector3.new(0, lift, 0))
	end
	-- A pet in view already has its name over it.
	local wanted = if pos and root and away > 13 and not (seen and typeof(goalThing) == "Instance") then 1 else 0
	pinAlpha += (wanted - pinAlpha) * (1 - math.exp(-dt * 8))
	if pos and camera and wanted == 1 then
		local v = screenSize()
		local centre = v / 2
		local d = Vector2.new(at.X, at.Y) - centre
		if at.Z < 0 then
			d = -d
			if d.Magnitude < 1 then
				d = Vector2.new(0, 1)
			end
			d = d.Unit * v.Magnitude
		end
		local room = Vector2.new(centre.X * 0.78, centre.Y * 0.56)
		local over = math.max(math.abs(d.X) / room.X, math.abs(d.Y) / room.Y)
		if over > 1 then
			d /= over
		end
		local spot = centre + d
		pinPos = if pinPos and pinAlpha > 0.05 then pinPos:Lerp(spot, 1 - math.exp(-dt * 16)) else spot
		pinText.Text = `{math.floor(away)}m`
	end
	pin.Visible = pinAlpha > 0.03 and pinPos ~= nil
	if pin.Visible then
		pin.Position = UDim2.fromOffset((pinPos :: Vector2).X, (pinPos :: Vector2).Y)
		pin.BackgroundTransparency, pinText.TextTransparency = 1 - pinAlpha, 1 - pinAlpha
		pinEdge.Transparency, pinTextEdge.Transparency = 1 - pinAlpha * 0.75, 1 - pinAlpha * 0.75
	end
end

---------------------------------------------------------------- reading the game
local function hudItem(name: string): GuiObject?
	local main = playerGui:FindFirstChild("PetBattles")
	local h = main and main:FindFirstChild("HUD", true)
	local c = h and h:FindFirstChild(name)
	return if c and c:IsA("GuiObject") then c else nil
end
local function find(gui_: string, ...: string): any
	local at: Instance? = playerGui:FindFirstChild(gui_)
	for _, name in { ... } do
		at = at and at:FindFirstChild(name, true)
	end
	return at
end
local function travelOpen(): boolean
	local d = find("BiomeTeleportGui", "Dim")
	return d ~= nil and d.Visible
end
local function dailyOpen(): boolean
	local g = playerGui:FindFirstChild("DailyRewardGui")
	local d = g and g:FindFirstChild("Dim")
	return d ~= nil and (d :: any).Visible
end
local function panel(name: string): GuiObject?
	local s = find("PetBattles", "Stage")
	local p = s and s:FindFirstChild(name)
	return if p and p:IsA("GuiObject") and p.Visible then p else nil
end
local PANELS = { "Pets", "Index", "Shop", "Inventory", "TradeLobby", "Settings", "Pvp", "News", "Admin" }
local function openWindow(): Instance?
	if travelOpen() then
		return find("BiomeTeleportGui", "Window")
	elseif dailyOpen() then
		return playerGui:FindFirstChild("DailyRewardGui")
	end
	for _, name in PANELS do
		local p = panel(name)
		if p then
			return p
		end
	end
	return nil
end
local function closeButton(): GuiObject?
	local w = openWindow()
	if w then
		for _, d in w:GetDescendants() do
			if d.Name == "Close" and d:IsA("GuiObject") and onScreen(d) then
				return d
			end
		end
	end
	return nil
end
local function attribute(name: string): any
	return player:GetAttribute(name)
end
local function battlesOn(): boolean
	return workspace:GetAttribute("BattlesEnabled") == true
end
local function fighting(): boolean
	return attribute("InBattle") == true
end
-- Moments that belong to the game: journeys, results, conversations, loading.
local function away(): boolean
	local journey = playerGui:FindFirstChild("TravelJourney")
	return (journey ~= nil and (journey :: any).Enabled)
		or attribute("BattleResult") == true
		or attribute("InDialog") == true
		or attribute("LoadingScreen") == true
end
local function inBiome(): boolean
	local z = attribute("Zone")
	return typeof(z) == "string" and z ~= "Base" and z ~= "Lobby" and z ~= ""
end
local function inLobby(): boolean
	return attribute("Zone") == "Base" or attribute("Zone") == "Lobby"
end
local function myBase(): Vector3?
	local map = workspace:FindFirstChild("Map")
	local bases = map and map:FindFirstChild("Bases")
	local b = bases and bases:FindFirstChild("Base_" .. tostring(attribute("PlotIndex")))
	return if b and b:IsA("Model") then b:GetPivot().Position + Vector3.new(0, 1, 0) else nil
end
-- The easiest pet close by, and the same one until it is gone: a first fight should be winnable.
local FIRST_PET = "Acorn Squirrel"
local chosen: Model? = nil
local function isWild(m: any): boolean
	return m.Parent ~= nil and m:IsA("Model") and m:GetAttribute("State") == "Wild" and m:GetAttribute("OwnerUserId") == nil and m:GetAttribute("WildLeaving") == nil
end
local function wildPet(): Model?
	local root, animals = rootPart(), workspace:FindFirstChild("Animals")
	if not root or not animals then
		return nil
	end
	local function cost(m: Model): number
		return (m:GetPivot().Position - root.Position).Magnitude + 22 * (tonumber(m:GetAttribute("PetLevel")) or 1)
	end
	-- The first pet is always the same one; another only if none of them is out there.
	local first = false
	for _, m in animals:GetChildren() do
		first = first or (m.Name == FIRST_PET and isWild(m))
	end
	local best, bestCost = nil, math.huge
	local near, nearD = nil, 11 -- one already within reach wins: the game offers the closest pet
	for _, m in animals:GetChildren() do
		if isWild(m) and (not first or m.Name == FIRST_PET) then
			local c, d = cost(m), (m:GetPivot().Position - root.Position).Magnitude
			if d < nearD then
				near, nearD = m, d
			end
			if c < bestCost then
				best, bestCost = m, c
			end
		end
	end
	if near then
		chosen = near
		return near
	end
	if chosen and isWild(chosen) and best and cost(chosen) < bestCost + 45 then
		return chosen
	end
	chosen = best
	return best
end
local function holdText(what: string): string
	local input = UserInputService.PreferredInput
	return if input == Enum.PreferredInput.Touch
		then `Hold the *button* to {what}`
		elseif input == Enum.PreferredInput.Gamepad then `Hold *X* to {what}`
		else `Hold *E* to {what}`
end
-- With battles off a pet is caught with one press, then two seconds beside it.
local function pressText(what: string): string
	local input = UserInputService.PreferredInput
	return if input == Enum.PreferredInput.Touch
		then `Tap the *button* to {what}`
		elseif input == Enum.PreferredInput.Gamepad then `Press *X* to {what}`
		else `Press *E* to {what}`
end
local TAP = function(): string
	return if UserInputService.PreferredInput == Enum.PreferredInput.Touch then "Tap" else "Choose"
end

---------------------------------------------------------------- steps
type View = { text: string?, icon: string?, ui: any?, world: any?, done: boolean? }
local run = { captured = false, tries = 0, opened = false, since = 0, empty = false }
local lastResult: string? = nil

local function closeFirst(): View
	return { text = "Close this window to go on", ui = closeButton() }
end
local function goTo(place: string, label: string, first: string): View
	if travelOpen() then
		local w = find("BiomeTeleportGui", "Window")
		local hero, road = w and w:FindFirstChild("Hero"), w and w:FindFirstChild("Road")
		local name = hero and hero:FindFirstChild("Name", true)
		if name and name:IsA("TextLabel") and name.Text:lower() == label:lower() then
			return { text = `Go to the *{label}*. Press *Travel*`, icon = Icons.travelMark, ui = hero:FindFirstChild("Go") }
		end
		return { text = `{TAP()} the *{label}*`, icon = Icons.travelMark, ui = road and road:FindFirstChild(place) }
	elseif openWindow() then
		return closeFirst()
	end
	return { text = first, icon = Icons.travelMark, ui = hudItem("TravelButton") }
end

local function meetView(): View
	if not inBiome() then
		return goTo("Forest", "Forest", "Wild pets live out there. Open *Travel*")
	elseif openWindow() then
		return closeFirst()
	end
	local pet, root = wildPet(), rootPart()
	if not pet or not root then
		return { text = "Look around for a *wild pet*", icon = Icons.pets }
	end
	local d = (pet:GetPivot().Position - root.Position).Magnitude
	if d < 13 then
		return { text = if battlesOn() then holdText("battle it") else pressText("catch it, and stay close"), icon = Icons.pets, world = pet }
	end
	return {
		text = if lastResult and run.tries > 0 then "So close! Follow the dots and *try again*" elseif pet.Name == FIRST_PET then `Follow the dots to the *{FIRST_PET}*` else "Follow the dots to a *wild pet*",
		icon = Icons.pets, world = pet,
	}
end

-- Inside the battle: weaken, then throw. Only while it is the player's turn.
local function battleView(): View
	local root = find("CombatHUD", "Battle")
	local state = root and root:GetAttribute("State")
	if not root or not state then
		local g = playerGui:FindFirstChild("CombatHUD")
		for _, d in if g then g:GetDescendants() else {} do
			if d:GetAttribute("State") then
				root, state = d, d:GetAttribute("State")
				break
			end
		end
	end
	if not root then
		return {}
	end
	local hp = root:FindFirstChild("Opponent") and root.Opponent.HP.Value.Text or ""
	local now, max = hp:match("([%d,%.]+)%s*/%s*([%d,%.]+)")
	now, max = tonumber((tostring(now or 1):gsub(",", ""))), tonumber((tostring(max or 1):gsub(",", "")))
	-- One good hit is enough: a second one could knock it out before the throw.
	local weak = now and max and max > 0 and now / max <= 0.72 and not run.empty
	local swords, capsule = Icons.sword, Icons.capsule
	if state == "MainMenu" then
		if weak then
			return { text = "It's weak! *Catch it*: open your *Bag*", icon = capsule, ui = root.MainMenu.Bag }
		end
		return { text = if run.empty then "Win the fight for EXP. Press *Attack*" else "Weaken it first. Press *Attack*", icon = swords, ui = root.MainMenu.Attack }
	elseif state == "AttackMenu" then
		if weak then
			return { text = "Go *back*, it's time for a Capsule", icon = capsule, ui = root:FindFirstChild("Back") }
		end
		return { text = `{TAP()} an *attack*`, icon = swords, ui = root.AttackMenu:FindFirstChild("Move1") }
	elseif state == "BagMenu" then
		local bag = root.BagMenu
		if not weak then
			return {
				text = if run.empty then "No Capsules left. *Win* the fight for EXP" else "*Weaken* it first: a Capsule works better then",
				icon = swords, ui = root:FindFirstChild("Back"),
			}
		end
		local first = bag.Slots:FindFirstChild("Slot1")
		local rim = bag.Capsules:FindFirstChild("Rim", true)
		local tabStroke = rim and rim:FindFirstChildWhichIsA("UIStroke")
		if tabStroke and tabStroke.Transparency > 0.3 then
			return { text = "Your *Capsules* are here", icon = capsule, ui = bag.Capsules }
		elseif bag.Confirm.Visible then
			return { text = "*Throw* it!", icon = capsule, ui = bag.Confirm }
		end
		local count = first and first:FindFirstChild("Quantity")
		if count and count:IsA("TextLabel") and count.Text:match("%d+") == "0" then
			run.empty = true -- the fight goes on without one
		end
		return { text = `{TAP()} a *Capsule*`, icon = capsule, ui = first }
	elseif state == "ForcedSwitch" then
		return { text = `{TAP()} your *next pet*`, icon = Icons.switch }
	end
	return {}
end

-- The player's pets as the server has them, asked again twice a second while the last step needs them.
local known: { [string]: string } = {} -- id -> state when the tutorial began
local caught: any = nil -- the pet caught in this run
local equipped, asking_, askedAt = false, false, 0
local function readPets(remember: boolean?)
	if asking_ or (not remember and os.clock() - askedAt < 0.5) then
		return
	end
	asking_, askedAt = true, os.clock()
	task.spawn(function()
		local data = TabletData.Get()
		for _, pet in if data then data.pets else {} do
			if remember then
				known[pet.id] = pet.state
			elseif not known[pet.id] then
				caught = pet
			end
		end
		-- A twin of the new pet is as good: it only has to join the team now.
		for _, pet in if data and caught and not remember then data.pets else {} do
			if pet.speciesId == caught.speciesId and pet.state == "Following" and known[pet.id] ~= "Following" then
				equipped = true
			end
		end
		asking_ = false
	end)
end
local function textIn(parent: any, name: string): string
	local l = parent and parent:FindFirstChild(name, true)
	return if l and l:IsA("TextLabel") then l.Text else ""
end
-- Its card in the Pets window; one that is already in the team carries a check.
local function cardOf(open: any, name: string): GuiObject?
	local grid = open:FindFirstChild("Grid", true)
	for _, card in if grid then grid:GetChildren() else {} do
		local label = if card:IsA("GuiObject") then textIn(card, "Name") else ""
		if label ~= "" and (label == name or name:sub(-#label - 1) == " " .. label) and not card:FindFirstChild("Check", true) then
			return card
		end
	end
	return nil
end

local STEPS: { { key: string, view: () -> View } } = {
	{
		key = "travel",
		view = function()
			local v = goTo("Forest", "Forest", "Let's find a wild pet! Open *Travel*")
			v.done = inBiome()
			return v
		end,
	},
	{
		key = "meet",
		view = function()
			local v = meetView()
			v.done = fighting() or run.captured or (attribute("CarryCount") or 0) > 0
			return v
		end,
	},
	{
		key = "catch",
		view = function()
			-- Three tries are enough: nobody stays stuck here.
			if run.captured or (attribute("CarryCount") or 0) > 0 or ((run.tries >= 3 or run.empty) and not fighting()) then
				return { done = true }
			elseif fighting() then
				return battleView()
			end
			return meetView()
		end,
	},
	{
		key = "equip",
		view = function()
			if (attribute("CarryCount") or 0) > 0 then -- battles off: a pet is carried home by hand
				run.captured = true
				if not inLobby() then
					return goTo("Lobby", "Lobby", "Take it to your base. Open *Travel*")
				elseif openWindow() then
					return closeFirst()
				end
				return { text = "Follow the dots to *your base*", icon = Icons.bringhome or Icons.pets, world = myBase() }
			elseif fighting() then
				return {}
			elseif not run.captured or equipped then
				return { done = true } -- nothing was caught in three tries, or the new pet is in the team
			end
			readPets()
			if not caught and os.clock() - run.since < 3 then
				return {} -- its name is on the way
			end
			local species = caught and Species[caught.speciesId]
			local name = if species then species.displayName else "new pet"
			local open = panel("Pets")
			if not open then
				if openWindow() then
					return closeFirst()
				end
				return { text = `Your *{name}* is in *Pets*. Open it`, icon = Icons.pets, ui = hudItem("pets") }
			end
			if not run.opened then
				run.opened, run.since = true, os.clock()
			end
			local detail = open:FindFirstChild("Detail", true)
			local button_ = detail and detail:FindFirstChild("Equip", true)
			local ready = false
			for _, d in if button_ then button_:GetDescendants() else {} do
				ready = ready or (d:IsA("TextLabel") and d.Text == "Equip")
			end
			local picked = species and textIn(detail, "Name") == name
			if picked and not ready then
				return { text = `*{name}* is joining your team`, icon = Icons.pets } -- pressed: the server answers in a moment
			elseif picked and os.clock() - run.since > 2.5 then
				return { text = if battlesOn() then "*Equip* it to fight by your side" else "*Equip* it to walk with you", icon = Icons.pets, ui = button_ }
			end
			return { text = if picked then `Here is your *{name}*!` else `Here is your *{name}*! {TAP()} it`, icon = Icons.pets, ui = species and cardOf(open, name) }
		end,
	},
}

---------------------------------------------------------------- showing a view
local guided = false -- the dashes belong to the steps, not to the later tips
local function apply(v: View)
	dashes.Visible = guided and (fighting() or not openWindow())
	pointAt(v.ui)
	goalThing = v.world
	if v.text then
		say(v.text, v.icon)
	end
	-- Under the top buttons; over a window, in the strip above it; in a battle, under the game's own message.
	local size = screenSize()
	if fighting() then
		moveBar(156 * math.min(size.X / 1672, size.Y / 845))
	elseif openWindow() then
		moveBar(math.max(6, size.Y * 0.008))
	else
		local travel = hudItem("TravelButton")
		local y = if travel then travel.AbsolutePosition.Y - gui.AbsolutePosition.Y + travel.AbsoluteSize.Y + 12 else 78
		for _, name in { "Notices", "SpawnBanner" } do -- the game's own messages keep their place: the bar waits under them
			local lines = find("PetBattlesPopups", name)
			for _, line in if lines then lines:GetChildren() else {} do
				if line:IsA("GuiObject") and line.Visible and line.AbsoluteSize.Y > 4 then
					y = math.max(y, line.AbsolutePosition.Y - gui.AbsolutePosition.Y + line.AbsoluteSize.Y + 8)
				end
			end
		end
		moveBar(y)
	end
	showBar(v.text ~= nil)
end
local function clear()
	pointAt(nil)
	goalThing = nil
	showBar(false)
end

local state: any = nil
local running, busyTip, finishing = false, false, false
local token = 0
local given: number? = nil
local stepNow = 0

local function celebrate()
	pointAt(nil)
	goalThing = nil
	if shown then
		icon.Image = Icons.check or icon.Image
		iconScale.Scale = 0.4
		Motion.tween(iconScale, 0.4, { Scale = 1.1 }, "Back")
	end
	edge.Color, edge.Transparency = GREEN, 0.1
	Motion.tween(edge, 0.9, { Transparency = 0.82, Color = WHITE }, "Quad", 0.25)
	doneSound()
end

local function stop()
	running = false
	token += 1
	clear()
	ContextActionService:UnbindAction("TutorialSkip")
end

local function finish(mine: number)
	finishing = true
	given = nil
	request("complete")
	local began = os.clock()
	while token == mine and (given == nil and os.clock() - began < 3 or away()) do
		clear()
		task.wait(0.2)
	end
	if token ~= mine then
		finishing = false
		return
	end
	button(nil)
	apply({ text = if given and given > 0 then `You're ready!  *+${Format.Commas(given)}*` else "You're ready! *Have fun*", icon = if given and given > 0 then Icons.cash else Icons.trophy })
	edge.Color, edge.Transparency = Color3.fromHex(KEYWORD:sub(2)), 0
	Motion.tween(edge, 1.6, { Transparency = 0.82, Color = WHITE }, "Quad", 0.6)
	finalSound()
	task.wait(5)
	finishing = false
	if token == mine then
		stop()
	end
end

local function start()
	if running or finishing then
		return
	end
	running = true
	token += 1
	local mine = token
	run = { captured = false, tries = 0, opened = false, since = 0, empty = false }
	lastResult, chosen = nil, nil
	known, caught, equipped, asking_ = {}, nil, false, false
	readPets(true)
	button("Skip")
	guided = true
	progress(0)
	request("start")
	ContextActionService:BindActionAtPriority("TutorialSkip", function(_, inputState)
		if inputState == Enum.UserInputState.Begin and running then
			request("skip")
			stop()
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, 3100, Enum.KeyCode.ButtonSelect)
	task.spawn(function()
		for i, step in STEPS do
			stepNow = i
			run.since, run.opened = os.clock(), false
			local first = true
			while token == mine do
				if away() then
					clear()
					run.since = os.clock() -- the time to read a line starts when it is on screen
				else
					local v = step.view()
					if v.done then
						break
					end
					apply(v)
					if first and v.text then
						first = false
						softSound()
					end
				end
				task.wait(0.12)
			end
			if token ~= mine then
				return
			end
			request("step", i)
			progress(i)
			celebrate()
			task.wait(if fighting() then 0.2 else 0.75)
			if token ~= mine then
				return
			end
		end
		finish(mine)
	end)
end

---------------------------------------------------------------- one-time tips, each at its own moment
local lastTip = os.clock()
type Tip = { id: string, gap: number, when: () -> boolean, text: string, icon: string?, ui: () -> any, seen: () -> boolean }
local function hudTip(id: string, item: string, windowName: string?, text: string, image: string?, when: () -> boolean, gap: number?): Tip
	return {
		id = id, gap = gap or 60, when = when, text = text, icon = image,
		ui = function()
			return hudItem(item)
		end,
		seen = function()
			return openWindow() ~= nil
		end,
	}
end
local function level(): number
	return tonumber(attribute("PlayerLevel")) or 1
end
local TIPS: { Tip } = {
	{
		id = "lost", gap = 0, text = "Tough one! Pick wild pets with a *lower level*", icon = Icons.pets,
		when = function()
			return lastResult == "defeat" or lastResult == "lost"
		end,
		ui = function()
			return nil
		end,
		seen = function()
			return false
		end,
	},
	hudTip("trade", "trade", nil, "*Trading* is open: swap pets with other players", Icons.trade, function()
		return attribute("TradeUnlocked") == true
	end),
	hudTip("pvp", "TopPvp", nil, "Ready for a challenge? Fight players in *PvP*", Icons.battle or Icons.sword, function()
		return battlesOn() and level() >= 3
	end, 90),
	hudTip("desert", "TravelButton", nil, "New lands are waiting. See how to open the *Desert*", Icons.travelMark, function()
		return level() >= 5 and attribute("Biome_Desert") ~= true
	end, 90),
}
local function screenIsFree(): boolean
	if fighting() or away() or openWindow() or attribute("MenuOpen") == true then
		return false
	end
	local starter = playerGui:FindFirstChild("StarterChoiceDesign")
	if starter and (starter :: any).Enabled then
		return false
	end
	-- The game's own popups (offline earnings, level up...) go first.
	local popup = find("PetBattlesPopups", "Popup")
	return not (popup and popup:IsA("GuiObject") and popup.Visible)
end
local function showTip(tip: Tip)
	busyTip = true
	token += 1
	local mine = token
	state.tips[tip.id] = true
	request("tip", tip.id)
	guided = false
	button("OK")
	softSound()
	local began = os.clock()
	while token == mine and os.clock() - began < 9 and not tip.seen() and not fighting() and not away() do
		apply({ text = tip.text, icon = tip.icon, ui = tip.ui() })
		task.wait(0.12)
	end
	if token == mine then
		clear()
	end
	lastTip = os.clock()
	busyTip = false
end
task.spawn(function()
	local calm = 0
	while true do
		task.wait(0.5)
		if running or finishing or busyTip or not state or not state.done or type(state.tips) ~= "table" then
			calm = 0
			lastTip = if running or finishing then os.clock() else lastTip
			continue
		end
		calm = if screenIsFree() then calm + 0.5 else 0
		if calm < 2 then
			continue
		end
		for _, tip in TIPS do
			if not state.tips[tip.id] and os.clock() - lastTip >= tip.gap and tip.when() then
				showTip(tip)
				break
			end
		end
		lastResult = nil
	end
end)

---------------------------------------------------------------- signals
RunService.RenderStepped:Connect(function(dt)
	drawFocus(dt)
	drawWorld(dt)
end)
skip.Activated:Connect(function()
	if finishing then
		return
	elseif running then
		request("skip")
		stop()
	elseif busyTip then
		token += 1
		clear()
	end
end)
GameRemotes.Get("Battle").OnClientEvent:Connect(function(view)
	if type(view) == "table" and type(view.result) == "string" and view.result ~= "" then
		lastResult = view.result
		if view.result == "captured" then
			run.captured = true
		end
	end
end)
player:GetAttributeChangedSignal("InBattle"):Connect(function()
	if not fighting() and running and not run.captured then
		run.tries += 1
	end
end)
GameRemotes.Get("StarterResult").OnClientEvent:Connect(function()
	task.delay(1, request, "state")
end)

---------------------------------------------------------------- the question, once the first pet is chosen
-- No window: a band across the screen, the player's own pet on one side, the first wild one on the other, face to face.
local askGui = make("ScreenGui", playerGui, {
	Name = "TutorialQuestion", ResetOnSpawn = false, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = 47,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false,
})
local askDim = make("TextButton", askGui, {
	Name = "Dim", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Selectable = false,
})
local askHolder = make("Frame", askGui, {
	Name = "Holder", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1500, 720), BackgroundTransparency = 1,
})
local askScale = make("UIScale", askHolder, {})
local function fitQuestion()
	local v = screenSize()
	if v.X > 0 then
		askScale.Scale = math.min(v.X / 1920, v.Y / 1080, 1.2) * (if UserInputService.PreferredInput == Enum.PreferredInput.Touch then 1.3 else 1)
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitQuestion)
local G, INK2 = Theme.Grad, Html.INK2
local TONE = { Glimmouse = "A66BFF", Plazadillo = "FF8A3C", Spoutle = "46B4FF" }
local WILD_ID, WILD_TONE = "AcornSquirrel", "7BE05A"
local BAND_H = 440

local function edgeless(f: Frame, strong: number) -- solid in the middle, gone at both ends
	local g = Instance.new("UIGradient")
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.27, strong), NumberSequenceKeypoint.new(0.73, strong), NumberSequenceKeypoint.new(1, 1),
	})
	g.Parent = f
end
local band = make("Frame", askHolder, {
	Name = "Band", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(3400, 0), BackgroundColor3 = Color3.fromHex("120E24"),
})
edgeless(band, 0.06)
for _, y in { 0, 1 } do
	local rim = make("Frame", band, { Name = "Rim", AnchorPoint = Vector2.new(0.5, y), Position = UDim2.fromScale(0.5, y), Size = UDim2.new(1, 0, 0, 5), BackgroundColor3 = Color3.fromHex("FFD23C"), ZIndex = 2 })
	edgeless(rim, 0)
end

-- One of the two pets: its light, its shadow on the band and the living model. `turn` is where the camera stands, so they face each other.
local function fighter(side: number, size: number, turn: number, tone: string)
	local home = UDim2.new(0.5, side * 545, 0.5, BAND_H / 2 + 8)
	local holder = make("Frame", askHolder, { Name = "Pet", AnchorPoint = Vector2.new(0.5, 1), Position = home, Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, ZIndex = 3 })
	local light = Juice.glow(holder, { pos = UDim2.fromScale(0.5, 0.55), w = size * 1.7, color = tone, alpha = 0.75, z = 1, pulse = 0.18, period = 1.6 })
	Juice.glow(holder, { pos = UDim2.fromScale(0.5, 0.93), w = size * 0.8, h = size * 0.16, color = "000000", alpha = 0.7, z = 2 })
	local pet = PetStage.new(holder, { name = "Stage", size = UDim2.fromScale(1, 1), z = 3 })
	pet.OnBuilt = function()
		pet.Camera.CFrame = CFrame.lookAt(pet.focus + CFrame.Angles(0, math.rad(turn), 0) * CFrame.Angles(-math.rad(8), 0, 0) * Vector3.new(0, 0, pet.distance), pet.focus)
	end
	return { side = side, home = home, holder = holder, light = light, pet = pet }
end
local mine, wild = fighter(-1, 470, 143, "FF8A3C"), fighter(1, 400, 217, WILD_TONE)

local words = make("Frame", askHolder, { Name = "Words", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(760, BAND_H), BackgroundTransparency = 1, ZIndex = 5 })
Html.label(words, { name = "Hello", text = "WELCOME TO", ts = 30, font = "Num", stroke = 6, strokeColor = INK2, color = "FFE9A8", x = 0, y = 24, w = 760, h = 40 })
local title = make("Frame", words, { Name = "Title", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(380, 118), Size = UDim2.fromOffset(760, 120), BackgroundTransparency = 1 })
local titleScale = make("UIScale", title, {})
local name = Html.label(title, { name = "Name", text = "PET BATTLES!", ts = 84, font = "Num", stroke = 17, strokeColor = INK2, x = 0, y = 0, w = 760, h = 120 })
make("UIGradient", name, { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("FFF3B0"), Color3.fromHex("FFB01F")) })
Html.label(words, {
	name = "Offer", text = "Want a quick tutorial? It takes about 2 minutes\nand you get a little Cash at the end!",
	ts = 25, font = "Bold", stroke = 4, strokeColor = INK2, x = 0, y = 186, w = 760, h = 76, lineHeight = 1.1,
})
local yes = Html.plate(words, {
	name = "Start", x = 62, y = 290, w = 420, h = 104, grad = G.Green, b = 5, r = 10, sh = 6, hi = 5, lo = 8,
	text = "START TUTORIAL", ts = 35, stroke = 8, press = 5, pressScale = 0.97, hitY = 0,
})
local no = Html.plate(words, {
	name = "Skip", x = 502, y = 290, w = 196, h = 104, grad = G.Grey, b = 5, r = 10, sh = 6, hi = 5, lo = 8,
	text = "SKIP", ts = 35, stroke = 8, press = 5, pressScale = 0.97, hitY = 0,
})
local yesScale, noScale = make("UIScale", yes.Root, {}), make("UIScale", no.Root, {})
local wordsScale = make("UIScale", words, {})

local asked, asking = false, false
local function strike(f: any) -- its own attack, played on the spot
	local rig = f.pet.rig
	if asking and rig and rig.attacks then
		f.pet:PlayOnce(rig.attacks[1])
	end
end
local function ask()
	asked, asking = true, true
	local data = TabletData.Get()
	local own = data and data.pets[1]
	local id = own and own.speciesId or "Plazadillo"
	fitQuestion()
	mine.light.ImageColor3 = Color3.fromHex(TONE[id] or "FF8A3C")
	for f, species in { [mine] = id, [wild] = WILD_ID } do
		f.pet:Set(species, if f == mine and own then own.stage else nil)
		f.pet:SetActive(true)
		f.holder.Position = f.home + UDim2.fromOffset(f.side * 900, 0)
		Motion.tween(f.holder, 0.55, { Position = f.home }, "Quart", 0.12)
	end
	askGui.Enabled = true
	Motion.tween(askDim, 0.3, { BackgroundTransparency = 0.4 })
	Motion.tween(band, 0.35, { Size = UDim2.fromOffset(3400, BAND_H) }, "Quart")
	wordsScale.Scale, titleScale.Scale, yesScale.Scale, noScale.Scale = 0, 0.5, 0, 0
	Motion.tween(wordsScale, 0.35, { Scale = 1 }, "Quart", 0.15)
	Motion.tween(titleScale, 0.5, { Scale = 1 }, "Back", 0.28)
	Motion.tween(yesScale, 0.4, { Scale = 1 }, "Back", 0.5)
	Motion.tween(noScale, 0.4, { Scale = 1 }, "Back", 0.58)
	softSound()
	task.delay(0.9, strike, mine)
	task.delay(2.1, strike, wild)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = yes.Root:FindFirstChildWhichIsA("GuiButton", true)
	end
end
local function answer(wanted: boolean)
	if not asking then
		return
	end
	asking = false
	GuiService.SelectedObject = nil
	for _, f in { mine, wild } do
		Motion.tween(f.holder, 0.22, { Position = f.home + UDim2.fromOffset(f.side * 900, 0) }, "In")
	end
	Motion.tween(wordsScale, 0.16, { Scale = 0 }, "In")
	Motion.tween(band, 0.2, { Size = UDim2.fromOffset(3400, 0) }, "In", 0.06)
	Motion.tween(askDim, 0.24, { BackgroundTransparency = 1 })
	task.delay(0.28, function()
		askGui.Enabled = false
		mine.pet:Destroy()
		wild.pet:Destroy()
		if wanted then
			start()
		else
			request("skip")
		end
	end)
end
yes.Activated:Connect(function()
	answer(true)
end)
no.Activated:Connect(function()
	answer(false)
end)

-- It is asked on a quiet screen.
local waiting = false
local function maybeStart()
	if waiting or running or asked or not state or state.done or not state.starterDone then
		return
	end
	waiting = true
	task.spawn(function()
		local quiet = 0
		while state and not state.done and not running do
			quiet = if screenIsFree() then quiet + 0.25 else 0
			if quiet >= 1.25 then
				ask()
				break
			end
			task.wait(0.25)
		end
		waiting = false
	end)
end
Replay.Event:Connect(function()
	if running or finishing or asking then
		return
	end
	busyTip = false
	start()
end)
StateRemote.OnClientEvent:Connect(function(view)
	state = view
	if type(view.given) == "number" then
		given = view.given
	elseif finishing and view.done and given == nil then
		given = 0
	end
	maybeStart()
end)
request("state")
