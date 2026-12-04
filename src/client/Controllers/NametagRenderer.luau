--!strict
-- Pet nametag template + decorator. Three centred lines, no plate (reference 29-11-2026):
--   1) rarity in its rarity colour (+ "✨Mutation" in silver when the pet has one)
--   2) pet name, big white
--   3) income "$7/s" in green (model attribute PetIncome, set by AnimalService)
-- Thick black UIStroke on every line, Arcade font (the only Arcade text in the game). Text is filled by the PetNametags binder through
-- the labels named Name / Rarity / WildTag; this module adds Mutation and Income and the placement.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local RarityLabel = require(script.Parent.Parent.UI.RarityLabel)
local Format = require(ReplicatedStorage.Shared.Format)

local NametagRenderer = {}

local INK = Color3.new(0, 0, 0)
local SILVER = Color3.fromRGB(214, 222, 232)
local MONEY = Color3.fromRGB(92, 255, 84)

local NAME_SIZE = 30
local TOP_SIZE = 20
local INCOME_SIZE = 22

local HEAD_GAP = 0.35 -- studs between the top of the pet and the bottom of the tag
local FONT = Font.fromEnum(Enum.Font.Arcade)

local started = false
type Bound = { conns: { RBXScriptConnection }, undo: { () -> () } }
local decorated: { [Instance]: Bound } = {}

local function label(parent: Instance, name: string, size: number, order: number, color: Color3?): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.LayoutOrder = order
	text.BackgroundTransparency = 1
	text.AutomaticSize = Enum.AutomaticSize.X
	text.Size = UDim2.fromOffset(0, size + 4)
	text.FontFace = FONT
	text.TextSize = size
	text.TextColor3 = color or Color3.new(1, 1, 1)
	text.Text = ""
	text.TextWrapped = false
	text.TextXAlignment = Enum.TextXAlignment.Center
	local stroke = Instance.new("UIStroke")
	stroke.Color = INK
	stroke.Thickness = math.clamp(size * 0.12, 2, 4)
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	stroke.LineJoinMode = Enum.LineJoinMode.Miter
	stroke.Parent = text
	text.Parent = parent
	return text
end

-- The template (a BillboardGui without scripts). Size is in pixels: constant, readable on desktop and phone.
function NametagRenderer.Build(): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "PetNametag"
	gui.Size = UDim2.fromOffset(420, 100)
	gui.SizeOffset = Vector2.new(0, 0.5)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
	gui.LightInfluence = 0
	gui.AlwaysOnTop = false
	gui.MaxDistance = 40
	gui.Active = false
	gui.ResetOnSpawn = false

	local stack = Instance.new("Frame")
	stack.Name = "Stack"
	stack.AnchorPoint = Vector2.new(0.5, 1)
	stack.Position = UDim2.fromScale(0.5, 1)
	stack.Size = UDim2.fromScale(1, 1)
	stack.BackgroundTransparency = 1
	stack.Parent = gui
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Vertical
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Bottom
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 0)
	list.Parent = stack

	local line1 = Instance.new("Frame")
	line1.Name = "Line1"
	line1.LayoutOrder = 1
	line1.BackgroundTransparency = 1
	line1.AutomaticSize = Enum.AutomaticSize.X
	line1.Size = UDim2.fromOffset(0, TOP_SIZE + 4)
	line1.Parent = stack
	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.HorizontalAlignment = Enum.HorizontalAlignment.Center
	row.VerticalAlignment = Enum.VerticalAlignment.Center
	row.SortOrder = Enum.SortOrder.LayoutOrder
	row.Padding = UDim.new(0, 12)
	row.Parent = line1
	label(line1, "Rarity", TOP_SIZE, 1, nil)
	local mutation = label(line1, "Mutation", TOP_SIZE, 2, SILVER)
	mutation.Visible = false
	-- Kept for the binder (wild state); wild is never shown as a word.
	local wild = label(line1, "WildTag", TOP_SIZE, 3, nil)
	wild.Visible = false

	label(stack, "Name", NAME_SIZE, 2, nil)
	local income = label(stack, "Income", INCOME_SIZE, 3, MONEY)
	income.Visible = false
	return gui
end

local function release(gui: Instance)
	local bound = decorated[gui]
	if not bound then
		return
	end
	decorated[gui] = nil
	for _, connection in bound.conns do
		connection:Disconnect()
	end
	for _, undo in bound.undo do
		undo()
	end
end

function NametagRenderer.HeightOffset(model: Model): Vector3
	local primary = model.PrimaryPart
	if not primary then
		return Vector3.new(0, 3, 0)
	end
	local top, bottom = -math.huge, math.huge
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") and item.Transparency < 1 then
			local cf, size = item.CFrame, item.Size
			local halfY = (
				math.abs(cf.RightVector.Y) * size.X
				+ math.abs(cf.UpVector.Y) * size.Y
				+ math.abs(cf.LookVector.Y) * size.Z
			) / 2
			top = math.max(top, cf.Position.Y + halfY)
			bottom = math.min(bottom, cf.Position.Y - halfY)
		end
	end
	if top == -math.huge then
		-- Procedural legacy pets can have the primary itself as their visible body.
		top, bottom = primary.Position.Y + primary.Size.Y / 2, primary.Position.Y - primary.Size.Y / 2
	end
	-- Always just above the head: top of the visible geometry + a small fixed gap (the tag's
	-- bottom edge sits there via SizeOffset 0.5). Size is in pixels, so it never scales.
	return Vector3.new(0, top - primary.Position.Y + HEAD_GAP, 0)
end

-- Binds one nametag clone. Safe to call twice; cleans itself when the tag is destroyed.
function NametagRenderer.Decorate(gui: BillboardGui)
	if decorated[gui] then
		return
	end
	gui.SizeOffset = Vector2.new(0, 0.5)
	local list: { RBXScriptConnection } = {}
	local undo: { () -> () } = {}
	decorated[gui] = { conns = list, undo = undo }
	table.insert(
		list,
		gui.Destroying:Connect(function()
			release(gui)
		end)
	)

	local wildTag = gui:FindFirstChild("WildTag", true)
	local rarity = gui:FindFirstChild("Rarity", true)
	local mutation = gui:FindFirstChild("Mutation", true)
	local income = gui:FindFirstChild("Income", true)

	-- Wild is never a word: the binder writes "[Wild]", keep it hidden.
	if wildTag and wildTag:IsA("TextLabel") then
		local function hide()
			if wildTag.Visible then
				wildTag.Visible = false
			end
		end
		table.insert(list, wildTag:GetPropertyChangedSignal("Visible"):Connect(hide))
		hide()
	end

	if rarity and rarity:IsA("TextLabel") then
		table.insert(undo, RarityLabel.Bind(rarity))
	end

	local model = gui.Parent
	if model and model:IsA("Model") then
		local function details()
			if mutation and mutation:IsA("TextLabel") then
				local value = model:GetAttribute("Mutation")
				local has = typeof(value) == "string" and value ~= ""
				mutation.Text = if has then "✨" .. (value :: string) else ""
				mutation.Visible = has
			end
			if income and income:IsA("TextLabel") then
				local value = model:GetAttribute("PetIncome")
				local has = typeof(value) == "number" and value > 0
				income.Text = if has then "$" .. Format.Short(value :: number) .. "/s" else ""
				income.Visible = has
			end
		end
		details()
		table.insert(list, model:GetAttributeChangedSignal("Mutation"):Connect(details))
		table.insert(list, model:GetAttributeChangedSignal("PetIncome"):Connect(details))

		local function place()
			gui.StudsOffsetWorldSpace = NametagRenderer.HeightOffset(model)
		end
		place()
		-- Baby -> Juvenile -> Adult changes the model size: follow the level.
		table.insert(list, model:GetAttributeChangedSignal("PetLevel"):Connect(place))
		table.insert(list, model:GetAttributeChangedSignal("SpeciesId"):Connect(place))
		table.insert(list, model:GetPropertyChangedSignal("PrimaryPart"):Connect(place))
		table.insert(
			list,
			model.DescendantAdded:Connect(function(item)
				if item:IsA("BasePart") then
					task.defer(place)
				end
			end)
		)
		if model.PrimaryPart then
			table.insert(list, model.PrimaryPart:GetPropertyChangedSignal("Size"):Connect(place))
		end
	end
end

function NametagRenderer.Start()
	if started then
		return
	end
	started = true
	-- Always the current 3-line layout (replaces any older template on this client).
	local old = ReplicatedStorage:FindFirstChild("PetNametag")
	if old then
		old:Destroy()
	end
	NametagRenderer.Build().Parent = ReplicatedStorage
	task.spawn(function()
		local animals = Workspace:WaitForChild("Animals")
		animals.DescendantAdded:Connect(function(item)
			if item.Name == "PetNametag" and item:IsA("BillboardGui") then
				NametagRenderer.Decorate(item)
			end
		end)
		for _, item in animals:GetDescendants() do
			if item.Name == "PetNametag" and item:IsA("BillboardGui") then
				NametagRenderer.Decorate(item)
			end
		end
	end)
end

return NametagRenderer
