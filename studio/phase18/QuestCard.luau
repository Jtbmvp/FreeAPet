--!nonstrict
-- CLIENT. A short card on the left while the player is still talking: a quest was accepted, or what it gave.
-- The game's own notifications are hidden during a conversation, so without it nobody would see either.
-- It takes no input, covers no answer and leaves by itself. The server says what was given; this only draws it.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Card = { SECONDS = 6 }
local W, HEAD, ROW = 520, 74, 74

local function cash(n: number): string
	return "$" .. (string.format("%d", n):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

-- The rows of a card: { icon, text }. body = the server's "Card" message.
function Card.rows(body: any, icons: any): { { string } }
	local rows = {}
	if (body.cash or 0) > 0 then table.insert(rows, { icons.cash, cash(body.cash) }) end
	if (body.xp or 0) > 0 then table.insert(rows, { icons.exp or icons.star, `{body.xp} EXP`, "D58CFF" }) end
	if body.capsule then table.insert(rows, { body.capsule.icon or icons.capsule, "1 " .. body.capsule.name }) end
	if body.unlocked then table.insert(rows, { icons.release, body.unlocked .. " unlocked" }) end
	return rows
end

local current: ScreenGui? = nil
function Card.hide()
	if current then current:Destroy() current = nil end
end

function Card.show(body: any)
	Card.hide()
	local player = Players.LocalPlayer
	local Core = player.PlayerScripts.Client.DesignUI.Core
	local Html, Theme = require(Core.Html), require(Core.Theme)
	local done = body.kind ~= "Accepted"
	local rows = Card.rows(body, Html.Icons)
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn, gui.DisplayOrder, gui.IgnoreGuiInset = "Phase18QuestCard", false, 85, true -- above the dialogue
	local tall = HEAD + 78 + (if body.text then 84 else 0) + #rows * ROW + (if #rows > 0 then 12 else 0)
	local card = Html.box(gui, { name = "Card", w = W, h = tall, bg = Html.GLASS, alpha = 0.9, r = 8, b = 5 })
	local middle = if Workspace.CurrentCamera.ViewportSize.Y < 500 then 0.66 else 0.6 -- phones: below the speaker's portrait
	card.AnchorPoint, card.Position = Vector2.new(0, 0.5), UDim2.new(0, 36, middle, 0)
	local head = Html.box(card, { name = "Head", w = W, h = HEAD, r = 8, b = 5, grad = if done then Theme.Grad.Gold else Theme.Grad.Green })
	Html.studs(head, 8)
	Html.label(head, { name = "Title", text = body.title, ts = 36, stroke = 8, z = 3 })
	Html.label(card, { name = "Quest", text = body.quest, x = 20, y = HEAD + 10, w = W - 40, h = 56, ts = 32, stroke = 7, color = Theme.Colors.GoldLight })
	local y = HEAD + 70
	if body.text then
		Html.label(card, { name = "Text", text = body.text, x = 24, y = y, w = W - 48, h = 80, ts = 25, font = "Bold", stroke = 5, wrap = true })
		y += 84
	end
	for i, row in rows do
		local at = y + (i - 1) * ROW
		Html.make("ImageLabel", card, { Name = "Icon" .. i, Image = row[1], ScaleType = Enum.ScaleType.Fit, Position = UDim2.fromOffset(44, at + 4), Size = UDim2.fromOffset(64, 64) })
		Html.label(card, { name = "Row" .. i, text = row[2], x = 126, y = at, w = W - 146, h = ROW, ts = 31, font = "Num", stroke = 7, ax = "Left", color = row[3] })
	end
	local scale = Html.make("UIScale", card)
	local size = Workspace.CurrentCamera.ViewportSize
	-- The answers start at 53% of the width; phones get a smaller card, never one that reaches them.
	local full = math.min(math.clamp(size.Y / 1080, 0.42, 1.6), size.X * 0.48 / W, size.Y * 0.62 / tall)
	scale.Scale = full * 0.7
	gui.Parent = player:WaitForChild("PlayerGui")
	current = gui
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = full }):Play()
	task.delay(Card.SECONDS, function()
		if current ~= gui then return end
		local out = TweenService:Create(card, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.new(0, -W * full - 60, middle, 0) })
		out:Play()
		out.Completed:Wait()
		if current == gui then Card.hide() end
	end)
end

return Card
