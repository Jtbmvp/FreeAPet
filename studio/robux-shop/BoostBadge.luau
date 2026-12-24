--!strict
-- HUD timers of the player's own 2x potions (2026-12-23): one small icon + clock per running boost, in a row
-- just above the cash. It hangs from the HUD's LuckSlot, so it follows the same pin and scale.
-- Reads the Boost_<kind> attributes set by BoostService (server time the boost ends; -1 = Lifetime, no timer).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shop = require(ReplicatedStorage.Shared.Config.RobuxShop)

local BoostBadge = {}
local INK = Color3.fromRGB(20, 22, 28)

function BoostBadge.Start()
	local player = Players.LocalPlayer
	local slot = player:WaitForChild("PlayerGui"):WaitForChild("PetBattles"):WaitForChild("Root"):WaitForChild("Stage"):WaitForChild("HUD"):WaitForChild("LuckSlot")
	local row = Instance.new("Frame")
	row.Name = "Boosts"
	row.BackgroundTransparency = 1
	row.Position = UDim2.fromOffset(0, -196)
	row.Size = UDim2.fromOffset(620, 54)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, 14)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = row
	local clocks: { [string]: { frame: Frame, text: TextLabel } } = {}
	for i, kind in Shop.kinds do
		local frame = Instance.new("Frame")
		frame.Name = kind.id
		frame.BackgroundTransparency = 1
		frame.Size = UDim2.fromOffset(178, 54)
		frame.LayoutOrder = i
		frame.Visible = false
		local icon = Instance.new("ImageLabel")
		icon.Name = "Icon"
		icon.BackgroundTransparency = 1
		icon.Image = Shop.Icon(Shop.PotionById(kind.id .. "30") :: Shop.Potion)
		icon.ScaleType = Enum.ScaleType.Fit
		icon.Size = UDim2.fromOffset(54, 54)
		icon.Parent = frame
		local text = Instance.new("TextLabel")
		text.Name = "Time"
		text.BackgroundTransparency = 1
		text.Position = UDim2.fromOffset(60, 9)
		text.Size = UDim2.fromOffset(118, 36)
		text.FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
		text.TextScaled = true
		text.TextXAlignment = Enum.TextXAlignment.Left
		text.TextColor3 = Color3.fromHex(kind.color)
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 4
		stroke.Color = INK
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		stroke.Parent = text
		text.Parent = frame
		frame.Parent = row
		clocks[kind.id] = { frame = frame, text = text }
	end
	row.Parent = slot
	while row.Parent do
		for id, clock in clocks do
			local ends = player:GetAttribute(Shop.BoostAttribute(id))
			local left = if typeof(ends) == "number" then math.ceil(ends - Workspace:GetServerTimeNow()) else 0
			clock.frame.Visible = left > 0
			if left > 0 then
				clock.text.Text = if left >= 3600
					then string.format("%d:%02d:%02d", left // 3600, (left // 60) % 60, left % 60)
					else string.format("%d:%02d", left // 60, left % 60)
			end
		end
		task.wait(0.25)
	end
end

return BoostBadge
