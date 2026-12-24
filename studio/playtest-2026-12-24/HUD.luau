-- HUD: 1:1 from "FreeAPet HUD (offline).html" (1920x1080 canvas). Values are the HTML's CSS.
local Core = script.Parent.Parent.Core
local Theme = require(Core.Theme)
local Html = require(Core.Html)
local Motion = require(Core.Motion)
local Signal = require(Core.Signal)
local Layout = require(Core.Layout)

local C, G = Theme.Colors, Theme.Grad
local INK, INK2 = Html.INK, Html.INK2
local V2 = Vector2.new

local HUD = {}
HUD.__index = HUD

local Format = require(game:GetService("ReplicatedStorage").Shared.Format)
local function fullNumber(n)
	return (tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end
local function money(n)
	if n >= 1e6 then return "$" .. Format.Short(n) end
	return "$" .. fullNumber(n)
end
local function clock(s)
	return string.format("%d:%02d", math.floor(s / 60), s % 60)
end
HUD.Money, HUD.Clock = money, clock

local PROX = {
	["Battle"] = { grad = G.Battle, icon = "battle", label = "Battle", hint = "Wild ·" },
	["Catch"] = { grad = G.Catch, icon = "capsule", label = "Catch", hint = "In battle ·" },
	["Heal team"] = { grad = G.Heal, icon = "heal", label = "Heal team", hint = "" },
	["Blocked"] = { grad = G.Grey, icon = "lock", label = "Battle", hint = "Wild ·", blocked = true, note = "Can't battle inside the Safe Zone" },
	["Out of range"] = { grad = G.Grey, icon = "battle", label = "Get closer", hint = "Too far ·", blocked = true, note = "Walk closer to interact" },
}

-- Tile geometry inside the compact 244px nav column at left:36 top:300 (Chefe 2026-12-11:
-- more natural sizes, tighter left side, a touch lower). Tiles 114x114, gap 16.
local TILE = 114
local TILES = {
	-- wave: the shine runs down the column instead of hitting every tile at once.
	{ key = "pets", label = "Pets", x = 36, y = 404, grad = G.Orange, ts = 23, wave = 0 },
	{ key = "index", label = "Index", x = 166, y = 404, grad = G.Blue, ts = 23, wave = 0.3 },
	-- Nova ui-pack-2 / nova-import-manifest-20261111 §HUD; reuse the existing tile component.
	{ key = "inventory", label = "Inventory", x = 36, y = 534, grad = G.Purple, ts = 19, wave = 0.6 },
	{ key = "trade", label = "Trade", x = 166, y = 534, grad = G.GreenC, ts = 23, wave = 0.9 },
}

function HUD.new(stage)
	local self = setmetatable({}, HUD)
	for _, n in { "Base", "Pets", "Inventory", "Index", "Trade", "Shop", "Settings", "News", "Action", "ActionNext", "ActionPress", "LevelBar" } do
		self[n] = Signal.new()
	end
	local g = Html.make("Frame", stage, { Name = "HUD", Size = UDim2.fromOffset(1920, 1080), ZIndex = Theme.Z.HUD })
	self._fade = Html.make("CanvasGroup", stage, { Name = "HUDFade", Size = UDim2.fromOffset(1920, 1080), ZIndex = Theme.Z.HUD, Visible = false })
	self.Group, self.Root, self._stage = g, g, stage
	self._cash, self._lv = 0, nil
	self._over = 0

	-- Settings: right:16 top:12, grown to 64x64 so the bigger icon reads.
	-- The only button in the HUD without the gloss and shine: it stays out of the way.
	local st = Html.plate(g, {
		name = "SettingsBtn", x = 1840, y = 12, w = 64, h = 64, grad = G.Grey, stud = false, b = 4, r = 9, sh = 3, hi = 3, lo = 4,
		gloss = false, shine = false, press = 3, pressScale = 0.92, hitX = 28, hitY = 18,
	})
	self._settingsBtn = st
	Html.icon(st.Content, "settings", { x = -4, y = -4, w = 72, h = 72 })
	st.Activated:Connect(function()
		self.Settings:Fire()
	end)

	-- Top bar (Stud UI Pack): the Base/Travel button big and blue in the middle, Quests and PvP
	-- beside it. Those two are wired by their own scripts (DailyRewardClient, MatchmakingClient),
	-- which find them by name and connect to their Hit button.
	local base = Html.plate(g, {
		name = "Base", mark = "travelMark", x = 776, y = 14, w = 368, h = 96, grad = G.Blue, b = 5, r = 8, sh = 4, hi = 5, lo = 8,
		gloss = { 26, 46, 58, 70, 0.32 }, shine = { 60, 3.6, 0.55 }, text = "Base", ts = 56, stroke = 9, press = 5, pressScale = 0.98, hitY = 19,
	})
	local topShop = Html.plate(g, {
		name = "TopQuests", mark = "questMark", x = 498, y = 22, w = 262, h = 80, grad = G.Orange, b = 5, r = 8, sh = 4, hi = 5, lo = 7,
		shine = { 50, 4.2, 0.5, 0.7 }, text = "Quests", ts = 46, stroke = 8, press = 5, pressScale = 0.97, hitY = 19,
	})
	local topPets = Html.plate(g, {
		name = "TopPvp", mark = "pvpSword", x = 1160, y = 22, w = 262, h = 80, grad = G.Red, b = 5, r = 8, sh = 4, hi = 5, lo = 7,
		shine = { 50, 4.2, 0.5, 1.4 }, text = "PvP", ts = 46, stroke = 8, press = 5, pressScale = 0.97, hitY = 19,
	})
	self._baseBtn = base
	base.Activated:Connect(function()
		self.Base:Fire()
	end)

	-- Player level (Chefe 2026-12-10): one thin bar at the bottom centre. Level on the left,
	-- the next level (or MAX) on the right; inside: XP so far on the fill, XP needed at the end.
	local lv = Html.make("Frame", g, { Name = "LevelBar", Position = UDim2.fromOffset(500, 1030), Size = UDim2.fromOffset(920, 34) })
	self.LvNum = Html.label(lv, { name = "Level", text = "1", ts = 32, font = "Num", color = C.Xp, stroke = 6, strokeColor = INK2, x = 0, y = -2, w = 74, h = 38, ax = "Right" })
	self.LvText = self.LvNum
	local track = Html.box(lv, { name = "Track", x = 106, y = 2, w = 708, h = 30, bg = "2b2e35", alpha = 0.92, b = 3, bc = INK2 })
	local inner = Html.make("Frame", track, { Name = "Inner", Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), ClipsDescendants = true })
	for k = 1, 9 do
		Html.box(inner, { name = "Tick", pos = UDim2.new(k / 10, -1, 0, 0), size = UDim2.new(0, 2, 1, 0), bg = INK2, alpha = 0.55, z = 3 })
	end
	local fill = Html.box(inner, { name = "Fill", size = UDim2.fromScale(0, 1), grad = G.Xp, z = 2 })
	Html.box(fill, { name = "Hi", size = UDim2.new(1, 0, 0.4, 0), bg = "ffffff", alpha = 0.25, z = 2 })
	local tip = Html.box(fill, { name = "Tip", anchor = Vector2.new(1, 0), pos = UDim2.fromScale(1, 0), size = UDim2.new(0, 40, 1, 0), z = 2 })
	Html.make("UIGradient", tip, {
		Color = ColorSequence.new(Color3.new(1, 1, 1)),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.25) }),
	})
	tip.BackgroundColor3 = Color3.new(1, 1, 1)
	tip.BackgroundTransparency = 0
	self.XpBar = {
		Root = track,
		Fill = fill,
		SetPct = function(_, p, t)
			p = math.clamp(p, 0, 1)
			if t and t > 0 then
				Motion.tween(fill, t, { Size = UDim2.fromScale(p, 1) }, "Out")
			else
				fill.Size = UDim2.fromScale(p, 1)
			end
		end,
	}
	self.XpNow = Html.label(track, { name = "Now", text = "", ts = 20, font = "Num", stroke = 5, strokeColor = INK2, x = 34, y = 0, w = 276, h = 30, ax = "Left", z = 4 })
	self.XpIcon = Html.icon(lv, "exp", { x = 80, y = -10, w = 54, h = 54, z = 5 })
	self.XpText = Html.label(track, { name = "Need", text = "", ts = 20, font = "Num", stroke = 5, strokeColor = INK2, x = 398, y = 0, w = 300, h = 30, ax = "Right", z = 4 })
	self.LvNext = Html.label(lv, { name = "Next", text = "2", ts = 32, font = "Num", color = C.Xp, stroke = 6, strokeColor = INK2, x = 824, y = -2, w = 96, h = 38, ax = "Left" })
	self._lvScale = Html.make("UIScale", self.LvNum)
	local lvHit = Html.make("TextButton", lv, { Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), ZIndex = 5 })
	lvHit.Activated:Connect(function()
		self.LevelBar:Fire()
	end)

	-- Navigation tiles: 114x114, gap 16
	self.Tiles = {}
	for _, d in TILES do
		local b = Html.plate(g, {
			name = d.key, x = d.x, y = d.y, w = TILE, h = TILE, grad = d.grad, b = 4, r = 9, sh = 4, hi = 4, lo = 6,
			shine = { 52, 4.2, 0.5, d.wave }, press = 4, pressScale = 0.96, hit = TILE,
		})
		-- Verified existing pack Item/Backpack (HudImages.carry_capacity); no upload.
		local iconKey = if d.key == "inventory" then "carry_capacity" else d.key
		b.IconImage = Html.icon(b.Content, iconKey, { x = -6, y = -20, w = 126, h = 126 })
		b.NameLabel = Html.label(b.Content, {
			name = "Name", text = d.label, ts = d.ts, stroke = 5, x = 0, y = 81, w = TILE, h = 27,
		})
		local lock = Html.box(b.Content, { name = "Lock", x = 4, y = 4, w = TILE - 8, h = TILE - 8, bg = C.Locked, alpha = 0.9, r = 6, visible = false, z = 3 })
		Html.icon(lock, "lock", { x = 17, y = 2, w = 72, h = 72 })
		b.LockText = Html.label(lock, { text = "Lv 5", ts = 22, font = "Num", stroke = 5, strokeColor = INK2, x = 0, y = 70, w = TILE - 8, h = 28 })
		b.LockFrame = lock
		b.Activated:Connect(function()
			self[d.label]:Fire()
		end)
		self.Tiles[d.key] = b
	end
	-- Shop: span 2, 244x88, on top of the tile grid (the reference's wide Daily Rewards slot)
	local shop = Html.plate(g, {
		name = "shop", x = 36, y = 300, w = 244, h = 88, grad = G.Red, b = 4, r = 9, sh = 4, hi = 4, lo = 6,
		gloss = { 20, 37, 46, 55, 0.3 }, shine = { 46, 2.6, 0.6, 1.2 }, press = 4, pressScale = 0.97, hit = 96,
	})
	local shopIcon = Html.icon(shop.Content, "shop", { x = 5, y = -31, w = 118, h = 118 })
	Html.bob(shopIcon, 2.6)
	Html.label(shop.Content, { name = "Name", text = "Store", ts = 37, stroke = 7, x = 121, y = 19, w = 114, h = 48 })
	-- Only the Shop stays in motion: it breathes and its icon rocks on top of the shared shine.
	Motion.loop(Html.make("UIScale", shop.Root), { Scale = 1.035 }, 0.9)
	shopIcon.Rotation = -6
	Motion.loop(shopIcon, { Rotation = 6 }, 1.3)
	shop.Activated:Connect(function()
		self.Shop:Fire()
	end)
	self.Tiles.shop = shop

	-- Cash block: left:36 bottom:36
	-- The bob tweens the icon's own Position, so the pin has to move a holder around it.
	-- Compact stack (Chefe 2026-12-11): cash, its +$/s line, then the Server Luck slot, bottom 36.
	local cashHolder = Html.make("Frame", g, { Name = "CashHolder", Position = UDim2.fromOffset(26, 852), Size = UDim2.fromOffset(100, 100) })
	local cashIcon = Html.icon(cashHolder, "cash", { name = "CashIcon", x = 0, y = 0, w = 100, h = 100 })
	Html.bob(cashIcon, 3)
	-- Every layer of the amount lives in one block, so the pin and the pulse carry them together.
	local cashBlock = Html.make("Frame", g, { Name = "CashBlock", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(128, 900), Size = UDim2.fromOffset(700, 96) })
	self._cashPulse = Html.make("UIScale", cashBlock, { Scale = 1 })
	local cashDepth = Html.label(cashBlock, { name = "CashDepth", text = "$0", ts = 64, font = "Num", color = Html.INK2, stroke = 11, x = 0, y = 5, w = 700, h = 96, ax = "Left" })
	self.CashLabel = Html.label(cashBlock, { name = "Cash", text = "$0", ts = 64, font = "Num", stroke = 9, x = 0, y = 0, w = 700, h = 96, ax = "Left" })
	Html.make("UIGradient", self.CashLabel, {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(226, 255, 176)),
			ColorSequenceKeypoint.new(0.5, C.Cash),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(90, 233, 13)),
		}),
	})
	-- The shine layer hugs the text, so the sweep crosses the amount whatever its length.
	local cashGleam = Html.label(cashBlock, { name = "CashGleam", text = "$0", ts = 64, font = "Num", x = 0, y = 0, w = 700, h = 96, ax = "Left", visible = not Motion.Reduced })
	cashGleam.AutomaticSize = Enum.AutomaticSize.X
	cashGleam.Size = UDim2.fromOffset(0, cashGleam.Size.Y.Offset)
	local gleam = Html.make("UIGradient", cashGleam, {
		Rotation = 20,
		Offset = Vector2.new(-1, 0),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.4, 1),
			NumberSequenceKeypoint.new(0.5, 0.15),
			NumberSequenceKeypoint.new(0.6, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
	})
	if not Motion.Reduced then
		local sweep = TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, false, 4)
		game:GetService("TweenService"):Create(gleam, sweep, { Offset = Vector2.new(1, 0) }):Play()
	end
	self.CashLabel:GetPropertyChangedSignal("Text"):Connect(function()
		cashDepth.Text = self.CashLabel.Text
		cashGleam.Text = self.CashLabel.Text
	end)
	self.RateLabel = Html.label(g, { name = "Rate", text = "+$0.00/s", ts = 28, font = "Num", color = Color3.fromRGB(205, 255, 190), stroke = 6, x = 130, y = 944, w = 400, h = 34, ax = "Left" })
	-- Server Luck slot (ServerLuckBadge fills it): bottom left, under the Cash.
	self.LuckSlot = Html.make("Frame", g, { Name = "LuckSlot", Position = UDim2.fromOffset(32, 988), Size = UDim2.fromOffset(290, 66) })
	-- Boosts: small and quiet in the corner, labels on the same line as the News button's base.
	local friendsIcon = Html.icon(g, "friends", { name = "Friends", x = 1622, y = 938, w = 84, h = 84 })
	self.FriendLabel = Html.label(g, { name = "FriendPct", text = "—", ts = 26, color = C.Cash, stroke = 6, x = 1616, y = 1018, w = 96, h = 32 })
	local plusIcon = Html.icon(g, "plus", { name = "Plus", x = 1714, y = 938, w = 84, h = 84 })
	self.PlusLabel = Html.label(g, { name = "PlusPct", text = "—", ts = 26, color = C.Cash, stroke = 6, x = 1708, y = 1018, w = 96, h = 32 })
	-- The paper stays inside its plate, so the button reads as a button; the dot rides its corner.
	local news = Html.plate(g, {
		name = "News", x = 1812, y = 982, w = 72, h = 72, grad = G.Blue, stud = false, b = 4, r = 10, sh = 4, hi = 3, lo = 4, press = 4, pressScale = 0.96, hit = 122,
	})
	Html.icon(news.Content, "news", { x = 7, y = 7, w = 58, h = 58 })
	Html.box(news.Root, { name = "Dot", x = 54, y = -8, w = 26, h = 26, bg = C.Badge, r = UDim.new(0.5, 0), b = 3, z = 2 })
	news.Activated:Connect(function()
		self.News:Fire()
	end)

	self:_buildAction(g)

	-- Desktop, laptop and TV: every group touches the screen edge it belongs to, whatever the
	-- aspect ratio. wall = its distance from that edge on the 1920x1080 canvas.
	self._pins = {}
	local function pin(inst, sx, sy, wallX, wallY)
		if inst then
			table.insert(self._pins, { inst = inst, base = inst.Position, sx = sx, sy = sy, wallX = wallX or 0, wallY = wallY or 0 })
		end
	end
	pin(st.Root, 1, -1, 16, 12)
	pin(base.Root, 0, -1, 0, 14)
	pin(topShop.Root, 0, -1, 0, 22)
	pin(topPets.Root, 0, -1, 0, 22)
	pin(lv, 0, 1, 0, 16)
	for _, key in { "pets", "index", "inventory", "trade", "shop" } do
		pin(self.Tiles[key].Root, -1, 0, 36)
	end
	for _, item in { cashHolder, cashBlock, self.RateLabel, self.LuckSlot } do
		pin(item, -1, 1, 36, 36)
	end
	for _, item in { friendsIcon, self.FriendLabel, plusIcon, self.PlusLabel, news.Root } do
		pin(item, 1, 1, 36, 26)
	end
	-- The action prompt keeps its distance from the bottom but is not pulled to the wall.
	pin(self._action, 0, 1, 0, Layout.EDGE)
	return self
end

-- Admins only (DesignHud): same plate as News, right above it.
function HUD:AddAdmin()
	local admin = Html.plate(self.Group, {
		name = "Admin", x = 1812, y = 872, w = 72, h = 72, grad = G.RedBtn, stud = false, b = 4, r = 10, sh = 4, hi = 3, lo = 4, press = 4, pressScale = 0.96, hit = 106,
		text = "ADMIN", ts = 15, stroke = 4,
	})
	table.insert(self._pins, { inst = admin.Root, base = admin.Root.Position, sx = 1, sy = 1, wallX = 36, wallY = 26 })
	return admin.Activated
end

function HUD:_buildAction(g)
	-- left:50% bottom:150: button 380x96 at y 834, label pill above it.
	local root = Html.make("Frame", g, { Name = "Action", Size = UDim2.fromOffset(1920, 1080), Visible = false })
	local pill = Html.box(root, { name = "Pill", pos = UDim2.fromOffset(960, 824), anchor = V2(0.5, 1), h = 52, w = 0, auto = "X", bg = C.Dark, alpha = 0.75, r = 8, b = 4 })
	Html.make("UIPadding", pill, { PaddingLeft = UDim.new(0, 22), PaddingRight = UDim.new(0, 22) })
	Html.make("UIListLayout", pill, {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
	self.ProxHint = Html.label(pill, { text = "", ts = 24, font = "Body", color = C.Muted, auto = "XY", order = 1 })
	self.ProxTarget = Html.label(pill, { text = "", ts = 26, auto = "XY", order = 2 })
	local wrap = Html.make("Frame", root, { Name = "BtnWrap", AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromOffset(960, 882), Size = UDim2.fromOffset(380, 96) })
	self._pulse = Html.make("UIScale", wrap)
	self.ActionBtn = Html.plate(wrap, {
		name = "ActionBtn", w = 380, h = 96, grad = G.Battle, stud = false, b = 5, r = 10, sh = 6, hi = 6, hia = 0.32, lo = 9, loa = 0.22,
		shine = { 56, 3.2, 0.45 }, press = 5, pressScale = 0.98, hit = 122,
	})
	local content = self.ActionBtn.Content
	Html.make("UIListLayout", content, {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 18),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
	self.ActionIcon = Html.icon(content, "battle", { w = 104, h = 104, order = 1 })
	self.ActionLabel = Html.label(content, { text = "Battle", ts = 44, stroke = 8, auto = "XY", order = 2 })
	function self.ActionBtn:SetText(t)
		self.Label.Text = t
	end
	self.ActionBtn.Label = self.ActionLabel
	self.ActionBtn.Hit.InputBegan:Connect(function(i)
		local t = i.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch or i.KeyCode == Enum.KeyCode.ButtonA then
			self.ActionPress:Fire(i)
		end
	end)
	self.ActionBtn.Activated:Connect(function()
		if not self._blocked then
			self.Action:Fire()
		end
	end)
	self.ActionNote = Html.label(root, { text = "", ts = 24, stroke = 5, x = 560, y = 942, w = 800, h = 30 })
	self.NextBtn = Html.plate(root, {
		name = "Next", x = 840, y = 700, w = 240, h = 58, grad = G.Blue, stud = false, b = 4, r = 8, sh = 4, hi = 4, lo = 5,
		text = "Next target", ts = 24, stroke = 5, hitY = 20,
	})
	self.NextBtn.Root.Visible = false
	self.NextBtn.Activated:Connect(function()
		self.ActionNext:Fire()
	end)
	self._action = root
end

-- ========= API =========
-- overX/overY: canvas units the viewport extends past the 1920x1080 stage on each side.
-- pinned is false only on touch-only devices, where the safe inset is welcome.
function HUD:SetOverscan(overX, overY, pinned)
	overX, overY = overX or 0, overY or 0
	self._over, self._overY = overX, overY
	for _, p in self._pins do
		local dx = if pinned and p.sx ~= 0 then p.sx * (overX + p.wallX - Layout.EDGE) else 0
		local dy = if pinned and p.sy ~= 0 then p.sy * (overY + p.wallY - Layout.EDGE) else 0
		p.inst.Position = p.base + UDim2.fromOffset(dx, dy)
	end
	-- The fade group is what would clip the pinned edges during a fade: it covers the whole viewport.
	self._fade.Position = UDim2.fromOffset(-overX, -overY)
	self._fade.Size = UDim2.fromOffset(1920 + 2 * overX, 1080 + 2 * overY)
end

-- The gear's lower right corner on the canvas, wherever the pin put it.
function HUD:SettingsCorner()
	local position = self._settingsBtn.Root.Position
	local size = self._settingsBtn.Root.Size
	return position.X.Offset + size.X.Offset, position.Y.Offset + size.Y.Offset
end

-- Bottom of the Base button on the canvas: the notices read right below it.
function HUD:BaseBottom()
	local root = self._baseBtn.Root
	return root.Position.Y.Offset + root.Size.Y.Offset
end

function HUD:SetCash(v, bump)
	Motion.countTo(self.CashLabel, self._cash, v, 0.3, money)
	if bump and not Motion.Reduced then
		Motion.tween(self._cashPulse, 0.12, { Scale = 1.05 }, "Quad").Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed then
				Motion.tween(self._cashPulse, 0.24, { Scale = 1 }, "Quad")
			end
		end)
	end
	self._cash = v
end

function HUD:SetRate(r)
	self.RateLabel.Text = r and ("+$" .. (if r >= 1e6 then Format.Short(r) else Format.Commas(r, 2)) .. "/s") or "—/s"
end
function HUD:SetDay(_s)
	-- Day countdown removed from the HUD (Chefe 2026-12-10).
end
function HUD:SetFriendBoost(pct)
	self.FriendLabel.Text = pct and ("+" .. pct .. "%") or "—"
end
function HUD:SetPlusBoost(pct)
	self.PlusLabel.Text = pct and ("+" .. pct .. "%") or "—"
end
function HUD:SetSpeed(_v)
	-- Speed chip removed from the HUD (Chefe 2026-12-10).
end

-- Reparents only for the duration of the fade; a newer fade takes over from an older one.
function HUD:Fade(show, t)
	self._fadeId = (self._fadeId or 0) + 1
	local id, g, fade = self._fadeId, self.Group, self._fade
	g.Visible = true
	g.Parent = fade
	g.Position = UDim2.fromOffset(self._over or 0, self._overY or 0)
	fade.Visible = true
	Motion.tween(fade, t, { GroupTransparency = show and 0 or 1 }).Completed:Once(function()
		if id ~= self._fadeId then
			return
		end
		g.Parent = self._stage
		g.Position = UDim2.new()
		fade.Visible = false
		g.Visible = show
	end)
end
function HUD:SetShown(show)
	self._fadeId = (self._fadeId or 0) + 1
	self.Group.Parent = self._stage
	self.Group.Position = UDim2.new()
	self._fade.Visible = false
	self._fade.GroupTransparency = show and 0 or 1
	self.Group.Visible = show
end
function HUD:SetActionNext(text)
	-- Retired world-interaction presentation; preserved API cannot reveal it.
	self.NextBtn.Root.Visible = false
end

function HUD:SetPlayerLevel(lv, ratio, text)
	self.LvNum.Text = tostring(lv)
	local now, need = string.match(text or "", "^(%d+)%s*/%s*(%d+)")
	if text == "MAX" then
		self.LvNext.Text, self.XpNow.Text, self.XpText.Text = "MAX", "", ""
	elseif now and need then
		self.LvNext.Text = tostring(lv + 1)
		self.XpNow.Text = fullNumber(tonumber(now) or 0)
		self.XpText.Text = fullNumber(tonumber(need) or 0)
	else
		self.LvNext.Text, self.XpNow.Text, self.XpText.Text = tostring(lv + 1), text or "", ""
	end
	if self._lv and lv > self._lv then
		if not Motion.Reduced then
			Motion.tween(self._lvScale, 0.2, { Scale = 1.2 }, "Quad").Completed:Once(function()
				Motion.tween(self._lvScale, 0.3, { Scale = 1 }, "Quad")
			end)
		end
		self.XpBar:SetPct(0)
	end
	self._lv = lv
	self.XpBar:SetPct(ratio, Theme.T.Bar)
end

-- req = { trade = 15 } (required level), level = current player level
function HUD:SetLocks(level, req)
	for key, need in req do
		local t = self.Tiles[key]
		local locked = level < need
		t.LockFrame.Visible = locked
		t.LockText.Text = "Lv " .. need
		t.NameLabel.Visible = not locked
		-- The big icon pokes out of the tile, so the lock has to replace it, not cover it.
		t.IconImage.Visible = not locked
	end
end

function HUD:ShakeTile(key)
	Motion.shake(self.Tiles[key].Root, 10)
end

-- kind: "Battle" | "Catch" | "Heal team" | "Blocked" | "Out of range" | nil (hides)
function HUD:SetProximity(kind, target)
	-- Retired in every mode/device/respawn, including callers of the legacy API.
	self._action.Visible = false
	self.NextBtn.Root.Visible = false
	if self._pulseTw then
		self._pulseTw:Cancel()
		self._pulseTw = nil
	end
	self._pulse.Scale = 1
end

return HUD
