-- BuildOwnerBillboard (2026-11-29, run once in Studio Edit via the command bar / MCP).
-- Rebuilds ReplicatedStorage.OwnerBillboard (the base owner billboard template used by
-- Client.Controllers.BaseOwnerBillboards, which only needs descendants "Avatar" + "Name").
-- Look: rounded-square gold stud frame + blue avatar tile, white Montserrat Heavy name with a dark
-- stroke (no dark pill) and a gold "'s Base" label. The old template is backed up to
-- ServerStorage.AstraUiBackup_20261129. Also removes the physical Sign part of every base
-- (Workspace.Map.Bases.*.Sign; no script references it).
local RS = game:GetService("ReplicatedStorage")
local t = RS.OwnerBillboard
local backup = game.ServerStorage:FindFirstChild("AstraUiBackup_20261129") or Instance.new("Folder")
backup.Name = "AstraUiBackup_20261129"
backup.Parent = game.ServerStorage
local old = t:Clone()
old.Name = "OwnerBillboard_Before_20261129"
old.Parent = backup

local function c(cls, props, parent)
	local i = Instance.new(cls)
	for k, v in props do
		i[k] = v
	end
	i.Parent = parent
	return i
end
local DARK = Color3.fromHex("0D1119")
t:ClearAllChildren()
local frame = c("Frame", { Name = "AvatarFrame", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.02), Size = UDim2.fromScale(0.4, 0.6), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, t)
c("UIAspectRatioConstraint", { AspectRatio = 1 }, frame)
c("UICorner", { CornerRadius = UDim.new(0.26, 0) }, frame)
c("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("FFE07A"), Color3.fromHex("F0AA1C")) }, frame)
c("UIStroke", { Thickness = 3, Color = DARK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, frame)
local studs = c("ImageLabel", { Name = "Studs", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = "rbxassetid://139585613893189", ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromScale(0.25, 0.25), ImageTransparency = 0.55 }, frame)
c("UICorner", { CornerRadius = UDim.new(0.26, 0) }, studs)
local av = c("ImageLabel", { Name = "Avatar", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.8), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 2, ScaleType = Enum.ScaleType.Crop }, frame)
c("UICorner", { CornerRadius = UDim.new(0.22, 0) }, av)
c("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("8ED8FF"), Color3.fromHex("3E9BE0")) }, av)
c("UIStroke", { Thickness = 2, Color = DARK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, av)
local name = c("TextLabel", { Name = "Name", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.645), Size = UDim2.fromScale(1, 0.2), BackgroundTransparency = 1, Text = "Player", TextScaled = true, TextColor3 = Color3.new(1, 1, 1), FontFace = Font.fromName("Montserrat", Enum.FontWeight.Heavy) }, t)
c("UIStroke", { Thickness = 3, Color = DARK, LineJoinMode = Enum.LineJoinMode.Round }, name)
c("UITextSizeConstraint", { MaxTextSize = 38 }, name)
local sub = c("TextLabel", { Name = "Suffix", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.845), Size = UDim2.fromScale(0.7, 0.13), BackgroundTransparency = 1, Text = "'s Base", TextScaled = true, TextColor3 = Color3.fromHex("FFD23C"), FontFace = Font.fromName("FredokaOne") }, t)
c("UIStroke", { Thickness = 2.5, Color = DARK, LineJoinMode = Enum.LineJoinMode.Round }, sub)
c("UITextSizeConstraint", { MaxTextSize = 24 }, sub)

for _, base in workspace.Map.Bases:GetChildren() do
	local sign = base:FindFirstChild("Sign")
	if sign then
		sign:Destroy()
	end
end
