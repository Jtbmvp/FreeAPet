--!strict
-- ReplicatedStorage.CinematicDialogue (2026-12-13, over-the-shoulder 2026-12-18): reusable NPC dialogue (client).
-- On open the player's character turns to face the NPC and the camera eases from the current view to an
-- over-the-shoulder shot (behind the right shoulder, a little above; left if a wall is in the way) that frames
-- the NPC's face and upper body, with subtle depth of field and a warm grade. The player's head turns a
-- little towards the NPC (IKControl), and NPC scripts use CinematicDialogue.eyes() so the NPC looks at the
-- player's eyes, not the camera. The NPC's line is large white serif text at the top (typewriter), the
-- answers are a numbered list on the right: gold number + cream text with a soft shadow, no boxes.
-- Pick with a click or tap, the 1-4 keys, or D-pad + A on a controller; Esc / B leaves. Movement and HUD are off while it's open, but the
-- camera is not fixed: small free-look around the shot (right-drag, touch drag, wheel, pinch, stick).
--   local d = CinematicDialogue.open({ subject = model, focus = model.Head })
--   local i = d:ask("Hello there!", { "Hi.", "Bye." }) -- yields; index, or nil when closed
--   d:close()
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local Portraits = require(script.Parent:WaitForChild("NpcPortraits")) :: any

local SERIF = "rbxasset://fonts/families/Merriweather.json"
local FONT_LINE = Font.new(SERIF, Enum.FontWeight.Regular)
local FONT_OPTION = Font.new(SERIF, Enum.FontWeight.Regular)
local WHITE = Color3.fromRGB(250, 248, 242)
local CREAM = Color3.fromRGB(240, 228, 200)
local CREAM_HOVER = Color3.fromRGB(255, 250, 232)
local GOLD_HEX = "#E9C46A"
local CLICK_SOUND = "rbxassetid://9119717523" -- Shared.Config.Sounds.click
local CHARS_PER_SECOND = 48
local KEYS = {
	[Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4,
	[Enum.KeyCode.KeypadOne] = 1, [Enum.KeyCode.KeypadTwo] = 2, [Enum.KeyCode.KeypadThree] = 3, [Enum.KeyCode.KeypadFour] = 4,
}
local FREEZE_INPUTS = {
	Enum.PlayerActions.CharacterForward, Enum.PlayerActions.CharacterBackward, Enum.PlayerActions.CharacterLeft,
	Enum.PlayerActions.CharacterRight, Enum.PlayerActions.CharacterJump, Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S,
	Enum.KeyCode.D, Enum.KeyCode.Up, Enum.KeyCode.Down, Enum.KeyCode.Left, Enum.KeyCode.Right, Enum.KeyCode.Space,
	Enum.KeyCode.Thumbstick1, Enum.KeyCode.ButtonA,
}
local CORE_TYPES = { Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health, Enum.CoreGuiType.EmotesMenu }

local CinematicDialogue = {}
CinematicDialogue.__index = CinematicDialogue
local closing: any = nil -- instance whose close tween is still running
local active: any = nil -- the open dialogue, if any

-- side: kept for old callers, ignored (the shoulder is picked from the room). shoulder: preferred shoulder.
export type Options = { subject: Model, focus: BasePart, distance: number?, fov: number?, side: ("left" | "right")?, shoulder: ("left" | "right")? }

local SHOULDER_SIDE, SHOULDER_UP, SHOULDER_BACK = 1.35, 0.45, 3.6 -- studs from the player's head
local FREE_YAW, FREE_PITCH = math.rad(22), math.rad(12)

local function tween(inst: Instance, t: number, props: { [string]: any }, style: Enum.EasingStyle?)
	local tw = TweenService:Create(inst, TweenInfo.new(t, style or Enum.EasingStyle.Quart, Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.zAxis
end

local function myHead(): BasePart?
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	return if head and head:IsA("BasePart") then head else nil
end

-- Where NPC heads should look while a dialogue is open: the local player's eyes. nil when closed.
function CinematicDialogue.eyes(): Vector3?
	local head = if active then myHead() else nil
	return if head then head.Position + head.CFrame.UpVector * 0.15 else nil
end

local function rayParams(opts: Options): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { opts.subject, player.Character :: Instance }
	params.RespectCanCollide = true -- leaves, fog volumes, trigger parts don't push the camera in
	return params
end

-- Over-the-shoulder shot: a pivot just above and beside the player's head (sideSign 1 = right shoulder),
-- the camera `back` studs behind it, aimed at the NPC's face/chest. yaw/pitch = free-look offsets.
-- Pulled in if a wall is behind or beside. Returns the CFrame, the focus distance and how much it was pulled in.
local function shoulderShot(opts: Options, from: Vector3, sideSign: number, yaw: number, pitch: number, back: number): (CFrame, number, number)
	local params = rayParams(opts)
	-- (2026-12-20) focusPos = smoothed focus set by the live camera loop, so an NPC whose head moves in steps
	-- (anchored, server-driven idle at 20 Hz, e.g. Mr. Frost) never shakes the camera.
	local target = ((opts :: any).focusPos or opts.focus.Position) - Vector3.new(0, 0.35, 0)
	local fwd = flat(target - from)
	local right = fwd:Cross(Vector3.yAxis)
	local offset = right * sideSign * SHOULDER_SIDE + Vector3.new(0, SHOULDER_UP, 0)
	local lost = 0
	local hit = workspace:Raycast(from, offset * 1.3, params) -- wall right beside the shoulder
	if hit then
		local keep = math.max(0, (hit.Position - from).Magnitude - 0.5) / (offset.Magnitude * 1.3)
		lost += (1 - keep) * SHOULDER_SIDE
		offset *= keep
	end
	local pivot = from + offset
	local dir = target - pivot
	local reach = dir.Magnitude
	dir = if reach > 1e-3 then dir / reach else fwd
	dir = CFrame.fromAxisAngle(Vector3.yAxis, yaw):VectorToWorldSpace(dir)
	local axis = dir:Cross(Vector3.yAxis)
	if axis.Magnitude > 1e-3 then
		dir = CFrame.fromAxisAngle(axis.Unit, pitch):VectorToWorldSpace(dir)
	end
	hit = workspace:Raycast(pivot, -dir * (back + 0.5), params)
	if hit then
		local d = math.max(0.6, (hit.Position - pivot).Magnitude - 0.5)
		lost += back - math.min(back, d)
		back = math.min(back, d)
	end
	local camPos = pivot - dir * back
	return CFrame.lookAt(camPos, pivot + dir * reach), reach + back, lost
end

-- Picks the shoulder: preferred side unless walls pull it in a lot more, or the NPC's face is hidden from it.
local function pickSide(opts: Options, from: Vector3): number
	local prefer = if opts.shoulder == "left" then -1 else 1
	local function score(sign: number): number
		local cf, _, lost = shoulderShot(opts, from, sign, 0, 0, SHOULDER_BACK)
		local face = opts.focus.Position
		local blocked = workspace:Raycast(cf.Position, face - cf.Position, rayParams(opts))
		return lost + (if blocked then 10 else 0)
	end
	local a, b = score(prefer), score(-prefer)
	return if b + 0.75 < a then -prefer else prefer
end

function CinematicDialogue.open(opts: Options)
	if closing then
		closing.finish() -- a previous dialogue is still tweening out: restore it first, then save state
	end
	local self = setmetatable({}, CinematicDialogue) :: any
	local camera = workspace.CurrentCamera
	self.opts = opts
	self.closed = false
	self.token = 0
	self.connections = {}
	self.saved = { type = camera.CameraType, cf = camera.CFrame, fov = camera.FieldOfView, prompts = ProximityPromptService.MaxPromptsVisible }

	-- HUD + core UI off, controls locked, prompts hidden.
	self.hidden = {}
	for _, g in player.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g.Enabled then
			g.Enabled = false
			table.insert(self.hidden, g)
		end
	end
	self.core = {}
	for _, t in CORE_TYPES do
		self.core[t] = StarterGui:GetCoreGuiEnabled(t)
		pcall(StarterGui.SetCoreGuiEnabled, StarterGui, t, false)
	end
	-- Same freeze as TravelPortalClient: sink movement input (any control script), and disable the
	-- PlayerModule controls when that module exists. Never waits.
	ContextActionService:BindActionAtPriority("CinematicDialogueFreeze", function()
		return Enum.ContextActionResult.Sink
	end, false, 3000, table.unpack(FREEZE_INPUTS))
	local okControls, controls = pcall(function()
		local mod = player:FindFirstChild("PlayerScripts") and player.PlayerScripts:FindFirstChild("PlayerModule")
		local pm = if mod then (require :: any)(mod) else nil
		return if pm and pm.GetControls then pm:GetControls() else nil
	end)
	if okControls and controls then
		pcall(controls.Disable, controls)
		self.controls = controls
	end
	ProximityPromptService.MaxPromptsVisible = 0

	-- The player's character turns to face the NPC (smoothly, AutoRotate off while talking), and its head
	-- leans a little towards the NPC's face (local IKControl, works with Motor6D and AnimationConstraint rigs).
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local rootPart = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local headPart = myHead()
	self.turn = nil
	if humanoid and rootPart and not humanoid.Sit and not rootPart.Anchored then
		self.autoRotate = humanoid.AutoRotate
		self.humanoid = humanoid
		humanoid.AutoRotate = false
		local face = flat(opts.focus.Position - rootPart.Position)
		self.turn = { root = rootPart, from = rootPart.CFrame.LookVector, to = face, t = 0 }
	end
	if humanoid and headPart and character then
		local chainRoot = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
		if chainRoot then
			local ik = Instance.new("IKControl")
			ik.Name = "CinematicDialogueLook"
			ik.Type = Enum.IKControlType.LookAt
			ik.ChainRoot = chainRoot
			ik.EndEffector = headPart
			ik.Target = opts.focus
			ik.Weight = 0
			ik.SmoothTime = 0.15
			ik.Parent = humanoid
			tween(ik, 0.9, { Weight = 0.45 }, Enum.EasingStyle.Sine)
			self.ik = ik
		end
	end

	-- Camera, depth of field, warm grade: eases from the player's current view to the over-the-shoulder
	-- shot (FOV -20%), computed from where the head will be once the turn is done (it turns in place).
	local fromPos = if headPart then headPart.Position else opts.focus.Position + flat(camera.CFrame.Position - opts.focus.Position) * 5
	local sideSign = pickSide(opts, fromPos)
	local zoomFov = self.saved.fov * 0.8
	local target, focusDistance = shoulderShot(opts, fromPos, sideSign, 0, 0, SHOULDER_BACK)
	camera.CameraType = Enum.CameraType.Scriptable
	tween(camera, 0.9, { CFrame = target, FieldOfView = zoomFov }, Enum.EasingStyle.Sine)
	if self.turn then
		local turn = self.turn
		local conn
		conn = RunService.RenderStepped:Connect(function(dt)
			turn.t = math.min(1, turn.t + dt / 0.45)
			if self.closed or not turn.root.Parent then
				conn:Disconnect()
				return
			end
			local a = TweenService:GetValue(turn.t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			local look = flat(turn.from:Lerp(turn.to, a))
			local pos = turn.root.Position
			turn.root.CFrame = CFrame.lookAt(pos, pos + look)
			if turn.t >= 1 then
				conn:Disconnect()
			end
		end)
		table.insert(self.connections, conn)
	end
	-- The player's own character stays visible; it fades (never vanishes) only while its head really
	-- covers the NPC's face, e.g. when a wall pushed the camera right behind it.
	self.ghosted = {}
	local ghost = 0
	local function setGhost(v: number)
		if v == ghost or not character then
			return
		end
		ghost = v
		if #self.ghosted == 0 then
			for _, d in character:GetDescendants() do
				if d:IsA("BasePart") or d:IsA("Decal") then
					table.insert(self.ghosted, d)
				end
			end
		end
		for _, d in self.ghosted do
			d.LocalTransparencyModifier = v
		end
	end
	local function updateGhost(camCF: CFrame)
		local h = myHead()
		if not h then
			return
		end
		local a, b = camCF.Position, opts.focus.Position
		local ab = b - a
		local t = math.clamp((h.Position - a):Dot(ab) / ab:Dot(ab), 0, 1)
		local covering = t < 0.9 and (a + ab * t - h.Position).Magnitude < 0.9
		local tooClose = (h.Position - a).Magnitude < 1.1
		setGhost(if covering or tooClose then 0.6 else 0)
	end
	updateGhost(target)
	local dof = Instance.new("DepthOfFieldEffect")
	dof.Name = "CinematicDialogueDoF"
	dof.FocusDistance = focusDistance
	dof.InFocusRadius = 2.2
	dof.NearIntensity = 0
	dof.FarIntensity = 0
	dof.Parent = Lighting
	tween(dof, 0.9, { NearIntensity = 0.8, FarIntensity = 0.32 })
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "CinematicDialogueGrade"
	grade.Parent = Lighting
	tween(grade, 0.9, { TintColor = Color3.fromRGB(255, 240, 222), Contrast = 0.08, Saturation = 0.05, Brightness = -0.02 })
	self.dof, self.grade = dof, grade

	-- Text UI.
	local gui = Instance.new("ScreenGui")
	gui.Name = "CinematicDialogue"
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 80
	gui.Parent = player.PlayerGui
	self.gui = gui
	local function shade(name: string, pos: UDim2, size: UDim2, rotation: number, from: number)
		local f = Instance.new("Frame")
		f.Name = name
		f.Position, f.Size = pos, size
		f.BackgroundColor3 = Color3.new(0, 0, 0)
		f.BorderSizePixel = 0
		f.BackgroundTransparency = 1
		f.Parent = gui
		local g = Instance.new("UIGradient")
		g.Rotation = rotation
		g.Transparency = NumberSequence.new(from, 1)
		g.Parent = f
		tween(f, 0.6, { BackgroundTransparency = 0 })
	end
	shade("TopShade", UDim2.new(), UDim2.fromScale(1, 0.34), 90, 0.5) -- readability, not a box

	local function textLabel(name: string, color: Color3, transparency: number): TextLabel
		local t = Instance.new("TextLabel")
		t.Name = name
		t.BackgroundTransparency = 1
		t.AnchorPoint = Vector2.new(0.5, 0)
		t.Position = UDim2.fromScale(0.5, 0.055)
		t.Size = UDim2.fromScale(0.82, 0.2)
		t.FontFace = FONT_LINE
		t.TextColor3 = color
		t.TextTransparency = transparency
		t.TextWrapped = true
		t.TextYAlignment = Enum.TextYAlignment.Top
		t.Text = ""
		t.Parent = gui
		return t
	end
	self.lineShadow = textLabel("LineShadow", Color3.new(0, 0, 0), 0.5)
	self.line = textLabel("Line", WHITE, 0)
	-- (2026-12-23) Who is speaking: the NPC's portrait on a small dark plate left of the line. Without one the
	-- line stays centred over the whole width.
	local face = Portraits.of(Portraits.nameOf(opts.subject))
	local plate: Frame? = nil
	if face then
		local p = Instance.new("Frame")
		p.Name, p.BackgroundColor3, p.BackgroundTransparency, p.BorderSizePixel = "Portrait", Color3.fromHex("15171C"), 1, 0
		local image = Instance.new("ImageLabel")
		image.Name, image.BackgroundTransparency, image.Size = "Image", 1, UDim2.fromScale(1, 1)
		image.Image, image.ScaleType, image.ImageTransparency = face, Enum.ScaleType.Fit, 1
		image.Parent = p
		for _, target in { p, image } do
			local round = Instance.new("UICorner")
			round.CornerRadius = UDim.new(0, 8)
			round.Parent = target
		end
		p.Parent = gui
		tween(p, 0.4, { BackgroundTransparency = 0.15 })
		tween(image, 0.4, { ImageTransparency = 0 })
		self.line.TextXAlignment, self.lineShadow.TextXAlignment = Enum.TextXAlignment.Left, Enum.TextXAlignment.Left
		plate = p
	end
	local options = Instance.new("Frame")
	options.Name = "Options"
	options.BackgroundTransparency = 1
	options.Position = UDim2.fromScale(0.535, 0.5)
	options.Size = UDim2.fromScale(0.44, 0.45)
	options.Parent = gui
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = options
	self.options, self.list = options, list

	local function rescale()
		local h = camera.ViewportSize.Y
		self.lineSize = math.clamp(math.round(h * 0.052), 20, 60)
		self.optionSize = math.clamp(math.round(h * 0.036), 16, 40)
		self.line.TextSize, self.lineShadow.TextSize = self.lineSize, self.lineSize
		-- The line starts below the Roblox top bar, which would cover its first words.
		local top = math.max(h * 0.055, GuiService:GetGuiInset().Y + 2)
		self.line.Position = UDim2.new(0.5, 0, 0, top)
		self.lineShadow.Position = UDim2.new(0.5, 2, 0, top + 2)
		if plate then
			local size = math.clamp(math.round(h * 0.19), 64, 210)
			local side = math.max(16, math.round(camera.ViewportSize.X * 0.05)) -- clear of a phone's notch
			local from = side + size + math.round(size * 0.14)
			plate.Position, plate.Size = UDim2.fromOffset(side, top), UDim2.fromOffset(size, size)
			for shift, t in { [0] = self.line, [2] = self.lineShadow } do
				t.AnchorPoint = Vector2.zero
				t.Position, t.Size = UDim2.fromOffset(from + shift, top + shift), UDim2.new(1, -from - side, 0.2, 0)
			end
		end
		-- Touch: the same rows, but each answer is about 40 px tall to tap.
		self.tapPadding = if UserInputService.TouchEnabled then math.max(0, math.round((38 - self.optionSize) / 2)) else 0
		list.Padding = UDim.new(0, if self.tapPadding > 0 then 2 else math.round(self.optionSize * 0.9))
		for _, row in options:GetChildren() do
			if row:IsA("TextButton") then
				for _, t in row:GetChildren() do
					if t:IsA("TextLabel") then
						t.TextSize = self.optionSize
					end
				end
			end
		end
	end
	rescale()
	table.insert(self.connections, camera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale))

	self.pickEvent = Instance.new("BindableEvent")
	self.click = Instance.new("Sound")
	self.click.SoundId = CLICK_SOUND
	self.click.Volume = 0.5
	local sfx = SoundService:FindFirstChild("SFX")
	if sfx and sfx:IsA("SoundGroup") then
		self.click.SoundGroup = sfx
	end
	self.click.Parent = gui

	table.insert(self.connections, UserInputService.InputBegan:Connect(function(input, processed)
		if UserInputService:GetFocusedTextBox() then
			return -- typing in chat
		end
		local n = KEYS[input.KeyCode]
		if self.typing then
			local tap = input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
			if tap or n or input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.ButtonA then
				self.skip = true
			end
		elseif n and self.count and n <= self.count then
			self:_pick(n)
		elseif self.count and input.KeyCode == Enum.KeyCode.ButtonA and self.focused then
			self:_pick(self.focused) -- controller: D-pad moves the highlight, A picks
		elseif self.count and (input.KeyCode == Enum.KeyCode.DPadDown or input.KeyCode == Enum.KeyCode.DPadUp) then
			local step = if input.KeyCode == Enum.KeyCode.DPadDown then 1 else -1
			self.focus(if self.focused then math.clamp(self.focused + step, 1, self.count) else 1)
		end
	end))
	ContextActionService:BindActionAtPriority("CinematicDialogueLeave", function(_, state)
		if state == Enum.UserInputState.Begin then
			self:close()
		end
		return Enum.ContextActionResult.Sink
	end, false, 3200, Enum.KeyCode.Escape, Enum.KeyCode.ButtonB)

	-- Small free-look around the shoulder shot (not fixed): right-drag / one-finger drag / right stick look
	-- around, wheel / pinch move a little closer or further. Starts exactly where the ease-in ended.
	local yaw, pitch, dist = 0, 0, SHOULDER_BACK
	local goalYaw, goalPitch, goalDist = 0, 0, dist
	local stick = Vector2.zero
	local function clampGoals()
		goalYaw = math.clamp(goalYaw, -FREE_YAW, FREE_YAW)
		goalPitch = math.clamp(goalPitch, -FREE_PITCH, FREE_PITCH)
		goalDist = math.clamp(goalDist, 2.2, 7)
	end
	local function orbit(delta: Vector2)
		goalYaw -= delta.X * 0.006
		goalPitch += delta.Y * 0.005
		clampGoals()
	end
	table.insert(self.connections, UserInputService.InputChanged:Connect(function(input, processed)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseMovement and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
			orbit(Vector2.new(input.Delta.X, input.Delta.Y))
		elseif kind == Enum.UserInputType.MouseWheel then
			goalDist -= input.Position.Z * 0.9
			clampGoals()
		elseif kind == Enum.UserInputType.Touch and not processed then
			orbit(Vector2.new(input.Delta.X, input.Delta.Y))
		elseif input.KeyCode == Enum.KeyCode.Thumbstick2 then
			stick = Vector2.new(input.Position.X, input.Position.Y)
		end
	end))
	table.insert(self.connections, UserInputService.TouchPinch:Connect(function(_, scale, _, state, processed)
		if not processed and state == Enum.UserInputState.Change then
			goalDist /= math.clamp(scale, 0.9, 1.1)
			clampGoals()
		end
	end))
	local optsAny: any = opts
	optsAny.focusPos = nil
	local smoothFocus: Vector3? = nil
	local t0 = os.clock() + 0.95
	task.delay(0.95, function()
		if self.closed then
			return
		end
		table.insert(self.connections, RunService.RenderStepped:Connect(function(dt)
			if stick.Magnitude > 0.15 then
				orbit(Vector2.new(stick.X, -stick.Y) * dt * 380)
			end
			local a = 1 - math.exp(-dt * 8)
			yaw += (goalYaw - yaw) * a
			pitch += (goalPitch - pitch) * a
			dist += (goalDist - dist) * a
			local t = os.clock() - t0
			local sway = math.min(t / 2, 1) -- breathing fades in, no jump after the ease-in
			local fp = opts.focus.Position
			smoothFocus = if smoothFocus then smoothFocus:Lerp(fp, 1 - math.exp(-dt * 2.5)) else fp
			optsAny.focusPos = smoothFocus
			local h = myHead()
			local cf, d = shoulderShot(opts, if h then h.Position else fromPos, sideSign, yaw, pitch, dist)
			camera.CFrame = cf * CFrame.new(math.sin(t * 0.35) * 0.04 * sway, math.sin(t * 0.5) * 0.025 * sway, 0)
			dof.FocusDistance = d
			updateGhost(cf)
		end))
	end)
	active = self
	return self
end

function CinematicDialogue:_pick(n: number?)
	if self.waiting then
		self.waiting = false
		if n then
			self.click:Play()
		end
		self.pickEvent:Fire(n)
	end
end

local function clearOptions(self: any)
	for _, row in self.options:GetChildren() do
		if row:IsA("TextButton") then
			row:Destroy()
		end
	end
	self.count = nil
end

-- Shows `text` with a typewriter, then the numbered options. Yields until one is picked.
function CinematicDialogue:ask(text: string, choices: { string }): number?
	if self.closed then
		return nil
	end
	self.token += 1
	local token = self.token
	clearOptions(self)
	self.line.Text, self.lineShadow.Text = text, text
	local total = utf8.len(text) or #text
	self.skip, self.typing = false, true
	local t0 = os.clock()
	while not self.closed and token == self.token and not self.skip do
		local shown = math.floor((os.clock() - t0) * CHARS_PER_SECOND)
		if shown >= total then
			break
		end
		self.line.MaxVisibleGraphemes, self.lineShadow.MaxVisibleGraphemes = shown, shown
		RunService.RenderStepped:Wait()
	end
	self.typing = false
	if self.closed or token ~= self.token then
		return nil
	end
	self.line.MaxVisibleGraphemes, self.lineShadow.MaxVisibleGraphemes = -1, -1

	local highlights: { (boolean) -> () } = {}
	self.focused = nil
	self.focus = function(i: number)
		if self.focused then
			highlights[self.focused](false)
		end
		self.focused = i
		highlights[i](true)
	end
	for i, choice in choices do
		local row = Instance.new("TextButton")
		row.Name = "Option" .. i
		row.LayoutOrder = i
		row.Text = ""
		row.AutoButtonColor = false
		row.BackgroundTransparency = 1
		row.AutomaticSize = Enum.AutomaticSize.XY
		row.Size = UDim2.new()
		row.Selectable = false -- the controller highlight is handled here, not by Roblox's menu navigation
		row.Parent = self.options
		if self.tapPadding > 0 then
			local tap = Instance.new("UIPadding")
			tap.PaddingTop, tap.PaddingBottom = UDim.new(0, self.tapPadding), UDim.new(0, self.tapPadding)
			tap.Parent = row
		end
		local plain = `{i}. {choice}`
		local shadow = Instance.new("TextLabel")
		shadow.Name = "Shadow"
		shadow.BackgroundTransparency = 1
		shadow.AutomaticSize = Enum.AutomaticSize.XY
		shadow.Position = UDim2.fromOffset(2, 2)
		shadow.FontFace = FONT_OPTION
		shadow.TextSize = self.optionSize
		shadow.TextColor3 = Color3.new(0, 0, 0)
		shadow.Text = plain
		shadow.Parent = row
		local label = shadow:Clone()
		label.Name = "Text"
		label.Position = UDim2.new()
		label.RichText = true
		label.TextColor3 = CREAM
		label.Text = `<font color="{GOLD_HEX}">{i}.</font> {choice}`
		label.Parent = row
		local glow = Instance.new("UIStroke") -- soft dark halo, keeps it readable on bright grass/sky
		glow.Color = Color3.fromRGB(20, 14, 8)
		glow.Transparency = 0.72
		glow.Thickness = 1.6
		glow.Parent = label
		label.TextTransparency, shadow.TextTransparency = 1, 1
		tween(label, 0.3, { TextTransparency = 0 }, Enum.EasingStyle.Sine)
		tween(shadow, 0.3, { TextTransparency = 0.55 }, Enum.EasingStyle.Sine)
		local function highlight(on: boolean)
			tween(label, 0.12, { TextColor3 = if on then CREAM_HOVER else CREAM, Position = if on then UDim2.fromOffset(8, 0) else UDim2.new() })
			tween(shadow, 0.12, { Position = if on then UDim2.fromOffset(10, 2) else UDim2.fromOffset(2, 2) })
		end
		highlights[i] = highlight
		row.MouseEnter:Connect(function() highlight(true) end)
		row.MouseLeave:Connect(function() highlight(false) end)
		row.Activated:Connect(function()
			self:_pick(i)
		end)
	end
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		self.focus(1)
	end
	self.count = #choices
	self.waiting = true
	local picked = self.pickEvent.Event:Wait()
	if token == self.token then
		clearOptions(self)
	end
	return picked
end

function CinematicDialogue:close()
	if self.closed then
		return
	end
	self.closed = true
	if active == self then
		active = nil
	end
	self:_pick(nil)
	if self.ik then
		tween(self.ik, 0.4, { Weight = 0 }, Enum.EasingStyle.Sine)
	end
	ContextActionService:UnbindAction("CinematicDialogueLeave")
	ContextActionService:UnbindAction("CinematicDialogueFreeze")
	for _, c in self.connections do
		c:Disconnect()
	end
	local camera = workspace.CurrentCamera
	local saved = self.saved
	local back = tween(camera, 0.6, { CFrame = saved.cf, FieldOfView = saved.fov })
	tween(self.dof, 0.5, { NearIntensity = 0, FarIntensity = 0 })
	tween(self.grade, 0.5, { TintColor = Color3.new(1, 1, 1), Contrast = 0, Saturation = 0, Brightness = 0 })
	for _, d in self.gui:GetDescendants() do
		if d:IsA("TextLabel") then
			tween(d, 0.25, { TextTransparency = 1 })
		elseif d:IsA("Frame") then
			tween(d, 0.25, { BackgroundTransparency = 1 })
		elseif d:IsA("ImageLabel") then
			tween(d, 0.25, { ImageTransparency = 1 })
		end
	end
	local function restore()
		if self.restored then
			return
		end
		self.restored = true
		if closing == self then
			closing = nil
		end
		if camera.CameraType == Enum.CameraType.Scriptable then
			camera.CameraType = saved.type
		end
		self.dof:Destroy()
		self.grade:Destroy()
		self.gui:Destroy()
		self.pickEvent:Destroy()
		for _, d in self.ghosted do
			d.LocalTransparencyModifier = 0
		end
		if self.ik then
			self.ik:Destroy()
		end
		if self.humanoid and self.humanoid.Parent then
			self.humanoid.AutoRotate = if self.autoRotate == nil then true else self.autoRotate
		end
		for _, g in self.hidden do
			if g.Parent then
				g.Enabled = true
			end
		end
		for t, on in self.core do
			pcall(StarterGui.SetCoreGuiEnabled, StarterGui, t, on)
		end
		if self.controls then
			pcall(self.controls.Enable, self.controls)
		end
		ProximityPromptService.MaxPromptsVisible = saved.prompts
	end
	self.finish = restore
	closing = self
	back.Completed:Once(restore)
end

function CinematicDialogue:isOpen(): boolean
	return not self.closed
end

return CinematicDialogue
