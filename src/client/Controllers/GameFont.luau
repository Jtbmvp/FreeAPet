--!strict
-- One font for the whole game: every TextLabel/TextButton/TextBox in the
-- PlayerGui and in world BillboardGuis (now and later) uses the arcade face.
-- Debug text (Code) is left alone.

local Players = game:GetService("Players")

local GameFont = {}

local ARCADE = Font.fromEnum(Enum.Font.Arcade)
local SKIP = { [Enum.Font.Code] = true, [Enum.Font.Arcade] = true }

local function apply(item: Instance)
	if item:IsA("TextLabel") or item:IsA("TextButton") or item:IsA("TextBox") then
		if not SKIP[item.Font] then
			item.FontFace = ARCADE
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
