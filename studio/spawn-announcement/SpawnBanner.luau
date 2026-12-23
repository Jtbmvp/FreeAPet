-- SpawnBanner: "A Legendary Spirit Wolf has spawned in the Forest!" in big letters at the top of the screen.
-- One at a time: the next message waits for the one on screen to leave. Push({ rarity, name, biome, biomeName, hint? }).
-- Held(): keep messages waiting. Dock(y): where it sits. Resized(height): room it takes (0 = gone).
-- Rarity colours come only from RarityLabel (Config.RarityStyle); the biome takes its Index header colours.
local TextService = game:GetService("TextService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Sfx = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sfx"))
local DesignUI = script.Parent.Parent
local Theme = require(DesignUI.Core.Theme)
local Html = require(DesignUI.Core.Html)
local Motion = require(DesignUI.Core.Motion)
local RarityLabel = require(DesignUI.Parent.UI.RarityLabel)

local G = Theme.Grad
local BIOME_GRAD = { Forest = G.Forest, Desert = G.Desert, Ice = G.Blue, Kingdom = G.Purple } -- as in IndexPanel

local FONT = Font.new("rbxasset://fonts/families/LuckiestGuy.json")
local WIDTH = 1040 -- between the HUD's left column and the leaderboard, like Notices
local BIG, SMALL, HINT = 78, 56, 32 -- text sizes
local STROKE, DROP = 0.1, 0.075 -- outline and shadow offset, as a share of the text size
local LINE_GAP, BELOW = 2, 10
local SECONDS, FADE_OUT, PAUSE = 4, 0.35, 0.15
local MAX_WAITING = 8
local HOLD_POLL = 0.25
local SHINY_FROM = Theme.RarityStyle.Legendary.order -- this tier and up glow and shimmer

local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local key = NumberSequenceKeypoint.new
local TOP_LIGHT = NumberSequence.new({ key(0, 0.35), key(0.44, 0.75), key(0.5, 1), key(1, 1) })
local SHIMMER = NumberSequence.new({ key(0, 1), key(0.4, 1), key(0.5, 0.1), key(0.6, 1), key(1, 1) })

local SpawnBanner = {}
SpawnBanner.__index = SpawnBanner

function SpawnBanner.new(stage)
	local self = setmetatable({ Held = nil, Resized = nil, _waiting = {}, _running = false }, SpawnBanner)
	self.Root = Html.make("Frame", stage, {
		Name = "SpawnBanner",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(960, 118),
		Size = UDim2.fromOffset(WIDTH, 0),
		ZIndex = 9,
	})
	return self
end

function SpawnBanner:Dock(y)
	self.Root.Position = UDim2.fromOffset(960, y)
end

local function measure(text, size)
	local params = Instance.new("GetTextBoundsParams")
	params.Text, params.Font, params.Size, params.Width = text, FONT, size, 1e4
	local ok, bounds = pcall(TextService.GetTextBoundsAsync, TextService, params)
	return if ok then math.ceil(bounds.X) else math.ceil(#text * size * 0.52)
end

-- Text layers of one word, back to front: glow, shadow, face, top light, shimmer.
local function word(banner, row, x, spec, ts)
	local width = measure(spec.text, ts)
	local holder = Html.make("Frame", row, {
		Name = spec.name or "Word",
		Position = UDim2.fromOffset(x, 0),
		Size = UDim2.new(0, width, 1, 0),
		ZIndex = if spec.shiny then 1 else 2, -- its glow stays behind the other words
	})
	local thickness = ts * STROKE
	local function layer(name, z, color, transparency, dy)
		return Html.make("TextLabel", holder, {
			Name = name,
			Text = spec.text,
			FontFace = FONT,
			TextSize = ts,
			TextColor3 = color,
			TextTransparency = transparency,
			Position = UDim2.fromOffset(0, dy or 0),
			Size = UDim2.fromScale(1, 1),
			ZIndex = z,
		})
	end
	local function outline(label, color, width_, transparency)
		return Html.make("UIStroke", label, {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
			LineJoinMode = Enum.LineJoinMode.Round,
			Thickness = width_,
			Color = color,
			Transparency = transparency,
		})
	end
	local fades = banner.fades
	if spec.shiny then
		local glow = outline(layer("Glow", 1, WHITE, 1), spec.shiny, thickness * 2.3, 0.6)
		table.insert(banner.loops, Motion.loop(glow, { Transparency = 0.82, Thickness = thickness * 1.8 }, 0.7))
		table.insert(fades, { glow, "Transparency" })
	end
	local shadow = layer("Shadow", 2, BLACK, 0.55, ts * DROP)
	table.insert(fades, { shadow, "TextTransparency" })
	table.insert(fades, { outline(shadow, BLACK, thickness, 0.55), "Transparency" })
	local face = layer("Face", 3, WHITE, 0)
	table.insert(fades, { face, "TextTransparency" })
	table.insert(fades, { outline(face, Html.INK, thickness, 0), "Transparency" })
	if spec.rarity then
		table.insert(banner.removers, RarityLabel.Apply(face, spec.rarity))
	elseif spec.grad then
		Html.make("UIGradient", face, { Color = Theme.gradient(spec.grad[1], spec.grad[2]), Rotation = 90 })
	end
	local light = layer("TopLight", 4, WHITE, 0)
	Html.make("UIGradient", light, { Rotation = 90, Transparency = TOP_LIGHT })
	table.insert(fades, { light, "TextTransparency" })
	if spec.shiny and not Motion.Reduced then
		local shimmer = layer("Shimmer", 5, WHITE, 0)
		local band = Html.make("UIGradient", shimmer, { Rotation = 20, Transparency = SHIMMER, Offset = Vector2.new(-0.8, 0) })
		table.insert(fades, { shimmer, "TextTransparency" })
		banner.shimmer = band
	end
	return width
end

-- One centred line of words. Returns its width and height.
local function line(banner, y, ts, words)
	local height = math.ceil(ts * 1.1)
	local row = Html.make("Frame", banner.group, { Name = "Line", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, y) })
	local gap, x = ts * 0.3, 0
	for index, spec in words do
		if index > 1 then
			x += if spec.tight then ts * 0.04 else gap
		end
		x += word(banner, row, x, spec, ts)
	end
	row.Size = UDim2.fromOffset(x, height)
	return x, height
end

function SpawnBanner:_show(item)
	local token = Theme.RarityStyle[item.rarity]
	local shiny = if token and token.order >= SHINY_FROM then token.color else nil
	local group = Html.make("Frame", nil, { Name = "Message", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0) })
	local banner = { group = group, fades = {}, loops = {}, removers = {} }
	local widest, top = line(banner, 0, BIG, {
		{ text = item.article },
		{ text = item.rarity, name = "Rarity", rarity = item.rarity, shiny = shiny },
		{ text = item.name, name = "Pet", rarity = item.rarity },
	})
	local second, small = line(banner, top + LINE_GAP, SMALL, {
		{ text = "has spawned in the" },
		{ text = item.biomeName, name = "Biome", grad = BIOME_GRAD[item.biome] },
		{ text = "!", tight = true },
	})
	widest = math.max(widest, second)
	local height = top + LINE_GAP + small
	if item.hint then
		local third, extra = line(banner, height + LINE_GAP, HINT, { { text = item.hint, name = "Hint" } })
		widest, height = math.max(widest, third), height + LINE_GAP + extra
	end
	group.Size = UDim2.fromOffset(widest, height)
	local fit = math.min(1, WIDTH / widest)
	local scale = Html.make("UIScale", group, { Scale = if Motion.Reduced then fit else fit * 0.3 })
	if self.Resized then
		self.Resized(height * fit + BELOW)
	end
	group.Parent = self.Root
	Sfx.Play("notify")
	Motion.tween(scale, 0.45, { Scale = fit }, "Back")
	-- the light crosses the rarity word a few times while the message is up
	local band = banner.shimmer
	if band then
		task.spawn(function()
			while group.Parent do
				band.Offset = Vector2.new(-0.8, 0)
				Motion.tween(band, 0.9, { Offset = Vector2.new(0.8, 0) }, "QuadIO").Completed:Wait()
				task.wait(0.5)
			end
		end)
	end
	task.wait(SECONDS)
	for _, loop in banner.loops do
		loop:Cancel()
	end
	for _, fade in banner.fades do
		Motion.tween(fade[1], FADE_OUT, { [fade[2]] = 1 })
	end
	task.wait(FADE_OUT)
	for _, remove in banner.removers do
		remove()
	end
	group:Destroy()
end

function SpawnBanner:Push(item)
	table.insert(self._waiting, item)
	if #self._waiting > MAX_WAITING then
		table.remove(self._waiting, 1)
	end
	if self._running then
		return
	end
	self._running = true
	task.spawn(function()
		while #self._waiting > 0 do
			if self.Held and self.Held() then
				task.wait(HOLD_POLL)
				continue
			end
			local ok, err = pcall(self._show, self, table.remove(self._waiting, 1))
			if not ok then
				warn("[SpawnBanner] " .. tostring(err))
				self.Root:ClearAllChildren()
			end
			if #self._waiting > 0 then
				task.wait(PAUSE)
			end
		end
		self._running = false
		if self.Resized then
			self.Resized(0)
		end
	end)
end

return SpawnBanner
