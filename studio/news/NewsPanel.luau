-- NewsPanel: every update on the left, the chosen one on the right. Content: Shared.Config.Updates.
-- Opened by the HUD's News button (DesignHud); UIManager blurs the world, hides the HUD and handles Esc / B.
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Core = script.Parent.Parent.Core
local Html, Theme, Motion, Signal = require(Core.Html), require(Core.Theme), require(Core.Motion), require(Core.Signal)
local G, C = Theme.Grad, Theme.Colors
local INK2 = Html.INK2

-- The window, in canvas units (1920 x 1080). The X stands outside, at the top right corner.
local X, Y, W, H = 346, 122, 1200, 836
local HEAD = 92 -- "All Updates"
local LIST_X, LIST_W = 14, 398
local BANNER_H, BANNER_GAP = 104, 12
local PAGE_X = 430
local PAGE_W = 748 -- the content; the scroll bar stands to its right
local PAD = 30 -- text and pictures inside the content

local NewsPanel = {}

local function picture(parent, image, z)
	local art = Html.make("ImageLabel", parent, {
		Name = "Picture", Image = image, ScaleType = Enum.ScaleType.Crop, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = z or 1,
	})
	return art, Html.make("UIScale", art)
end

-- Where a picture goes inside a rounded frame: under the border, so no corner of it shows outside.
local function window(face, w, h)
	return Html.box(face, { name = "Window", x = 3, y = 3, w = w - 6, h = h - 6, clip = true })
end

-- Colour over a picture, from clear to `alpha`.
local function tint(parent, c, rot, from, to, z)
	local f = Html.box(parent, { name = "Tint", size = UDim2.fromScale(1, 1), bg = c, z = z or 2 })
	local g = Instance.new("UIGradient")
	g.Rotation = rot
	g.Transparency = NumberSequence.new(1 - from, 1 - to)
	g.Parent = f
	return f
end

local function scroller(parent, name, x, y, w, h, bar)
	return Html.make("ScrollingFrame", parent, {
		Name = name, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = bar, ScrollBarImageColor3 = C.Muted2, VerticalScrollBarInset = Enum.ScrollBarInset.None,
		ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, ZIndex = 3,
	})
end

function NewsPanel.new(stage, updates)
	local self = { CloseRequested = Signal.new(), Opened = Signal.new(), Selected = nil }
	-- Root is wider than the window: the X belongs to it and opens with it.
	local root = Html.make("Frame", stage, {
		Name = "News", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(X + W / 2, Y + H / 2),
		Size = UDim2.fromOffset(W, H), Visible = false, ZIndex = Theme.Z.Panel,
	})
	local scale = Html.make("UIScale", root)
	local host = Html.make("CanvasGroup", stage, { Name = "NewsFade", Size = UDim2.fromOffset(1920, 1080), ZIndex = Theme.Z.Panel, Visible = false })
	self.Root = root
	Html.box(root, { name = "Shadow", y = 10, w = W, h = H, bg = Html.INK, alpha = 0.6, r = 8, z = 0 })
	local group = Html.box(root, { name = "Group", w = W, h = H, bg = Html.GLASS, alpha = Html.GLASS_ALPHA, r = 8, z = 1 })
	group.Active = true -- a click between two banners is not a click on the world behind
	Html.studs(group).ImageTransparency = 0.82
	Html.box(group, { name = "Border", w = W, h = H, r = 8, b = 6, bc = INK2, z = 8 })

	-- "All Updates": the header of the other windows, as wide as the list.
	local head = Html.box(group, { name = "Header", x = 6, y = 6, w = PAGE_X - 14, h = HEAD, grad = G.Blue, clip = true, z = 2 })
	Html.studs(head).ImageTransparency = 0.7
	Html.facets(head, HEAD * 2, HEAD, 1.8)
	Html.gloss(head, PAGE_X - 14, HEAD, { HEAD * 0.5, HEAD * 1.1, HEAD * 1.4, HEAD * 1.7, 0.12 })
	Html.shine(head, 60, 5.5, 0.22, 1, PAGE_X + 60)
	Html.box(head, { name = "Line", y = HEAD - 6, w = PAGE_X - 14, h = 6, bg = INK2, z = 3 })
	Html.label(head, { name = "Title", text = "All Updates", ts = 44, font = "Num", stroke = 10, strokeColor = INK2, x = 74, w = PAGE_X - 92, h = HEAD - 6, z = 4 })
	Html.icon(root, "news", { name = "BigIcon", x = -46, y = -50, w = 138, h = 138, rot = -14, z = 5 })
	Html.box(group, { name = "Split", x = PAGE_X - 8, y = 6, w = 6, h = H - 12, bg = INK2, z = 7 })

	local close = Html.closeX(root, { x = W + 10, y = 0, w = 84, z = 6 })
	close.Activated:Connect(function()
		self.CloseRequested:Fire()
	end)

	-- LEFT: the banners ---------------------------------------------------------------------------------
	local top = HEAD + 6
	local list = scroller(group, "Updates", 6, top, PAGE_X - 14, H - top - 6, 6)
	Html.make("UIListLayout", list, { Padding = UDim.new(0, BANNER_GAP), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Left })
	Html.make("UIPadding", list, { PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 14), PaddingLeft = UDim.new(0, LIST_X - 6) })
	local banners = {}
	local function banner(i, update)
		local grad = G[update.grad] or G.Blue
		local b = { hover = false }
		local button = Html.make("TextButton", list, { Name = "Update" .. i, Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(LIST_W, BANNER_H), LayoutOrder = i })
		local face = Html.box(button, { name = "Face", w = LIST_W, h = BANNER_H, bg = "17142A", r = 6, clip = true })
		local view = window(face, LIST_W, BANNER_H)
		local _, zoom = picture(view, update.image)
		tint(view, grad[2], 0, 0.05, 0.85)
		tint(view, INK2, 90, 0, 0.55, 3)
		if update.icon then
			Html.icon(face, update.icon, { x = 12, y = 9, w = 86, h = 86, rot = -8, z = 4 })
		end
		local name = Html.label(face, { name = "Name", text = update.title, ts = 21, stroke = 7, strokeColor = INK2, ax = "Right", x = 100, y = 16, w = LIST_W - 118, h = 40, z = 5 })
		name.TextScaled = true
		Html.make("UITextSizeConstraint", name, { MaxTextSize = 24, MinTextSize = 12 })
		Html.label(face, { name = "Version", text = update.version, ts = 22, font = "Num", stroke = 6, strokeColor = INK2, color = C.Muted, ax = "Right", x = 100, y = 60, w = LIST_W - 118, h = 28, z = 5 })
		Html.box(face, { name = "Border", w = LIST_W, h = BANNER_H, r = 6, b = 5, bc = INK2, z = 6 })
		local rim = Html.box(face, { name = "Rim", x = 5, y = 5, w = LIST_W - 10, h = BANNER_H - 10, r = 3, b = 3, bc = grad[1], z = 6 }):FindFirstChildOfClass("UIStroke")
		local veil = Html.box(view, { name = "Veil", size = UDim2.fromScale(1, 1), bg = INK2, alpha = 0.18, z = 4 })
		local function dress()
			local on = self.Selected == i
			rim.Color = if on then C.Gold else grad[1]:Lerp(Color3.new(1, 1, 1), if b.hover then 0.6 else 0)
			rim.Thickness = if on then 6 else 3
			Motion.tween(rim, 0.15, { Transparency = if on or b.hover then 0 else 0.45 })
			Motion.tween(veil, 0.15, { BackgroundTransparency = if on or b.hover then 1 else 0.82 })
			Motion.tween(zoom, 0.25, { Scale = if b.hover and not Motion.Reduced then 1.1 elseif on then 1.05 else 1 })
		end
		local function hover(on)
			b.hover = on
			dress()
		end
		button.MouseEnter:Connect(function() hover(true) end)
		button.MouseLeave:Connect(function() hover(false) end)
		button.SelectionGained:Connect(function() hover(true) end)
		button.SelectionLost:Connect(function() hover(false) end)
		button.Activated:Connect(function() self:Select(i) end)
		b.button, b.dress = button, dress
		banners[i] = b
		dress()
	end

	-- RIGHT: the chosen update --------------------------------------------------------------------------
	local pageH = H - 12
	local page = scroller(group, "Content", PAGE_X - 2, 6, W - PAGE_X - 4, pageH, 12)
	-- A lighter curtain between two updates; the scroll bar stays.
	local curtain = Html.box(group, { name = "Curtain", x = PAGE_X - 2, y = 6, w = PAGE_W, h = pageH, bg = Html.GLASS, alpha = 0, z = 4 })

	local function heading(parent, text, order)
		local f = Html.make("Frame", parent, { Name = "Heading", Size = UDim2.fromOffset(PAGE_W, 58), LayoutOrder = order })
		Html.label(f, { text = text, ts = 34, font = "Num", stroke = 8, strokeColor = INK2, ax = "Left", x = 12, y = 6, w = PAGE_W - 24, h = 42 })
		Html.box(f, { name = "Underline", x = 12, y = 51, w = PAGE_W - 24, h = 4, bg = C.Muted2 })
	end
	local function paragraph(parent, text, order)
		local f = Html.make("Frame", parent, { Name = "Text", Size = UDim2.fromOffset(PAGE_W, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order })
		local t = Html.label(f, { text = text, ts = 23, font = "Body", color = C.Muted, stroke = 4, ax = "Left", ay = "Top", wrap = true, lineHeight = 1.08, x = PAD + 6, w = PAGE_W - 2 * PAD - 12, h = 0 })
		t.AutomaticSize = Enum.AutomaticSize.Y
	end
	local function fill(update)
		local grad = G[update.grad] or G.Blue
		page:ClearAllChildren()
		Html.make("UIListLayout", page, { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder })
		Html.make("UIPadding", page, { PaddingBottom = UDim.new(0, 26) })

		local hero = Html.box(page, { name = "Hero", w = PAGE_W, h = 206, bg = "17142A", clip = true, order = 1 })
		picture(hero, update.image)
		tint(hero, grad[2], 90, 0.1, 0.55)
		tint(hero, INK2, 90, 0, 0.75, 3)
		if update.icon then
			local glow = Html.icon(hero, "fx_glow", { name = "Glow", x = PAGE_W / 2 - 120, y = -40, w = 240, h = 240, z = 3 })
			glow.ImageColor3, glow.ImageTransparency = grad[1], 0.55
			Html.icon(hero, update.icon, { x = PAGE_W / 2 - 62, y = 14, w = 124, h = 124, z = 4 })
		end
		Html.label(hero, { name = "Title", text = update.title, ts = 40, font = "Num", stroke = 10, strokeColor = INK2, x = 90, y = 138, w = PAGE_W - 180, h = 52, z = 5 })
		Html.label(hero, { name = "Version", text = update.version, ts = 22, font = "Num", stroke = 6, strokeColor = INK2, color = C.Muted, ax = "Right", x = PAGE_W - 170, y = 164, w = 154, h = 30, z = 5 })
		Html.box(hero, { name = "Line", y = 200, w = PAGE_W, h = 6, bg = INK2, z = 6 })

		heading(page, "Update Log:", 2)
		local headline = Html.label(page, { name = "Headline", text = update.headline, ts = 30, font = "Num", stroke = 7, strokeColor = INK2, color = C.GoldLight, ax = "Left", w = PAGE_W, h = 40, order = 3 })
		Html.make("UIPadding", headline, { PaddingLeft = UDim.new(0, 12) })
		paragraph(page, update.text, 4)
		if update.scene then
			local row = Html.make("Frame", page, { Name = "Scene", Size = UDim2.fromOffset(PAGE_W, 322), LayoutOrder = 5 })
			local w = PAGE_W - 2 * PAD
			local frame = Html.box(row, { name = "Frame", x = PAD, y = 4, w = w, h = 312, bg = "17142A", r = 6, clip = true })
			picture(window(frame, w, 312), update.scene)
			Html.box(frame, { name = "Border", w = w, h = 312, r = 6, b = 5, bc = INK2, z = 3 })
			Html.box(frame, { name = "Rim", x = 5, y = 5, w = w - 10, h = 302, r = 3, b = 3, bc = grad[1], z = 3 })
		end
		if update.limited then
			heading(page, "Limited Presents", 6)
			paragraph(page, update.limited.text, 7)
			local row = Html.make("Frame", page, { Name = "Presents", Size = UDim2.fromOffset(PAGE_W, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 8 })
			Html.make("UIPadding", row, { PaddingLeft = UDim.new(0, PAD), PaddingTop = UDim.new(0, 4) })
			Html.make("UIGridLayout", row, { CellSize = UDim2.fromOffset(155, 176), CellPadding = UDim2.fromOffset(14, 14), SortOrder = Enum.SortOrder.LayoutOrder })
			for i, item in update.limited.items do
				local pair = Theme.Rarity[item.rarity] or G.Grey
				local cell = Html.box(row, { name = item.name, w = 155, h = 176, grad = { pair[1], pair[2] }, r = 6, order = i })
				Html.inlay(cell, 155, 176)
				Html.icon(cell, item.icon, { x = 26, y = 14, w = 103, h = 103, z = 2 })
				Html.label(cell, { name = "Name", text = item.name, ts = 19, font = "Num", stroke = 6, strokeColor = INK2, wrap = true, x = 8, y = 118, w = 139, h = 50, z = 3 })
				Html.box(cell, { name = "Border", w = 155, h = 176, r = 6, b = 5, bc = INK2, z = 4 })
			end
		end
	end

	-- Shows one update and brings its banner into view.
	function self:Select(i, instant)
		if not updates[i] or self.Selected == i then
			return
		end
		self.Selected = i
		for _, b in banners do
			b.dress()
		end
		local y, h = (i - 1) * (BANNER_H + BANNER_GAP), BANNER_H + 26
		local seen, room = list.CanvasPosition.Y, list.Size.Y.Offset
		if y < seen or y + h > seen + room then
			local to = Vector2.new(0, if y < seen then y else y + h - room)
			Motion.tween(list, 0.2, { CanvasPosition = to })
		end
		local function swap()
			page.CanvasPosition = Vector2.zero
			fill(updates[i])
		end
		if instant or Motion.Reduced then
			swap()
			return
		end
		Motion.tween(curtain, 0.1, { BackgroundTransparency = 0 }).Completed:Once(function()
			if self.Selected == i then
				swap()
				Motion.tween(curtain, 0.2, { BackgroundTransparency = 1 })
			end
		end)
	end

	function self:Open()
		root.Visible = true
		Html.popIn(root, scale, host, 0.45)
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad and banners[self.Selected] then
			GuiService.SelectedObject = banners[self.Selected].button
		end
		self.Opened:Fire()
	end
	function self:Close()
		local selected = GuiService.SelectedObject
		if selected and selected:IsDescendantOf(root) then
			GuiService.SelectedObject = nil
		end
		root.Visible = false
	end

	for i, update in updates do
		banner(i, update)
	end
	self:Select(1, true)
	return self
end

return NewsPanel
