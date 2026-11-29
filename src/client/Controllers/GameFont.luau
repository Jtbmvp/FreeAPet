--!strict
-- One font for the whole game: every TextLabel/TextButton/TextBox in the
-- PlayerGui and in world BillboardGuis (now and later) uses the arcade face.
-- Debug text (Code) is left alone.

local Players = game:GetService("Players")

local GameFont = {}

local ARCADE = Font.fromEnum(Enum.Font.Arcade)
local SKIP = { [Enum.Font.Code] = true, [Enum.Font.Arcade] = true }

-- Arcade is wider than the old faces: text that no longer fits shrinks to fit
-- (TextScaled, capped at its designed size) instead of clipping.
local function fit(item: TextLabel | TextButton)
	if item.TextScaled or item.TextFits or item.Text == "" or item.AutomaticSize ~= Enum.AutomaticSize.None then
		return
	end
	if not item:FindFirstChildOfClass("UITextSizeConstraint") then
		local cap = Instance.new("UITextSizeConstraint")
		cap.MaxTextSize = math.max(1, math.floor(item.TextSize))
		cap.Parent = item
	end
	item.TextScaled = true
end

local function apply(item: Instance)
	if item:IsA("TextLabel") or item:IsA("TextButton") or item:IsA("TextBox") then
		if not SKIP[item.Font] then
			item.FontFace = ARCADE
		end
		if item:IsA("TextLabel") or item:IsA("TextButton") then
			local label = item :: TextLabel
			task.defer(fit, label)
			label:GetPropertyChangedSignal("TextFits"):Connect(function()
				fit(label)
			end)
		end
	end
end

local function watch(root: Instance)
	for _, item in root:GetDescendants() do
		apply(item)
	end
	root.DescendantAdded:Connect(function(item)
		task.defer(apply, item) -- after the creator finished setting its font
	end)
end

function GameFont.Start()
	local player = Players.LocalPlayer
	watch(player:WaitForChild("PlayerGui"))
	watch(workspace)
end

return GameFont
