--!nonstrict
-- CLIENT. The small on-screen quest card: name, objective, progress, hint. Draws only what the server
-- sent; hides itself in battle, in dialogue and shop scenes, and while a menu is open.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local INK, PANEL = Color3.fromHex("0D1119"), Color3.fromHex("15171C") -- DesignUI Theme values
local WHITE, MUTED, GOLD, GREEN = Color3.new(1, 1, 1), Color3.fromHex("CFCFD3"), Color3.fromHex("FFD23C"), Color3.fromHex("6AE454")
local Tracker = {}

local function label(parent: Instance, order: number, size: number, weight: Enum.FontWeight, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.LayoutOrder = 1, order
	l.FontFace, l.TextSize, l.TextColor3 = Font.fromName("Montserrat", weight), size, color
	l.TextXAlignment, l.TextWrapped = Enum.TextXAlignment.Left, true
	l.Size, l.AutomaticSize = UDim2.fromScale(1, 0), Enum.AutomaticSize.Y
	l.Parent = parent
	local s = Instance.new("UIStroke")
	s.Thickness, s.Color, s.Parent = 1.2, INK, l
	return l
end

-- isBusy(): true while a dialogue or shop scene of this client is open
function Tracker.new(isBusy: () -> boolean): any
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "Phase18Tracker", false, 5
	local card = Instance.new("Frame")
	card.Name, card.Position, card.Visible = "Card", UDim2.fromOffset(12, 10), false -- nothing to show before the first quest
	card.Size, card.AutomaticSize = UDim2.fromOffset(236, 0), Enum.AutomaticSize.Y
	card.BackgroundColor3, card.BackgroundTransparency, card.Active = PANEL, 0.2, false
	card.Parent = gui
	local corner, stroke, pad, list, scale = Instance.new("UICorner"), Instance.new("UIStroke"), Instance.new("UIPadding"), Instance.new("UIListLayout"), Instance.new("UIScale")
	corner.CornerRadius, corner.Parent = UDim.new(0, 8), card
	stroke.Thickness, stroke.Color, stroke.Parent = 2, INK, card
	pad.PaddingTop, pad.PaddingBottom, pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 8), UDim.new(0, 8), UDim.new(0, 10), UDim.new(0, 10)
	pad.Parent = card
	list.SortOrder, list.Padding, list.Parent = Enum.SortOrder.LayoutOrder, UDim.new(0, 3), card
	scale.Parent = card
	local title = label(card, 1, 15, Enum.FontWeight.Heavy, GOLD)
	local objective = label(card, 2, 13, Enum.FontWeight.SemiBold, WHITE)
	local hint = label(card, 3, 12, Enum.FontWeight.Medium, MUTED)
	title.Name, objective.Name, hint.Name = "Title", "Objective", "Hint"

	local self = { gui = gui, card = card }
	local quests: { any } = {}
	function self.update()
		local view = nil
		for _, q in quests do
			if player:GetAttribute("QuestUntracked_" .. q.key) ~= true then view = q break end
		end
		-- The card, not the ScreenGui: CinematicDialogue switches every ScreenGui off and back on.
		card.Visible = view ~= nil and not isBusy() and player:GetAttribute("InBattle") ~= true and not player:GetAttribute("MenuOpen")
		if view then
			title.Text = string.upper(view.name)
			objective.Text = (view.objective or "") .. (if view.goal then ` ({view.progress}/{view.goal})` else "")
			objective.TextColor3 = if view.returnToNpc then GREEN else WHITE
			hint.Text, hint.Visible = view.hint or "", view.hint ~= nil
		end
	end
	function self.set(list: { any })
		quests = list
		self.update()
	end
	local connections = {}
	table.insert(connections, player.AttributeChanged:Connect(function(name)
		if name == "InBattle" or name == "MenuOpen" or name:find("^QuestUntracked_") then self.update() end
	end))
	local camera = Workspace.CurrentCamera
	local function fit()
		local h = camera.ViewportSize.Y
		scale.Scale = math.clamp(h / 800, 0.9, 1.4) -- never smaller: the hint is 12 px
		-- Phones: the menu buttons start right under the top bar, so the card stands beside them.
		card.Position = if h < 500 then UDim2.fromOffset(math.round(h * 0.4), 4) else UDim2.fromOffset(12, 10)
	end
	table.insert(connections, camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit))
	fit()
	function self.destroy()
		for _, c in connections do c:Disconnect() end
		gui:Destroy()
	end
	gui.Parent = player:WaitForChild("PlayerGui")
	return self
end

return Tracker
