--!strict
-- ProximityPrompt StyleCustom renderer (Nova). Visual copied from the Chefe's reference screenshot:
-- a small dark rounded panel beside the object, a round-cornered outlined "E" key and the action text.
-- Nothing else: no theme, no studs, no extra effects. Input stays native (the prompt owns E / ButtonX);
-- pointer/touch only calls prompt:InputHoldBegin()/InputHoldEnd(). No CAS, no remotes, no Press.
--
-- Contract (ContextActions.SetPromptRenderer): Mount(prompt) -> true only after Shown/Hidden/hold/cleanup
-- are installed; Unmount(prompt) is idempotent, also for a partial mount.
--   ContextActions.SetPromptRenderer(require(script.Parent.ProximityPromptRenderer))

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local ProximityPromptRenderer = {}

local FONT = Enum.Font.GothamMedium
local PANEL = Color3.fromRGB(32, 32, 35)
local KEY_LINE = Color3.fromRGB(196, 196, 202)
local KEY_TEXT = Color3.fromRGB(228, 228, 233)
local TEXT = Color3.fromRGB(255, 255, 255)
local TEXT_DIM = Color3.fromRGB(176, 176, 182)
local PANEL_ALPHA, FILL_ALPHA = 0.18, 0.82
local FOLLOW = "ProximityPromptBoxes" -- render step that keeps the boxes on their places
local FADE_IN, FADE_OUT, FILL_RESET = 0.12, 0.1, 0.1

type Mode = "keyboard" | "gamepad" | "touch"
type Metrics = {
	h: number,
	key: number,
	text: number,
	small: number,
	padL: number,
	padR: number,
	gap: number,
	radius: number,
	keyRadius: number,
}
-- Same proportions as the reference (panel ~2.3:1, key ~0.64 of the height); touch is larger to tap.
local DESKTOP: Metrics =
	{ h = 44, key = 28, text = 18, small = 12, padL = 8, padR = 14, gap = 10, radius = 8, keyRadius = 5 }
local TOUCH: Metrics =
	{ h = 56, key = 0, text = 22, small = 14, padL = 16, padR = 18, gap = 0, radius = 10, keyRadius = 6 }

type State = {
	prompt: ProximityPrompt,
	gui: ScreenGui,
	anchor: Instance?, -- part or attachment the box belongs to
	lift: Vector3, -- from the anchor's centre, along its own axes
	group: Frame,
	fade: NumberValue, -- 0 = hidden, 1 = shown
	key: Frame,
	glyph: TextLabel,
	image: ImageLabel,
	column: Frame,
	object: TextLabel,
	action: TextLabel,
	fill: Frame,
	hit: TextButton,
	conns: { RBXScriptConnection },
	mode: Mode,
	shown: boolean,
	pointer: InputObject?,
	holding: boolean, -- we called InputHoldBegin and owe an InputHoldEnd
	token: number,
	tween: Tween?,
	fillTween: Tween?,
}

local states: { [ProximityPrompt]: State } = setmetatable({}, { __mode = "k" }) :: any

local function currentMode(): Mode
	local last = UserInputService:GetLastInputType()
	if last == Enum.UserInputType.Touch then
		return "touch"
	end
	if string.sub(last.Name, 1, 7) == "Gamepad" then
		return "gamepad"
	end
	if
		last == Enum.UserInputType.Keyboard
		or last == Enum.UserInputType.MouseButton1
		or last == Enum.UserInputType.MouseMovement
	then
		return "keyboard"
	end
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		return "touch"
	end
	return "keyboard"
end

local function adorneeOf(prompt: ProximityPrompt): Instance?
	local parent = prompt.Parent
	if parent == nil then
		return nil
	end
	if parent:IsA("BasePart") or parent:IsA("Attachment") then
		return parent
	end
	if parent:IsA("Model") then
		return parent.PrimaryPart or parent:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

local function textWidth(text: string, size: number): number
	if text == "" then
		return 0
	end
	local ok, bounds = pcall(function()
		return TextService:GetTextSize(text, size, FONT, Vector2.new(1000, 1000))
	end)
	return if ok then math.ceil(bounds.X) else #text * size * 0.55
end

local function cancel(tween: Tween?)
	if tween then
		tween:Cancel()
	end
end

local function endHold(state: State)
	state.pointer = nil
	if state.holding then
		state.holding = false
		pcall(function()
			state.prompt:InputHoldEnd()
		end)
	end
end

local function setFill(state: State, alpha: number, duration: number)
	cancel(state.fillTween)
	state.fillTween = nil
	if duration <= 0 then
		state.fill.Size = UDim2.fromScale(alpha, 1)
		return
	end
	local tween = TweenService:Create(
		state.fill,
		TweenInfo.new(duration, Enum.EasingStyle.Linear),
		{ Size = UDim2.fromScale(alpha, 1) }
	)
	state.fillTween = tween
	tween:Play()
end

-- Resizes everything from the prompt's current text/key and the input mode (keyboard, gamepad, touch).
local function layout(state: State)
	local prompt = state.prompt
	local m = if state.mode == "touch" then TOUCH else DESKTOP
	local hasKey = state.mode ~= "touch"
	local actionText = prompt.ActionText
	local objectText = prompt.ObjectText
	local hasObject = objectText ~= ""

	state.action.Text = actionText
	state.action.TextSize = m.text
	state.object.Text = objectText
	state.object.TextSize = m.small
	state.object.Visible = hasObject
	state.object.Size = UDim2.new(1, 0, 0, m.small + 2)
	state.action.Size = UDim2.new(1, 0, 0, m.text + 2)

	local textW = math.max(textWidth(actionText, m.text), textWidth(objectText, m.small))
	local keyW = if hasKey then m.key + DESKTOP.gap else 0
	local width = m.padL + keyW + textW + m.padR
	local height = m.h
	if hasObject then
		height = math.max(height, m.small + m.text + 20)
	end

	state.group.Size = UDim2.fromOffset(width, height)
	local panelCorner = state.group:FindFirstChildOfClass("UICorner") :: UICorner
	panelCorner.CornerRadius = UDim.new(0, m.radius);
	(state.fill:FindFirstChildOfClass("UICorner") :: UICorner).CornerRadius = UDim.new(0, m.radius)

	state.key.Visible = hasKey
	state.key.Size = UDim2.fromOffset(m.key, m.key)
	state.key.Position = UDim2.new(0, m.padL, 0.5, 0)
	local keyCorner = state.key:FindFirstChildOfClass("UICorner") :: UICorner
	keyCorner.CornerRadius = UDim.new(0, m.keyRadius)

	if state.mode == "gamepad" then
		local ok, image = pcall(function()
			return UserInputService:GetImageForKeyCode(prompt.GamepadKeyCode)
		end)
		state.image.Image = if ok then image else ""
		state.image.Visible = ok and image ~= ""
		state.glyph.Visible = not state.image.Visible
	else
		state.image.Visible = false
		state.glyph.Visible = true
	end
	state.glyph.Text = UserInputService:GetStringForKeyCode(prompt.KeyboardKeyCode)
	state.glyph.TextSize = math.floor(m.key * 0.58)

	state.column.Position = UDim2.new(0, m.padL + keyW, 0.5, 0)
	state.column.Size = UDim2.fromOffset(textW, if hasObject then m.small + m.text + 4 else m.text + 2)
	state.hit.Active = prompt.ClickablePrompt
end

-- The box is drawn on the screen itself, over the exact spot of its place in the world. It moves after the camera has
-- finished its frame, so it never lags behind it: a box carried in front of the camera shook with every turn (2026-12-23).
local following: { [State]: boolean } = {}
local bound = false

local function place(state: State)
	local anchor, camera = state.anchor, Workspace.CurrentCamera
	if not anchor or not camera then
		return
	end
	local frame = if anchor:IsA("Attachment") then anchor.WorldCFrame else (anchor :: BasePart).CFrame
	local at = camera:WorldToViewportPoint(frame:PointToWorldSpace(state.lift))
	local offset = state.prompt.UIOffset
	-- No box over a battle: whoever fights is not standing in front of anything.
	state.group.Visible = at.Z > 0 and Players.LocalPlayer:GetAttribute("InBattle") ~= true
	state.group.Position = UDim2.fromOffset(math.round(at.X + offset.X), math.round(at.Y + offset.Y))
end

local function hold(state: State)
	following[state] = true
	place(state)
	if not bound then
		bound = true
		RunService:BindToRenderStep(FOLLOW, Enum.RenderPriority.Last.Value, function()
			for one in following do
				place(one)
			end
		end)
	end
end

local function release(state: State)
	following[state] = nil
	-- A conversation hides every screen and shows them again: a box that ended meanwhile came back unseen and took the clicks.
	state.group.Visible = false
	if bound and next(following) == nil then
		bound = false
		RunService:UnbindFromRenderStep(FOLLOW)
	end
end

local function hide(state: State, instant: boolean)
	state.shown = false
	state.token += 1
	local token = state.token
	endHold(state)
	setFill(state, 0, 0)
	cancel(state.tween)
	state.tween = nil
	if instant then
		state.fade.Value = 0
		state.gui.Enabled = false
		release(state)
		return
	end
	local tween = TweenService:Create(
		state.fade,
		TweenInfo.new(FADE_OUT, Enum.EasingStyle.Quad),
		{ Value = 0 }
	)
	state.tween = tween
	tween.Completed:Connect(function()
		if state.token == token and not state.shown then
			state.gui.Enabled = false
			release(state)
		end
	end)
	tween:Play()
end

local function show(state: State)
	local adornee = adorneeOf(state.prompt)
	if adornee == nil then
		return
	end
	state.shown = true
	state.token += 1
	state.mode = currentMode()
	layout(state)
	state.anchor = adornee
	-- optional prompt attribute PromptStudsOffset (Vector3): moves the box off its part's centre, e.g. the interior
	-- doors, whose centre sits at head height.
	local lift = state.prompt:GetAttribute("PromptStudsOffset")
	state.lift = if typeof(lift) == "Vector3" then lift else Vector3.zero
	hold(state)
	state.gui.Enabled = true
	cancel(state.tween)
	local tween = TweenService:Create(
		state.fade,
		TweenInfo.new(FADE_IN, Enum.EasingStyle.Quad),
		{ Value = 1 }
	)
	state.tween = tween
	tween:Play()
end

local function build(prompt: ProximityPrompt, playerGui: PlayerGui): State
	local gui = Instance.new("ScreenGui")
	gui.Name = "ProximityPromptStyle"
	gui.Enabled = false
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.None -- same coordinates as the camera's viewport
	gui.DisplayOrder = -10 -- under the HUD and every window
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	-- A plain frame, never a CanvasGroup: that one keeps a picture of its content, and in the lobby it kept one
	-- taken without the key and the words (an empty box, 2026-12-23).
	local group = Instance.new("Frame")
	group.Name = "Panel"
	group.AnchorPoint = Vector2.new(0.5, 0.5)
	group.BackgroundColor3 = PANEL
	group.BorderSizePixel = 0
	group.Parent = gui
	Instance.new("UICorner").Parent = group

	-- Hold progress (Battle only): a light wash filling the panel from the left.
	local fill = Instance.new("Frame")
	fill.Name = "HoldFill"
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(0, 1)
	fill.ZIndex = 1
	fill.Parent = group
	Instance.new("UICorner").Parent = fill

	local key = Instance.new("Frame")
	key.Name = "Key"
	key.AnchorPoint = Vector2.new(0, 0.5)
	key.BackgroundTransparency = 1
	key.BorderSizePixel = 0
	key.ZIndex = 2
	key.Parent = group
	Instance.new("UICorner").Parent = key
	local line = Instance.new("UIStroke")
	line.Color = KEY_LINE
	line.Thickness = 1.5
	line.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	line.Parent = key

	local glyph = Instance.new("TextLabel")
	glyph.Name = "Glyph"
	glyph.BackgroundTransparency = 1
	glyph.Size = UDim2.fromScale(1, 1)
	glyph.Font = FONT
	glyph.TextColor3 = KEY_TEXT
	glyph.TextSize = 16
	glyph.ZIndex = 3
	glyph.Parent = key

	local image = Instance.new("ImageLabel")
	image.Name = "GlyphImage"
	image.BackgroundTransparency = 1
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.Position = UDim2.fromScale(0.5, 0.5)
	image.Size = UDim2.fromScale(0.8, 0.8)
	image.Visible = false
	image.ZIndex = 3
	image.Parent = key

	local column = Instance.new("Frame")
	column.Name = "Text"
	column.AnchorPoint = Vector2.new(0, 0.5)
	column.BackgroundTransparency = 1
	column.BorderSizePixel = 0
	column.ZIndex = 2
	column.Parent = group
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Parent = column

	local object = Instance.new("TextLabel")
	object.Name = "Object"
	object.LayoutOrder = 1
	object.BackgroundTransparency = 1
	object.Font = FONT
	object.TextColor3 = TEXT_DIM
	object.TextXAlignment = Enum.TextXAlignment.Left
	object.ZIndex = 3
	object.Parent = column

	local action = Instance.new("TextLabel")
	action.Name = "Action"
	action.LayoutOrder = 2
	action.BackgroundTransparency = 1
	action.Font = FONT
	action.TextColor3 = TEXT
	action.TextXAlignment = Enum.TextXAlignment.Left
	action.ZIndex = 3
	action.Parent = column

	local hit = Instance.new("TextButton")
	hit.Name = "Hit"
	hit.BackgroundTransparency = 1
	hit.Text = ""
	hit.AutoButtonColor = false
	hit.Size = UDim2.fromScale(1, 1)
	hit.ZIndex = 5
	hit.Parent = group

	local fade = Instance.new("NumberValue")
	fade.Name = "Fade"
	fade.Parent = gui
	local function paint()
		local function at(rest: number): number
			return 1 - (1 - rest) * math.clamp(fade.Value, 0, 1)
		end
		group.BackgroundTransparency, fill.BackgroundTransparency = at(PANEL_ALPHA), at(FILL_ALPHA)
		line.Transparency, image.ImageTransparency = at(0), at(0)
		glyph.TextTransparency, object.TextTransparency, action.TextTransparency = at(0), at(0), at(0)
	end
	fade.Changed:Connect(paint)
	paint()

	gui.Parent = playerGui
	return {
		prompt = prompt,
		gui = gui,
		anchor = nil,
		lift = Vector3.zero,
		group = group,
		fade = fade,
		key = key,
		glyph = glyph,
		image = image,
		column = column,
		object = object,
		action = action,
		fill = fill,
		hit = hit,
		conns = {},
		mode = currentMode(),
		shown = false,
		pointer = nil,
		holding = false,
		token = 0,
		tween = nil,
		fillTween = nil,
	}
end

function ProximityPromptRenderer.Unmount(prompt: ProximityPrompt)
	local state = states[prompt]
	if state == nil then
		return
	end
	states[prompt] = nil
	release(state)
	endHold(state)
	cancel(state.tween)
	cancel(state.fillTween)
	for _, conn in state.conns do
		conn:Disconnect()
	end
	table.clear(state.conns)
	state.gui:Destroy()
end

local function install(prompt: ProximityPrompt, state: State)
	local conns = state.conns
	local function relayout()
		layout(state)
	end

	table.insert(
		conns,
		prompt.PromptShown:Connect(function()
			show(state)
		end)
	)
	table.insert(
		conns,
		prompt.PromptHidden:Connect(function()
			hide(state, false)
		end)
	)
	-- Hold progress comes from the prompt itself (keyboard, gamepad or our pointer), so it always matches the server window.
	table.insert(
		conns,
		prompt.PromptButtonHoldBegan:Connect(function()
			if prompt.HoldDuration > 0 then
				setFill(state, 0, 0)
				setFill(state, 1, prompt.HoldDuration)
			end
		end)
	)
	table.insert(
		conns,
		prompt.PromptButtonHoldEnded:Connect(function()
			setFill(state, 0, FILL_RESET)
		end)
	)
	for _, property in
		{ "ActionText", "ObjectText", "KeyboardKeyCode", "GamepadKeyCode", "UIOffset", "ClickablePrompt" }
	do
		table.insert(conns, prompt:GetPropertyChangedSignal(property):Connect(relayout))
	end
	table.insert(
		conns,
		UserInputService.LastInputTypeChanged:Connect(function()
			local mode = currentMode()
			if mode ~= state.mode then
				state.mode = mode
				layout(state)
			end
		end)
	)

	-- Pointer / touch: the whole panel is the button. Release anywhere ends the hold (like holding E).
	table.insert(
		conns,
		state.hit.InputBegan:Connect(function(input: InputObject)
			if state.holding or not state.shown or not prompt.ClickablePrompt or not prompt.Enabled then
				return
			end
			if
				input.UserInputType ~= Enum.UserInputType.MouseButton1
				and input.UserInputType ~= Enum.UserInputType.Touch
			then
				return
			end
			state.pointer = input
			state.holding = true
			prompt:InputHoldBegin()
		end)
	)
	table.insert(
		conns,
		UserInputService.InputEnded:Connect(function(input: InputObject)
			if state.pointer ~= nil and input == state.pointer then
				endHold(state)
			end
		end)
	)
	-- One box only (2026-12-23). A place that streams out and back in gives the prompt its server Style again (Default),
	-- and Roblox then draws its own box beside this one. While this box is mounted the Style stays Custom.
	local function own()
		if prompt.Style == Enum.ProximityPromptStyle.Custom then
			return
		end
		prompt.Style = Enum.ProximityPromptStyle.Custom
		if state.shown and prompt.Enabled then -- Roblox's box is already up: only hiding the prompt takes it away
			prompt.Enabled = false
			prompt.Enabled = true
		end
	end
	table.insert(conns, prompt:GetPropertyChangedSignal("Style"):Connect(own))
	-- The prompt left the world (streamed out, respawn, target change, destroy): hide and release; ContextActions unmounts.
	table.insert(
		conns,
		prompt.AncestryChanged:Connect(function()
			if not prompt:IsDescendantOf(Workspace) then
				hide(state, true)
				return
			end
			own()
			if state.shown then
				state.anchor = adorneeOf(prompt)
			end
		end)
	)
	own()
	table.insert(
		conns,
		prompt.Destroying:Connect(function()
			ProximityPromptRenderer.Unmount(prompt)
		end)
	)
	layout(state)
end

function ProximityPromptRenderer.Mount(prompt: ProximityPrompt): boolean
	if typeof(prompt) ~= "Instance" or not prompt:IsA("ProximityPrompt") then
		return false
	end
	if states[prompt] ~= nil then
		return true
	end
	local player = Players.LocalPlayer
	local playerGui = if player then player:FindFirstChildOfClass("PlayerGui") else nil
	if playerGui == nil then
		return false
	end
	local ok = pcall(function()
		local state = build(prompt, playerGui)
		states[prompt] = state -- registered first so a failed install is still cleaned up by Unmount
		install(prompt, state)
	end)
	if not ok then
		ProximityPromptRenderer.Unmount(prompt)
		return false
	end
	return true
end

return table.freeze(ProximityPromptRenderer)
