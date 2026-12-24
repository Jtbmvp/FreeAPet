-- StarterPick: the first choice of the game. Three living pets, each on a card with its own colours and its own element; the one
-- under the pointer or the thumb steps forward, plays a move and tints the whole screen.
-- SetStarters(names, speciesIds). Signals: Chosen(index, name), Played. The starter service owns every grant and save.
local RunService = game:GetService("RunService")
local Core = script.Parent.Parent.Core
local Theme = require(Core.Theme)
local Kit = require(Core.Kit)
local Motion = require(Core.Motion)
local Signal = require(Core.Signal)
local PetStage = require(Core.PetStage)
local Portrait = require(script.Parent.Parent.Parent.UI.PetPortrait)

local C, G, hex = Theme.Colors, Theme.Grad, Theme.hex
local V2, U, make = Vector2.new, UDim2.fromOffset, Kit.make
local GLOW, RAYS, FLARE, BUBBLE, RING = "rbxassetid://136196649112815", "rbxassetid://75429405374317", "rbxassetid://138465042169699", "rbxassetid://111500997470480", "rbxassetid://139244772981069"
local EMBER = "rbxassetid://123996415156708"

-- top, bottom: the card. light: glow and rays. mote, art, rise: what floats round the pet (sparks jump, embers rise, bubbles wobble).
local LOOK = {
	Glimmouse = { top = hex("C79BFF"), bottom = hex("5B21C9"), light = hex("FFE27A"), deep = hex("2A0F63"), mote = hex("FFF1A0"), art = FLARE, rise = 14, size = { 8, 17 }, blink = true },
	Plazadillo = { top = hex("FFC05A"), bottom = hex("D8420F"), light = hex("FFD98A"), deep = hex("5C1705"), mote = hex("FFF3B8"), art = EMBER, rise = 34, size = { 7, 15 } },
	Spoutle = { top = hex("8DF0FF"), bottom = hex("1467DE"), light = hex("D4FBFF"), deep = hex("07295F"), mote = hex("E2FCFF"), art = BUBBLE, rise = 22, size = { 8, 19 } },
}
local PLAIN = { top = hex("D5DCE8"), bottom = hex("6C7690"), light = C.White, deep = hex("20263A"), mote = C.White, art = GLOW, rise = 16, size = { 7, 14 } }
local W, H = 198, 226

local StarterPick = {}

local function image(parent, id, size, pos, colour, clear, z)
	return make("ImageLabel", parent, { Image = id, AnchorPoint = V2(0.5, 0.5), Size = size, Position = pos, ImageColor3 = colour, ImageTransparency = clear, ZIndex = z or 1 })
end

function StarterPick.new(stage)
	local self = { Chosen = Signal.new(), Played = Signal.new(), CloseRequested = Signal.new(), BlockClose = true }
	local root = make("Frame", stage, { Name = "StarterPick", Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = Theme.Z.Starter })
	self.Root = root
	-- the room takes the colour of whoever steps forward
	local mood = make("Frame", root, { Name = "Mood", AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1.6, 0, 1.6, 0), BackgroundColor3 = hex("0B0E1A"), BackgroundTransparency = 0.12 })
	local halo = image(root, GLOW, U(980, 760), UDim2.fromScale(0.5, 0.52), hex("5468B8"), 0.55, 1)
	local title = Kit.label(root, { Name = "Title", Text = "Choose your first pet", TS = 36, Stroke = 4.8, Pos = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 42), Z = 3 })
	local row = make("Frame", root, { Name = "Row", Position = UDim2.new(0.5, 0, 0, 72), AnchorPoint = V2(0.5, 0), Size = U(W * 3 + 28 * 2, H), ZIndex = 2 })
	Kit.list(row, "H", 28, "Center", "Top")

	local sel, hover, names, ids, cards = nil, nil, {}, {}, {}
	local pending, open, clock, link = false, false, 0, nil
	local choose = Kit.button(root, { Name = "Choose", Size = U(300, 46), Anchor = V2(0.5, 1), Pos = UDim2.new(0.5, 0, 1, -10), Grad = G.Grey, Text = "Pick a pet", TS = 23, Stroke = 3, HitPad = 0, Z = 3 })
	choose:SetOpacity(0.75)

	local function look(i) return LOOK[ids[i]] or PLAIN end
	local function refresh()
		local front = hover or sel
		for i, c in pairs(cards) do
			local on, chosen = i == front, i == sel
			Motion.tween(c.Scale, 0.32, { Scale = if on then 1.07 elseif front then 0.95 else 1 }, if on then "Back" else "Out")
			Motion.tween(c.Holder, 0.32, { Position = U(0, if on then -4 else 2) }, "Out")
			Motion.tween(c.Shade, 0.25, { BackgroundTransparency = if on or not front then 1 else 0.62 }, "Out")
			Motion.tween(c.Aura, 0.35, { ImageTransparency = if on then 0.12 else 0.6 }, "Out")
			Motion.tween(c.Rays, 0.35, { ImageTransparency = if on then 0.45 else 0.78 }, "Out")
			c.Ring.Color = if chosen then C.White else C.Outline
			c.Ring.Thickness = if chosen then 5 else 4
			c.Check.Visible = chosen
			c.Focus = on
		end
		local tone = front and look(front)
		Motion.tween(mood, 0.45, { BackgroundColor3 = tone and tone.deep or hex("0B0E1A") }, "Out")
		Motion.tween(halo, 0.45, { ImageColor3 = tone and tone.top or hex("5468B8"), ImageTransparency = tone and 0.35 or 0.55 }, "Out")
	end
	local function show(i) -- one move of its own, played on the spot
		local c = cards[i]
		local rig = c and c.Live and c.Stage.rig
		if rig and rig.attacks and (c.Stage.clip == "Idle") then
			c.Stage:PlayOnce(rig.attacks[4])
		end
	end
	local function select(i)
		if pending then return end
		sel = i
		choose:SetText("Choose " .. names[i])
		choose:SetGrad({ look(i).top, look(i).bottom })
		choose:SetOpacity(1)
		refresh()
		show(i)
	end

	local function motes(card, tone) -- a handful of drifting lights, moved by the one loop below
		local list = {}
		for n = 1, 11 do
			local size = tone.size[1] + (tone.size[2] - tone.size[1]) * ((n * 0.381) % 1)
			table.insert(list, { gui = image(card, tone.art, U(size, size), U(0, 0), tone.mote, 1, 3), x = (n * 0.618) % 1, at = (n * 0.271) % 1, pace = 0.75 + ((n * 0.523) % 1) * 0.6, size = size })
		end
		return list
	end
	local function step(dt)
		clock += dt
		for i, c in cards do
			local tone = c.Tone
			c.Rays.Rotation = (clock * (if c.Focus then 16 else 7) + i * 40) % 360
			c.Ped.ImageTransparency = 0.35 + 0.12 * math.sin(clock * 2 + i)
			for _, m in c.Motes do
				local life = (m.at + clock * m.pace * tone.rise / 170 * (if c.Focus then 1.5 else 1)) % 1
				local fade = math.min(1, life * 5, (1 - life) * 3)
				if tone.blink then
					fade *= 0.35 + 0.65 * math.abs(math.sin(clock * 5 * m.pace + m.x * 20))
				end
				m.gui.Position = UDim2.new(0.06 + 0.88 * m.x, math.sin(clock * 1.6 * m.pace + m.x * 30) * 7, 0.86 - 0.74 * life, 0)
				m.gui.ImageTransparency = 1 - fade * (if c.Focus then 0.95 else 0.6)
			end
		end
	end
	local function running(on)
		open = on
		for _, c in cards do
			if c.Live then c.Stage:SetActive(on) end
		end
		if on and not link and not Motion.Reduced then
			link = RunService.RenderStepped:Connect(step)
		elseif not on and link then
			link:Disconnect()
			link = nil
		end
	end

	function self:SetStarters(list, speciesIds)
		for _, c in cards do
			if c.Stage then c.Stage:Destroy() end
		end
		table.clear(cards)
		sel, hover, names, ids = nil, nil, list, speciesIds
		choose:SetText("Pick a pet")
		choose:SetGrad(G.Grey)
		choose:SetOpacity(0.75)
		for _, c in ipairs(row:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
		for i, name in ipairs(list) do
			local tone = look(i)
			local slot = make("Frame", row, { Size = U(W, H), LayoutOrder = i })
			local holder = make("Frame", slot, { Size = UDim2.fromScale(1, 1), Position = U(0, 2) })
			local mid = make("Frame", holder, { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1) })
			local scale = Instance.new("UIScale")
			scale.Parent = mid
			local aura = image(mid, GLOW, U(W * 2, H * 1.75), UDim2.fromScale(0.5, 0.5), tone.top, 0.6, 1)
			local card = make("CanvasGroup", mid, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.White, BackgroundTransparency = 0, ZIndex = 2 })
			Kit.corner(card, 14)
			-- the colour is a layer of its own: a gradient on the group itself would dye everything drawn inside it
			Kit.grad(make("Frame", card, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.White, BackgroundTransparency = 0, ZIndex = 0 }), { tone.top, tone.bottom })
			local ring = Kit.stroke(card, C.Outline, 4)
			local rays = image(card, RAYS, U(380, 380), UDim2.new(0.5, 0, 0, 96), tone.light, 0.78, 1)
			image(card, GLOW, U(230, 230), UDim2.new(0.5, 0, 0, 98), tone.light, 0.1, 1)
			local floor = make("Frame", card, { Position = UDim2.new(0, 0, 1, -78), Size = UDim2.new(1, 0, 0, 78), BackgroundColor3 = C.White, BackgroundTransparency = 0, ZIndex = 2 })
			Kit.grad(floor, { tone.bottom, tone.deep })
			local fade = floor:FindFirstChildOfClass("UIGradient")
			fade.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.45, 0.25), NumberSequenceKeypoint.new(1, 0) })
			local ped = image(card, RING, U(158, 40), UDim2.new(0.5, 0, 1, -54), tone.light, 0.35, 3)
			image(card, GLOW, U(150, 34), UDim2.new(0.5, 0, 1, -53), tone.deep, 0.05, 3)
			local drift = motes(card, tone)
			make("Frame", card, { Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = C.White, BackgroundTransparency = 0.45, ZIndex = 4 })
			-- the pet stands in front of its card and may lean out of it
			local pet = PetStage.new(mid, { name = "Pet", size = U(W + 34, 206), pos = U(-17, -12), z = 3, priority = true })
			local live = pet:Set(speciesIds[i], "Baby")
			if not live then
				local still = Portrait.New(speciesIds[i], false, "Baby")
				still.AnchorPoint, still.Position, still.Size, still.ZIndex = V2(0.5, 0), UDim2.new(0.5, 0, 0, 8), U(160, 160), 3
				still.Parent = mid
			end
			Kit.label(mid, { Name = "PetName", Text = name, TS = 26, Stroke = 3.6, Pos = UDim2.new(0, 0, 1, -45), Size = UDim2.new(1, 0, 0, 34), Z = 4 })
			local shade = make("Frame", mid, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("06070D"), BackgroundTransparency = 1, ZIndex = 5 })
			Kit.corner(shade, 14)
			local check = make("Frame", mid, { Position = UDim2.new(1, 8, 0, -8), AnchorPoint = V2(1, 0), Size = U(34, 34), BackgroundColor3 = C.White, BackgroundTransparency = 0, Visible = false, ZIndex = 6 })
			Kit.corner(check, UDim.new(0.5, 0))
			Kit.grad(check, G.GreenB)
			Kit.stroke(check, C.Outline, 3)
			Kit.label(check, { Text = "✓", TS = 21, Stroke = 2.4 })
			local hit = make("TextButton", mid, { Name = "Pick" .. i, Size = UDim2.fromScale(1, 1), ZIndex = 7 })
			hit.Activated:Connect(function() select(i) end)
			local function enter() if not pending and hover ~= i then hover = i refresh() end end
			local function leave() if hover == i then hover = nil refresh() end end
			hit.MouseEnter:Connect(enter)
			hit.SelectionGained:Connect(enter)
			hit.MouseLeave:Connect(leave)
			hit.SelectionLost:Connect(leave)
			cards[i] = { Holder = holder, Scale = scale, Aura = aura, Rays = rays, Ring = ring, Ped = ped, Shade = shade, Check = check, Hit = hit, Stage = pet, Live = live, Motes = drift, Tone = tone }
			if not Motion.Reduced then -- they come up one after the other
				holder.Position = U(0, 330)
				Motion.tween(holder, 0.6, { Position = U(0, 2) }, "Back", 0.1 + i * 0.09)
			end
		end
		if open then running(true) end
	end

	-- Confirm
	local dlg = Kit.dialog(root, { Name = "ConfirmStarter", Title = "Choose?", Grad = G.GreenB, Width = 360 })
	Kit.label(dlg.Body, { Text = "You can't change your starter later.", TS = 14, Font = "Body", Color = hex("E4E8EE"), Wrap = true, Size = UDim2.new(1, 0, 0, 36), Order = 1 })
	local br = make("Frame", dlg.Body, { Size = UDim2.new(1, 0, 0, 52), LayoutOrder = 2 })
	Kit.list(br, "H", 10, "Center", "Center")
	local back = Kit.button(br, { Size = UDim2.new(0.5, -5, 0, 46), Grad = G.Grey, Text = "Back", TS = 20, Order = 1, HitPad = 0 })
	local ok = Kit.button(br, { Name = "Confirm", Size = UDim2.new(0.5, -5, 0, 46), Grad = G.GreenB, Text = "Confirm", TS = 20, Order = 2, HitPad = 0 })
	back.Activated:Connect(function() dlg:Close() end)
	choose.Activated:Connect(function()
		if not sel or pending then return end
		dlg.Title.Text = "Choose " .. names[sel] .. "?"
		Kit.grad(dlg.Header, { look(sel).top, look(sel).bottom })
		dlg:Open()
	end)

	-- Welcome: the chosen one alone, in its own light
	local wel = make("TextButton", root, { Name = "Welcome", Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 10 })
	local wback = make("Frame", wel, { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.6, 1.6), BackgroundColor3 = hex("05080E"), BackgroundTransparency = 0 })
	local wrays = image(wel, RAYS, U(900, 900), UDim2.new(0.5, 0, 0, 160), C.White, 0.6, 1)
	local wglow = image(wel, GLOW, U(620, 520), UDim2.new(0.5, 0, 0, 160), C.White, 0.2, 1)
	local wpet = PetStage.new(wel, { name = "Pet", size = U(330, 216), pos = UDim2.new(0.5, -165, 0, 50), z = 2, priority = true })
	local wtitle = Kit.label(wel, { Text = "", TS = 40, Stroke = 5.2, Pos = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 50), Z = 3 })
	local wsub = Kit.label(wel, { Text = "Your first partner is ready.", TS = 16, Stroke = 2.4, Pos = UDim2.fromOffset(0, 270), Size = UDim2.new(1, 0, 0, 22), Z = 3 })
	local wsc = Instance.new("UIScale")
	wsc.Parent = wtitle
	local play = Kit.button(wel, { Name = "Play", Size = U(200, 50), Anchor = V2(0.5, 1), Pos = UDim2.new(0.5, 0, 1, -14), Grad = G.GreenB, Text = "Let's go!", TS = 26, Stroke = 3.2, HitPad = 0, Z = 3 })
	local spin = nil
	local function unwelcome()
		wel.Visible = false
		wpet:SetActive(false)
		if spin then spin:Cancel() spin = nil end
	end
	play.Activated:Connect(function() unwelcome() self.Played:Fire() end)
	ok.Activated:Connect(function()
		if pending or not sel then return end
		dlg:Close()
		self.Chosen:Fire(sel, names[sel])
	end)
	function self:Welcome(name)
		local i = sel or table.find(names, name) or 1
		local tone = look(i)
		running(false)
		wtitle.Text = name .. " is yours!"
		wsub.Text = "Your first partner is ready."
		wback.BackgroundColor3, wrays.ImageColor3, wglow.ImageColor3 = tone.deep, tone.light, tone.top
		play:SetGrad({ tone.top, tone.bottom })
		wel.Visible = true
		if ids[i] and wpet:Set(ids[i], "Baby") then
			wpet:SetActive(true)
			task.delay(0.45, function()
				local rig = wpet.rig
				if wel.Visible and rig and rig.attacks then wpet:PlayOnce(rig.attacks[4]) end
			end)
		end
		spin = Motion.spin(wrays, 40)
		wsc.Scale = 0.6
		Motion.tween(wsc, 0.45, { Scale = 1 }, "Back")
	end
	function self:SetPending(value)
		pending = value
		choose:SetEnabled(not value)
		choose:SetText(value and "Saving your starter…" or (sel and ("Choose " .. names[sel]) or "Pick a pet"))
		for _, c in cards do c.Hit.Interactable = not value end
	end
	function self:FirstButton() return cards[1] and cards[1].Hit end

	function self:Open()
		root.Visible = true
		if not open and not wel.Visible then running(true) end
	end
	function self:Close()
		root.Visible = false
		running(false)
		unwelcome()
	end
	title.Visible = true
	return self
end

return StarterPick
