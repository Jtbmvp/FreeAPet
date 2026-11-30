--!nonstrict
-- DailyRewardClient (MIDAS, 2026-11-29): the 7-day reward calendar, the lucky wheel
-- and their two HUD buttons. Built with the game's own DesignUI primitives (Html.panel,
-- Html.plate, HudImages) so both panels look like the Store / Travel panels.
--   HUD: small icon-only "Spin" and "Daily" buttons in one row to the left of the Settings gear, follow it
--        (pins, fades); red dot when ready, otherwise a tiny HH:MM:SS countdown.
--   Server decides everything (24 h after the last claim / free spin, server os.time);
--   the wheel only animates to the index the server sent.
-- Buttons get the game click from StarterPlayerScripts.UIButtonSounds.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Folder = ReplicatedStorage:WaitForChild("DailyRewards")
local RewardData = require(Folder:WaitForChild("RewardData"))
local Remotes = Folder:WaitForChild("Remotes")
local StateRemote = Remotes:WaitForChild("State") :: RemoteEvent
local RequestRemote = Remotes:WaitForChild("Request") :: RemoteEvent
local ResultRemote = Remotes:WaitForChild("Result") :: RemoteEvent

local Core = player:WaitForChild("PlayerScripts"):WaitForChild("Client"):WaitForChild("DesignUI"):WaitForChild("Core")
local Theme = require(Core.Theme)
local Html = require(Core.Html)
local Motion = require(Core.Motion)
local Layout = require(Core.Layout)

local C, G = Theme.Colors, Theme.Grad
local INK, INK2 = Html.INK, Html.INK2
local Icons = Html.Icons
local IMG = { -- tools/daily-ui/make_icons.ps1, uploaded to the game's group
	gift = "rbxassetid://77038472660480",
	wheel = "rbxassetid://85389172587939",
	pointer = "rbxassetid://111917590019000",
	wedge = "rbxassetid://119136379622539",
	glow = "rbxassetid://122346163611644",
	quest = "rbxassetid://76551337319308",
}
local CANVAS = Vector2.new(1920, 1080)

---------------------------------------------------------------- sounds
local soundGroup = SoundService:FindFirstChild("UI")
local function makeSound(id: string, volume: number, speed: number?): Sound
	local s = Instance.new("Sound")
	s.SoundId, s.Volume, s.PlaybackSpeed = id, volume, speed or 1
	if soundGroup and soundGroup:IsA("SoundGroup") then
		s.SoundGroup = soundGroup
	end
	s.Parent = SoundService
	return s
end
local tickSound = makeSound("rbxassetid://9119717523", 0.35, 1.3) -- Config.Sounds.click
local winSound = makeSound("rbxassetid://1840076509", 0.6) -- Config.Sounds.captured
local bigWinSound = makeSound("rbxassetid://9044739323", 0.7) -- Config.Sounds.levelUp
local openSound = makeSound("rbxassetid://9126283592", 0.3) -- Config.Sounds.open

---------------------------------------------------------------- helpers
local function clockText(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	return string.format("%02d:%02d:%02d", seconds // 3600, (seconds % 3600) // 60, seconds % 60)
end
local function money(n: number): string
	return "$" .. tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
end
local function image(parent: Instance, img: string, o: any): ImageLabel
	local i = Html.make("ImageLabel", parent, { Name = o.name or "Image", Image = img, ScaleType = Enum.ScaleType.Fit })
	i.Size = UDim2.fromOffset(o.w, o.h)
	i.Position = UDim2.fromOffset(o.x or 0, o.y or 0)
	if o.anchor then
		i.AnchorPoint = o.anchor
	end
	if o.z then
		i.ZIndex = o.z
	end
	if o.color then
		i.ImageColor3 = o.color
	end
	if o.alpha then
		i.ImageTransparency = o.alpha
	end
	if o.rot then
		i.Rotation = o.rot
	end
	return i
end
local function circle(parent: Instance, o: any): Frame
	local f = Html.box(parent, o)
	Html.corner(f, UDim.new(0.5, 0))
	return f
end

---------------------------------------------------------------- screen (same canvas as the game's HUD)
local gui = Instance.new("ScreenGui")
gui.Name = "DailyRewardGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ScreenInsets = Enum.ScreenInsets.None
gui.DisplayOrder = 36
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local dim = Html.make("TextButton", gui, {
	Name = "Dim", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Visible = false,
})
local root = Html.make("Frame", gui, { Name = "Root", Size = UDim2.fromScale(1, 1) })
local stage = Html.make("Frame", root, {
	Name = "Stage", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(CANVAS.X, CANVAS.Y),
})
local stageScale = Html.make("UIScale", stage)
local fits: { { holder: Frame, scale: UIScale, w: number, h: number } } = {}
local function fit()
	local a = root.AbsoluteSize
	if a.X <= 0 or a.Y <= 0 then
		return
	end
	local s = math.min(a.X / CANVAS.X, a.Y / CANVAS.Y)
	stageScale.Scale = s
	-- Phones: the panel grows to use the screen (the canvas is small there); desktop keeps 1.
	local maxScale = if Layout.isMobile() then 1.3 else 1
	for _, f in fits do
		local room = math.min((a.X / s - 40) / f.w, (a.Y / s - 40) / f.h)
		f.scale.Scale = math.clamp(room, 0.5, maxScale)
	end
end
root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)

local state: any = nil
local stateAt = 0
local openPanel: any = nil
local spinning = false

local function serverNow(): number
	return if state then state.serverTime + (os.clock() - stateAt) else os.time()
end

-- A game-style window (Html.panel) inside a holder that scales it to the screen.
local function makePanel(name: string, w: number, h: number, grad: any, title: string, icon: string): any
	local holder = Html.make("Frame", stage, {
		Name = name .. "Fit", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(w, h),
	})
	local scale = Html.make("UIScale", holder)
	table.insert(fits, { holder = holder, scale = scale, w = w, h = h + 70 })
	local p = Html.panel(holder, { name = name, x = 0, y = 0, w = w, h = h, grad = grad, title = title })
	image(p.Root, icon, { name = "BigIcon", x = -48, y = -70, w = 216, h = 216, rot = -14, z = 5 })
	local close = Html.closeX(p.Header, { x = w - 12 - 92, y = 10 })
	p.Holder = holder
	p.CloseButton = close
	return p
end

local function hidePanel()
	if not openPanel or spinning then
		return
	end
	local p = openPanel
	openPanel = nil
	ContextActionService:UnbindAction("DailyRewardClose")
	Motion.tween(p.Scale, 0.12, { Scale = 0.85 }, "In")
	Motion.tween(dim, 0.12, { BackgroundTransparency = 1 })
	task.delay(0.13, function()
		if openPanel ~= p then
			p:Close()
			if not openPanel then
				dim.Visible = false
			end
		end
	end)
end

local function showPanel(p: any)
	if openPanel == p then
		return
	end
	if openPanel then
		openPanel:Close()
	end
	openPanel = p
	dim.Visible = true
	dim.BackgroundTransparency = 1
	Motion.tween(dim, 0.2, { BackgroundTransparency = 0.45 })
	p:Open()
	SoundService:PlayLocalSound(openSound)
	ContextActionService:BindActionAtPriority("DailyRewardClose", function(_, inputState)
		if inputState == Enum.UserInputState.Begin then
			hidePanel()
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, 3150, Enum.KeyCode.Escape, Enum.KeyCode.ButtonB)
end
dim.Activated:Connect(hidePanel)

---------------------------------------------------------------- daily panel
local DW, DH = 1260, 720
local daily = makePanel("DailyReward", DW, DH, G.Orange, "Daily Rewards!", IMG.gift)
daily.CloseButton.Activated:Connect(hidePanel)
local dBody = daily.Body -- 1248 x 600

local streakLabel = Html.label(dBody, { text = "", ts = 30, stroke = 7, x = 36, y = 16, w = 600, h = 40, ax = "Left", rich = true })
Html.label(dBody, {
	text = "A new reward every 24 hours. Miss a day and you start again at Day 1!", ts = 19, font = "Body", color = C.Muted,
	x = 560, y = 20, w = 652, h = 34, ax = "Right",
})

type Card = {
	root: Frame, face: Frame, scale: UIScale, band: TextLabel, check: Frame, shade: Frame,
	glow: ImageLabel, rays: ImageLabel, icon: ImageLabel, extras: { GuiObject },
}
local cards: { Card } = {}
local CARD_W, BIG_W, CARD_H, GAP = 144, 228, 336, 14
local cardX = (1248 - (6 * CARD_W + BIG_W + 6 * GAP)) / 2
for day, prize in RewardData.Days do
	local big = day == 7
	local w = if big then BIG_W else CARD_W
	local cardRoot = Html.make("Frame", dBody, { Name = "Day" .. day, Position = UDim2.fromOffset(cardX + w / 2, 70 + CARD_H / 2), AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(w, CARD_H) })
	cardX += w + GAP
	local scale = Html.make("UIScale", cardRoot)
	local glow = image(cardRoot, IMG.glow, { name = "Glow", x = w / 2, y = CARD_H / 2, w = w + 150, h = CARD_H + 150, anchor = Vector2.new(0.5, 0.5), color = C.Gold, alpha = 0.25, z = 0 })
	glow.Visible = false
	Html.box(cardRoot, { name = "Shadow", y = 6, w = w, h = CARD_H, bg = INK, r = 12, z = 1 })
	local face = Html.box(cardRoot, { name = "Face", w = w, h = CARD_H, grad = G.Neutral, r = 12, z = 2 })
	local clip = Html.make("Frame", face, { Name = "Clip", Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10), ClipsDescendants = true, ZIndex = 2 })
	local studs = Html.studs(clip, 8)
	studs.ImageTransparency = 0.55
	Html.gloss(clip, w - 10, CARD_H - 10, { 60, 110, 132, 160, 0.18 }, 0.18, 8).ZIndex = 2
	Html.box(clip, { name = "Band", w = w - 10, h = 48, bg = INK, alpha = 0.32, z = 3 })
	local band = Html.label(face, { name = "DayText", text = `DAY {day}`, ts = 26, stroke = 6, x = 0, y = 7, w = w, h = 46, z = 6 })
	local rays = image(face, Icons.fx_rays, { name = "Rays", x = w / 2, y = 140, w = 230, h = 230, anchor = Vector2.new(0.5, 0.5), color = Color3.fromHex("FFF4B0"), alpha = 0.35, z = 3 })
	rays.Visible = false
	local icon
	local extras = {} -- prize details hidden once the day is claimed
	if big then
		icon = image(face, Icons.cash, { name = "Icon", x = w / 2 - 14, y = 132, w = 140, h = 140, anchor = Vector2.new(0.5, 0.5), z = 4 })
		image(face, Icons.capsule, { name = "Capsule", x = w - 92, y = 120, w = 78, h = 78, rot = 12, z = 5 })
		Html.label(face, { name = "Amount", text = money(prize.cash or 0), ts = 38, font = "Num", color = C.Cash, stroke = 7, x = 0, y = 214, w = w, h = 44, z = 6 })
		Html.label(face, { name = "Extra", text = `+ {prize.capsules or 0} Capsules`, ts = 24, font = "Num", stroke = 6, x = 0, y = 258, w = w, h = 32, z = 6 })
	else
		icon = image(face, Icons[RewardData.Icon(prize)], { name = "Icon", x = w / 2, y = 136, w = 112, h = 112, anchor = Vector2.new(0.5, 0.5), z = 4 })
		local amount = if prize.cash then money(prize.cash) else `x{prize.capsules or 0}`
		Html.label(face, { name = "Amount", text = amount, ts = 36, font = "Num", color = if prize.cash then C.Cash else C.White, stroke = 7, x = 0, y = 204, w = w, h = 44, z = 6 })
		if prize.capsules then
			table.insert(extras, Html.label(face, { name = "What", text = if prize.capsules == 1 then "Capsule" else "Capsules", ts = 18, stroke = 4, x = 0, y = 244, w = w, h = 22, z = 6 }))
		end
		if prize.spins then
			local chip = Html.box(face, { name = "SpinChip", x = 12, y = 272, w = w - 24, h = 40, bg = INK, alpha = 0.45, r = 20, z = 5 })
			table.insert(extras, chip)
			image(chip, IMG.wheel, { x = 6, y = 3, w = 34, h = 34, z = 6 })
			Html.label(chip, { text = `+{prize.spins} Spin`, ts = 18, stroke = 4, x = 40, y = 0, w = w - 24 - 46, h = 40, z = 6 })
		end
	end
	local shade = Html.box(face, { name = "Shade", w = w, h = CARD_H, bg = Color3.new(0, 0, 0), alpha = 0.4, r = 12, z = 7 })
	shade.Visible = false
	local check = Html.make("Frame", face, { Name = "Claimed", Size = UDim2.fromScale(1, 1), ZIndex = 8, Visible = false })
	image(check, Icons.check, { x = w / 2, y = 136, w = 104, h = 104, anchor = Vector2.new(0.5, 0.5), z = 8 })
	local stamp = Html.box(check, { name = "Stamp", x = 10, y = 206, w = w - 20, h = 42, grad = G.GreenB, r = 21, b = 4, bc = INK2, z = 8 })
	Html.label(stamp, { text = "CLAIMED", ts = 20, stroke = 5, z = 9 })
	Html.box(face, { name = "Border", w = w, h = CARD_H, r = 12, b = 5, bc = INK2, z = 9 })
	table.insert(cards, { root = cardRoot, face = face, scale = scale, band = band, check = check, shade = shade, glow = glow, rays = rays, icon = icon, extras = extras })
end

local claim = Html.plate(dBody, {
	name = "Claim", x = (1248 - 460) / 2, y = 446, w = 460, h = 104, grad = G.Green, b = 5, r = 10, sh = 6, hi = 5, lo = 8,
	text = "CLAIM!", ts = 46, stroke = 9, press = 5, pressScale = 0.97,
})
local claimHint = Html.label(dBody, { text = "", ts = 19, font = "Body", color = C.Muted, x = 0, y = 562, w = 1248, h = 28 })

local function refreshDaily()
	if not state then
		return
	end
	local d = state.daily
	local claimed = d.claimedDay or 0
	local wait = math.max(0, (d.nextAt or 0) - serverNow())
	for day, card in cards do
		local done = day <= claimed and not d.streakLost and not (d.ready and d.nextDay == 1)
		local today = day == d.nextDay
		local grad = if done then G.GreenB elseif today and d.ready then G.Gold elseif today then G.Blue elseif day == 7 then G.Purple else G.Neutral
		Html.grad(card.face, grad[1], grad[2])
		card.check.Visible = done
		for _, e in card.extras do
			e.Visible = not done
		end
		card.shade.Visible = done or (not today and day ~= 7)
		card.shade.BackgroundTransparency = if done then 0.45 else 0.72
		card.glow.Visible = today and d.ready
		card.rays.Visible = (today and d.ready) or (day == 7 and not done)
		-- the next card counts down in its own band
		card.band.Text = if today and d.ready then "TODAY!" elseif today then clockText(wait) else `DAY {day}`
		card.band.TextColor3 = if today and not d.ready then C.GoldLight else C.White
		if not (today and d.ready) then
			card.scale.Scale = 1
		end
	end
	local streak = if d.streakLost or (d.ready and d.nextDay == 1) then 0 else claimed
	streakLabel.Text = `Streak: <font color="#FFD23C">{streak} day{if streak == 1 then "" else "s"}</font>`
	if d.ready then
		claim:SetText("CLAIM!")
		claim:SetGrad(G.Green)
		claim:SetEnabled(true)
		claimHint.Text = if d.streakLost then "You missed a day, so the streak starts again at Day 1." else `Day {d.nextDay} is ready, claim it now!`
		claimHint.TextColor3 = if d.streakLost then C.Warn else C.Muted
	else
		claim:SetText("Next in " .. clockText(wait))
		claim:SetGrad(G.Grey)
		claim:SetEnabled(false)
		claimHint.Text = "Come back when the timer ends to keep your streak going."
		claimHint.TextColor3 = C.Muted
	end
end
claim.Activated:Connect(function()
	if state and state.daily.ready then
		RequestRemote:FireServer("claim")
	end
end)

---------------------------------------------------------------- wheel panel
local WW, WH = 1260, 760
local wheelPanel = makePanel("LuckyWheel", WW, WH, G.Purple, "Lucky Wheel!", IMG.wheel)
wheelPanel.CloseButton.Activated:Connect(hidePanel)
local wBody = wheelPanel.Body -- 1248 x 640

local SIZE, DISC = 600, 528
local SEGMENTS = #RewardData.Wheel
local STEP = 360 / SEGMENTS
local wheelArea = Html.make("Frame", wBody, { Name = "Wheel", Position = UDim2.fromOffset(40, 20), Size = UDim2.fromOffset(SIZE, SIZE), ZIndex = 3 })
local halo = image(wheelArea, IMG.glow, { name = "Halo", x = SIZE / 2, y = SIZE / 2, w = SIZE + 120, h = SIZE + 120, anchor = Vector2.new(0.5, 0.5), color = Color3.fromHex("C58BFF"), alpha = 0.55, z = 3 })
circle(wheelArea, { name = "Shadow", x = 0, y = 10, w = SIZE, h = SIZE, bg = INK, z = 3 })
local rim = circle(wheelArea, { name = "Rim", w = SIZE, h = SIZE, grad = { "FFE066", "E0961C" }, z = 4 })
Html.border(rim, 8, INK2)
local bulbs = {}
for i = 1, 16 do
	local a = math.rad((i - 1) * 22.5)
	local r = SIZE / 2 - 18
	local b = circle(wheelArea, {
		name = "Bulb" .. i, x = SIZE / 2 + math.sin(a) * r, y = SIZE / 2 - math.cos(a) * r, w = 20, h = 20,
		anchor = Vector2.new(0.5, 0.5), bg = "FFFFFF", z = 5,
	})
	Html.border(b, 3, INK2)
	table.insert(bulbs, b)
end
circle(wheelArea, { name = "DiscBack", x = SIZE / 2, y = SIZE / 2, w = DISC + 12, h = DISC + 12, anchor = Vector2.new(0.5, 0.5), bg = INK2, z = 5 })
local disc = Html.make("Frame", wheelArea, {
	Name = "Disc", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(DISC, DISC), ZIndex = 6,
})
for i, segment in RewardData.Wheel do
	-- the wedge image is a 45-degree slice centred on "up": rotate it onto its segment
	image(disc, IMG.wedge, { name = "Wedge" .. i, x = 0, y = 0, w = DISC, h = DISC, rot = (i - 0.5) * STEP, color = segment.color, z = 6 })
	local divider = Html.make("Frame", disc, { Name = "Divider" .. i, Size = UDim2.fromOffset(DISC, DISC), Rotation = (i - 1) * STEP, ZIndex = 7 })
	Html.box(divider, { x = DISC / 2 - 3, y = 0, w = 6, h = DISC / 2, bg = INK2, z = 7 })
	local angle = (i - 0.5) * STEP
	local holder = Html.make("Frame", disc, { Name = "Prize" .. i, Size = UDim2.fromOffset(DISC, DISC), Rotation = angle, ZIndex = 8 })
	-- bottom half: turn icon and text round so they read upright when the wheel is at rest
	local flip = if angle > 90 and angle < 270 then 180 else 0
	image(holder, Icons[segment.icon] or "", { x = DISC / 2, y = 82, w = 86, h = 86, anchor = Vector2.new(0.5, 0.5), rot = flip, z = 8 })
	Html.label(holder, { text = segment.label, ts = if #segment.label > 5 then 19 else 27, font = "Num", stroke = 6, x = DISC / 2 - 60, y = 128, w = 120, h = 32, rot = flip, z = 8 })
end
local hub = circle(wheelArea, { name = "Hub", x = SIZE / 2, y = SIZE / 2, w = 132, h = 132, anchor = Vector2.new(0.5, 0.5), grad = { "FFE066", "F0AA1C" }, z = 10 })
Html.border(hub, 7, INK2)
Html.studs(hub, UDim.new(0.5, 0)).ImageTransparency = 0.6
image(hub, Icons.star, { x = 66, y = 64, w = 84, h = 84, anchor = Vector2.new(0.5, 0.5), z = 11 })
local pointer = image(wheelArea, IMG.pointer, { name = "Pointer", x = SIZE / 2, y = -14, w = 84, h = 105, anchor = Vector2.new(0.5, 0), z = 12 })
local resultPill = Html.box(wheelArea, { name = "Result", x = SIZE / 2, y = SIZE - 70, w = 460, h = 70, anchor = Vector2.new(0.5, 0), grad = G.Gold, r = 12, b = 5, bc = INK2, z = 13 })
resultPill.Visible = false
local resultScale = Html.make("UIScale", resultPill)
local resultText = Html.label(resultPill, { text = "", ts = 28, stroke = 6, x = 10, y = 0, w = 440, h = 70, z = 14 })

-- right column: prize list, spins, button
local RX, RW = 690, 520
Html.label(wBody, { text = "PRIZES", ts = 30, stroke = 7, color = C.Gold, x = RX, y = 18, w = RW, h = 38, ax = "Left" })
Html.label(wBody, { text = "CHANCE", ts = 20, stroke = 5, color = C.Muted, x = RX, y = 24, w = RW - 16, h = 30, ax = "Right" })
local total = RewardData.TotalWeight()
for i, segment in RewardData.Wheel do
	local row = Html.box(wBody, { name = "Odds" .. i, x = RX, y = 62 + (i - 1) * 50, w = RW, h = 44, bg = "26272B", alpha = 0.95, r = 8, b = 3, bc = INK2 })
	local sw = Html.box(row, { name = "Swatch", x = 3, y = 3, w = 12, h = 38, bg = segment.color, z = 2 })
	Html.corner(sw, 4)
	image(row, Icons[segment.icon] or "", { x = 24, y = 2, w = 40, h = 40, z = 2 })
	Html.label(row, { text = segment.name, ts = 21, stroke = 5, x = 74, y = 0, w = 300, h = 44, ax = "Left", z = 2 })
	local pct = math.floor(segment.weight / total * 1000 + 0.5) / 10
	Html.label(row, { text = string.format("%g%%", pct), ts = 24, font = "Num", stroke = 5, color = if pct <= 6 then C.Gold else C.White, x = RW - 130, y = 0, w = 114, h = 44, ax = "Right", z = 2 })
end
local spinInfo = Html.box(wBody, { name = "SpinInfo", x = RX, y = 470, w = RW, h = 54, bg = INK, alpha = 0.45, r = 10 })
image(spinInfo, IMG.wheel, { x = 8, y = 5, w = 44, h = 44 })
local freeText = Html.label(spinInfo, { text = "", ts = 21, stroke = 5, x = 60, y = 0, w = 290, h = 54, ax = "Left", rich = true })
local extraText = Html.label(spinInfo, { text = "", ts = 21, stroke = 5, x = 300, y = 0, w = RW - 316, h = 54, ax = "Right", rich = true })
local spinButton = Html.plate(wBody, {
	name = "Spin", x = RX, y = 536, w = RW, h = 96, grad = G.Green, b = 5, r = 10, sh = 6, hi = 5, lo = 8,
	text = "SPIN!", ts = 44, stroke = 9, press = 5, pressScale = 0.97,
})

local function spinsAvailable(): number
	if not state then
		return 0
	end
	return (if state.wheel.free then 1 else 0) + (state.wheel.extra or 0)
end

local function refreshWheel()
	if not state then
		return
	end
	local w = state.wheel
	local wait = clockText((w.freeAt or 0) - serverNow())
	freeText.Text = if w.free then `Free spin: <font color="#6AE454">READY!</font>` else `Free spin in <font color="#FFD23C">{wait}</font>`
	extraText.Text = `Bonus spins: <font color="#FFD23C">{w.extra or 0}</font>`
	local n = spinsAvailable()
	if spinning then
		spinButton:SetText("Spinning...")
		spinButton:SetGrad(G.Grey)
		spinButton:SetEnabled(false)
	elseif n > 0 then
		spinButton:SetText(if n > 1 then `SPIN! (x{n})` else "SPIN!")
		spinButton:SetGrad(G.Green)
		spinButton:SetEnabled(true)
	else
		spinButton:SetText("Next in " .. wait)
		spinButton:SetGrad(G.Grey)
		spinButton:SetEnabled(false)
	end
end

local function showResult(text: string, color: any)
	resultText.Text = text
	Html.grad(resultPill, color[1], color[2])
	resultPill.Visible = true
	resultScale.Scale = 0.4
	Motion.tween(resultScale, 0.35, { Scale = 1 }, "Back")
end

spinButton.Activated:Connect(function()
	if not spinning and spinsAvailable() > 0 then
		spinning = true
		resultPill.Visible = false
		refreshWheel()
		RequestRemote:FireServer("spin")
		task.delay(4, function() -- no answer (busy/lag): unlock
			if spinning and disc:GetAttribute("Animating") ~= true then
				spinning = false
				refreshWheel()
			end
		end)
	end
end)

local function playSpin(index: number, text: string, isBig: boolean)
	disc:SetAttribute("Animating", true)
	local startRot = disc.Rotation % 360
	-- segment i centre sits at (i - 0.5) * STEP clockwise; bring it under the pointer
	local centre = (index - 0.5) * STEP
	local jitter = (math.random() - 0.5) * STEP * 0.6
	local target = -centre + jitter
	local delta = ((target - startRot) % 360) + 360 * 5
	local duration = 4.6
	local t0 = os.clock()
	local lastSegment = math.floor((startRot + STEP / 2) / STEP)
	local conn
	-- Heartbeat, not RenderStepped: it also runs in Studio sessions without a renderer.
	conn = RunService.Heartbeat:Connect(function()
		local a = math.clamp((os.clock() - t0) / duration, 0, 1)
		local eased = 1 - (1 - a) ^ 4 -- ease-out quart
		local rot = startRot + delta * eased
		disc.Rotation = rot
		local seg = math.floor((rot + STEP / 2) / STEP)
		if seg ~= lastSegment then
			lastSegment = seg
			SoundService:PlayLocalSound(tickSound)
			pointer.Rotation = -16
			TweenService:Create(pointer, TweenInfo.new(0.12), { Rotation = 0 }):Play()
		end
		if a >= 1 then
			conn:Disconnect()
			disc:SetAttribute("Animating", false)
			spinning = false
			SoundService:PlayLocalSound(if isBig then bigWinSound else winSound)
			showResult("You won " .. text .. "!", if isBig then G.Purple else G.Gold)
			refreshWheel()
		end
	end)
end

---------------------------------------------------------------- HUD buttons (small, in a row left of the Settings gear)
-- Same size and plate as the gear (64x64, no gloss / shine), icon only, on the gear's line and
-- following its pin. The red dot says something is waiting; a tiny clock under each button
-- counts down otherwise. Right to left: Settings, Spin (slot 1), Daily (slot 2), Quests (slot 3).
-- Quests toggles the NpcQuestClient tracker via local player attributes: QuestsHidden (set here),
-- QuestActive / QuestReady (counts, set by NpcQuestClient).
type Tile = { plate: any, status: TextLabel, dot: Frame, dotText: TextLabel, icon: ImageLabel }
local tiles: { [string]: Tile } = {}
local TILE, TILE_GAP, DOT = 64, 14, 24
local TILE_DEFS = {
	{ id = "Daily", img = IMG.gift, grad = G.Blue, slot = 2, panel = daily },
	{ id = "Spin", img = IMG.wheel, grad = G.Purple, slot = 1, panel = wheelPanel },
	{ id = "Quests", img = IMG.quest, grad = G.Orange, slot = 3 },
}

local function findHud(): Frame?
	local main = player.PlayerGui:FindFirstChild("FreeAPet")
	local hud = main and main:FindFirstChild("HUD", true)
	return if hud and hud:IsA("Frame") then hud else nil
end

local refreshTiles
local function makeTile(hud: Frame, def: any)
	local plate = Html.plate(hud, {
		name = "MIDAS_" .. def.id, x = 0, y = 0, w = TILE, h = TILE, grad = def.grad, stud = false, b = 4, r = 9, sh = 3, hi = 3, lo = 4,
		gloss = false, shine = false, press = 3, pressScale = 0.92, hitX = 7, hitY = 6,
	})
	plate.Root.ZIndex = 4
	local icon = image(plate.Content, def.img, { name = "Icon", x = -2, y = -4, w = 68, h = 68, rot = -6, z = 7 })
	local status = Html.label(plate.Root, { name = "Status", text = "", ts = 16, font = "Num", stroke = 4, x = -6, y = TILE - 6, w = TILE + 12, h = 20, z = 8 })
	local dot = circle(plate.Root, { name = "Dot", x = TILE - 6, y = -8, w = DOT, h = DOT, anchor = Vector2.new(0.5, 0), bg = C.Badge, z = 30 })
	Html.border(dot, 3, INK2)
	local dotText = Html.label(dot, { text = "!", ts = 17, stroke = 4, z = 31 })
	dot.Visible = false
	plate.Activated:Connect(function()
		if not def.panel then -- Quests: show / hide the tracker under the leaderboard
			player:SetAttribute("QuestsHidden", player:GetAttribute("QuestsHidden") ~= true)
			refreshTiles()
		elseif player:GetAttribute("InBattle") ~= true then
			RequestRemote:FireServer("state")
			showPanel(def.panel)
		end
	end)
	tiles[def.id] = { plate = plate, status = status, dot = dot, dotText = dotText, icon = icon }
end

local function placeTiles(hud: Frame)
	local gear = hud:FindFirstChild("SettingsBtn")
	for _, def in TILE_DEFS do
		local t = tiles[def.id]
		if t then
			local r = t.plate.Root
			if gear and gear:IsA("GuiObject") then
				local p = gear.Position
				r.Position = p - UDim2.fromOffset(def.slot * (TILE + TILE_GAP), 0)
				r.Visible = gear.Visible
			else
				r.Position = UDim2.fromOffset(1840 - def.slot * (TILE + TILE_GAP), 12)
			end
		end
	end
end

function refreshTiles()
	local q = tiles.Quests
	if q then
		local ready = tonumber(player:GetAttribute("QuestReady")) or 0
		local active = tonumber(player:GetAttribute("QuestActive")) or 0
		q.dot.Visible = ready > 0
		q.dotText.Text = if ready > 1 then tostring(math.min(ready, 9)) else "!"
		q.status.Visible = ready == 0
		q.status.Text = if player:GetAttribute("QuestsHidden") == true then "HIDDEN" elseif active > 0 then `{active} ACTIVE` else ""
		q.icon.ImageTransparency = if player:GetAttribute("QuestsHidden") == true then 0.35 else 0
	end
	local d = tiles.Daily
	if d and state then
		local ready = state.daily.ready
		d.dot.Visible = ready
		d.dotText.Text = "!"
		d.status.Visible = not ready
		d.status.Text = clockText((state.daily.nextAt or 0) - serverNow())
	end
	local s = tiles.Spin
	if s and state then
		local n = spinsAvailable()
		s.dot.Visible = n > 0
		s.dotText.Text = if n > 1 then tostring(math.min(n, 9)) else "!"
		s.status.Visible = n == 0
		s.status.Text = clockText((state.wheel.freeAt or 0) - serverNow())
	end
end

task.spawn(function()
	while true do
		local hud = findHud()
		if hud then
			for _, def in TILE_DEFS do
				local t = tiles[def.id]
				if not t or t.plate.Root.Parent ~= hud then
					if t then
						t.plate.Root:Destroy()
					end
					makeTile(hud, def)
				end
			end
			placeTiles(hud)
		end
		task.wait(0.25)
	end
end)

---------------------------------------------------------------- live timers / animation
local pulse = 0
local lastSecond = -1
RunService.Heartbeat:Connect(function(dt)
	pulse += dt
	local second = math.floor(serverNow())
	if second ~= lastSecond then
		lastSecond = second
		refreshTiles()
		if openPanel == daily then
			refreshDaily()
		elseif openPanel == wheelPanel then
			refreshWheel()
		end
	end
	if openPanel == daily and state and state.daily.ready then
		local card = cards[state.daily.nextDay]
		if card then
			card.scale.Scale = 1 + math.sin(pulse * 5) * 0.035
			card.rays.Rotation = (pulse * 30) % 360
		end
	end
	if openPanel == daily then
		cards[7].rays.Rotation = (pulse * 20) % 360
	end
	if openPanel == wheelPanel then
		local on = math.floor(pulse * (if spinning then 8 else 2)) % 2
		for i, b in bulbs do
			b.BackgroundColor3 = if i % 2 == on then Color3.fromHex("FFF7C2") else Color3.fromHex("FF9A3C")
		end
		halo.Rotation = (pulse * 10) % 360
	end
	for _, t in tiles do
		if t.dot.Visible then
			local k = DOT + math.sin(pulse * 6) * 2
			t.dot.Size = UDim2.fromOffset(k, k)
		end
	end
	-- the free spin / daily reward timer can run out while playing
	if state then
		local n = serverNow()
		if not state.daily.ready and (state.daily.nextAt or 0) > 0 and n >= state.daily.nextAt then
			state.daily.ready = true
			RequestRemote:FireServer("state")
		end
		if not state.wheel.free and (state.wheel.freeAt or 0) > 0 and n >= state.wheel.freeAt then
			state.wheel.free = true
			RequestRemote:FireServer("state")
		end
	end
end)

player:GetAttributeChangedSignal("InBattle"):Connect(function()
	if player:GetAttribute("InBattle") == true then
		hidePanel()
	end
end)

---------------------------------------------------------------- remotes
local function popupOpen(): boolean
	local backdrop = player.PlayerGui:FindFirstChild("FreeAPetPopupsBackdrop")
	local d = backdrop and backdrop:FindFirstChild("Dim")
	return d ~= nil and d:IsA("GuiObject") and d.Visible
end

local poppedOnJoin = false
StateRemote.OnClientEvent:Connect(function(view)
	if typeof(view) ~= "table" or typeof(view.daily) ~= "table" or typeof(view.wheel) ~= "table" then
		return
	end
	state, stateAt = view, os.clock()
	refreshDaily()
	refreshWheel()
	refreshTiles()
	if not poppedOnJoin then
		poppedOnJoin = true
		if view.daily.ready then
			task.spawn(function()
				task.wait(3) -- let the HUD and the join toasts settle first
				local t0 = os.clock()
				while popupOpen() and os.clock() - t0 < 30 do -- e.g. "Welcome back!"
					task.wait(0.5)
				end
				task.wait(0.4)
				if state.daily.ready and not openPanel and player:GetAttribute("InBattle") ~= true then
					showPanel(daily)
				end
			end)
		end
	end
end)

ResultRemote.OnClientEvent:Connect(function(result)
	if typeof(result) ~= "table" then
		return
	end
	if result.kind == "daily" and result.ok then
		local card = cards[result.day]
		if card then
			card.scale.Scale = 1.2
			TweenService:Create(card.scale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
		SoundService:PlayLocalSound(if result.day == 7 then bigWinSound else winSound)
	elseif result.kind == "spin" then
		if result.ok and typeof(result.index) == "number" and RewardData.Wheel[result.index] then
			if openPanel ~= wheelPanel then
				showPanel(wheelPanel)
			end
			playSpin(result.index, result.text or RewardData.Wheel[result.index].name, result.big == true)
		elseif disc:GetAttribute("Animating") ~= true then
			spinning = false
			showResult(if result.reason == "BUSY" then "Busy, try again in a moment" else "No spins left", G.Grey)
			refreshWheel()
		end
	end
end)

fit()
RequestRemote:FireServer("state")
