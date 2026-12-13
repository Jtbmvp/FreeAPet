--!strict
-- ReplicatedStorage.CinematicDialogue (2026-12-13): reusable close-up NPC dialogue (client).
-- Camera tweens to a shallow close framing of the NPC's face, subtle depth of field and a warm
-- grade; the NPC's line is large white serif text at the top (typewriter), the answers are a
-- numbered list on the right: gold number + cream text with a soft shadow, no boxes.
-- Pick with a click or the 1-4 keys; Esc / B leaves. Movement and HUD are off while it's open, but the
-- camera is not fixed: it orbits/zooms around the framed shot (right-drag, touch drag, wheel, pinch, stick).
--   local d = CinematicDialogue.open({ subject = model, focus = model.Head })
--   local i = d:ask("Hello there!", { "Hi.", "Bye." }) -- yields; index, or nil when closed
--   d:close()
local ContextActionService = game:GetService("ContextActionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer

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

export type Options = { subject: Model, focus: BasePart, distance: number?, fov: number?, side: ("left" | "right")? }

local function tween(inst: Instance, t: number, props: { [string]: any }, style: Enum.EasingStyle?)
	local tw = TweenService:Create(inst, TweenInfo.new(t, style or Enum.EasingStyle.Quart, Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.zAxis
end

-- Camera in front of the NPC, turned toward the player's side (max 60 degrees off his facing),
-- a little above eye level; the look point sits to the camera's right so he stands left of centre.
-- Base angle of the shot around his facing (radians, + = his right side).
local function baseAngle(opts: Options): number
	local head = opts.focus.Position
	local facing = flat(opts.subject:GetPivot().LookVector)
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local toViewer = if hrp then flat(hrp.Position - head) else facing
	local angle = math.atan2(facing:Cross(toViewer).Y, facing:Dot(toViewer))
	angle = math.clamp(angle, -math.rad(60), math.rad(60))
	if opts.side then -- keep the shot on one side (e.g. away from a held fishing rod); - = NPC's left
		local sign = if opts.side == "left" then -1 else 1
		angle = sign * math.clamp(math.abs(angle), math.rad(35), math.rad(60))
	end
	return angle
end

-- Orbit shot around his head: angle (yaw around his facing), pitch, distance; pulled in if a wall is behind.
local function shot(opts: Options, angle: number, pitch: number, distance: number): (CFrame, number)
	local head = opts.focus.Position
	local facing = flat(opts.subject:GetPivot().LookVector)
	local dir = CFrame.fromAxisAngle(Vector3.yAxis, angle):VectorToWorldSpace(facing)
	local axis = dir:Cross(Vector3.yAxis).Unit
	dir = CFrame.fromAxisAngle(axis, pitch):VectorToWorldSpace(dir)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { opts.subject, player.Character :: Instance }
	local lift = Vector3.new(0, 0.45, 0)
	local hit = workspace:Raycast(head, dir * distance + lift, params)
	if hit then
		distance = math.max(2.5, (hit.Position - head).Magnitude - 0.6)
	end
	local camPos = head + dir * distance + lift
	local forward = (head - camPos).Unit
	local right = forward:Cross(Vector3.yAxis).Unit
	local lookAt = head - Vector3.new(0, 0.55, 0) + right * (distance * 0.16)
	return CFrame.lookAt(camPos, lookAt), (head - camPos).Magnitude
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

	-- Camera, depth of field, warm grade.
	local startAngle = baseAngle(opts)
	local target, focusDistance = shot(opts, startAngle, 0, opts.distance or 6.5)
	camera.CameraType = Enum.CameraType.Scriptable
	tween(camera, 0.9, { CFrame = target, FieldOfView = opts.fov or 46 })
	-- The player's own character hides only if it stands in the shot (between camera and NPC).
	self.ghosted = {}
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if hrp then
		local a, b = target.Position, opts.focus.Position
		local ab = b - a
		local t = math.clamp((hrp.Position - a):Dot(ab) / ab:Dot(ab), 0, 1)
		if (a + ab * t - hrp.Position).Magnitude < 3.2 then
			for _, d in (character :: Model):GetDescendants() do
				if d:IsA("BasePart") or d:IsA("Decal") then
					d.LocalTransparencyModifier = 1
					table.insert(self.ghosted, d)
				end
			end
		end
	end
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
		self.lineShadow.Position = UDim2.new(0.5, 2, 0.055, 2)
		list.Padding = UDim.new(0, math.round(self.optionSize * 0.9))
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
		end
	end))
	ContextActionService:BindActionAtPriority("CinematicDialogueLeave", function(_, state)
		if state == Enum.UserInputState.Begin then
			self:close()
		end
		return Enum.ContextActionResult.Sink
	end, false, 3200, Enum.KeyCode.Escape, Enum.KeyCode.ButtonB)

	-- Free camera around the framed shot (not fixed): right-drag / one-finger drag / right stick orbit,
	-- wheel / pinch zooms, the cursor adds a gentle look-around. Clamped so his face stays in view.
	local MAX_TURN = math.rad(80) -- from his facing
	local yaw, pitch, dist = 0, 0, opts.distance or 6.5
	local goalYaw, goalPitch, goalDist = 0, 0, dist
	local stick = Vector2.zero
	local function clampGoals()
		goalYaw = math.clamp(goalYaw, -MAX_TURN - startAngle, MAX_TURN - startAngle)
		goalPitch = math.clamp(goalPitch, -math.rad(14), math.rad(40))
		goalDist = math.clamp(goalDist, 3.5, 13)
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
	local t0 = os.clock()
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
			local view = camera.ViewportSize
			local mouse = UserInputService:GetMouseLocation()
			local lookX = if view.X > 0 then math.clamp(mouse.X / view.X - 0.5, -0.5, 0.5) else 0
			local lookY = if view.Y > 0 then math.clamp(mouse.Y / view.Y - 0.5, -0.5, 0.5) else 0
			local t = os.clock() - t0
			local cf, d = shot(opts, startAngle + yaw - lookX * math.rad(8), pitch + lookY * math.rad(5), dist)
			camera.CFrame = cf * CFrame.new(math.sin(t * 0.35) * 0.05, math.sin(t * 0.5) * 0.03, 0)
			dof.FocusDistance = d
		end))
	end)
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

	for i, choice in choices do
		local row = Instance.new("TextButton")
		row.Name = "Option" .. i
		row.LayoutOrder = i
		row.Text = ""
		row.AutoButtonColor = false
		row.BackgroundTransparency = 1
		row.AutomaticSize = Enum.AutomaticSize.XY
		row.Size = UDim2.new()
		row.Parent = self.options
		local plain = `{i}. ["{choice}"]`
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
		label.Text = `<font color="{GOLD_HEX}">{i}.</font> ["{choice}"]`
		label.Parent = row
		local glow = Instance.new("UIStroke") -- soft dark halo, keeps it readable on bright grass/sky
		glow.Color = Color3.fromRGB(20, 14, 8)
		glow.Transparency = 0.72
		glow.Thickness = 1.6
		glow.Parent = label
		label.TextTransparency, shadow.TextTransparency = 1, 1
		tween(label, 0.3, { TextTransparency = 0 }, Enum.EasingStyle.Sine)
		tween(shadow, 0.3, { TextTransparency = 0.55 }, Enum.EasingStyle.Sine)
		row.MouseEnter:Connect(function()
			tween(label, 0.12, { TextColor3 = CREAM_HOVER, Position = UDim2.fromOffset(8, 0) })
			tween(shadow, 0.12, { Position = UDim2.fromOffset(10, 2) })
		end)
		row.MouseLeave:Connect(function()
			tween(label, 0.12, { TextColor3 = CREAM, Position = UDim2.new() })
			tween(shadow, 0.12, { Position = UDim2.fromOffset(2, 2) })
		end)
		row.Activated:Connect(function()
			self:_pick(i)
		end)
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
	self:_pick(nil)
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
