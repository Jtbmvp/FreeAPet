--!nonstrict
-- Everything the event draws on the glass: letterbox, black, title card, subtitles, SKIP, the lobby, the party strip and
-- the rewards. It draws what it is given and reports three presses (Skip, Ready, Leave). It decides nothing.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local SocialService = game:GetService("SocialService")
local UserInputService = game:GetService("UserInputService")
local Client = script.Parent.Parent
local K = require(Client.DesignUI.Screens.CombatKit)
local Signal = require(Client.DesignUI.Core.Signal)
local Html = require(Client.DesignUI.Core.Html)
local Config = require(ReplicatedStorage.Shared.Config)
local Layout = require(Client.DesignUI.Core.Layout)
local BattleSummary = require(Client.DesignUI.Screens.BattleSummary)
local Progression = require(ReplicatedStorage.Shared.ProgressionMath)
local Bosses = require(ReplicatedStorage.Shared.Combat.Bosses)
local Titles = require(ReplicatedStorage.Shared.Config.Titles)
local Skin = require(script.Parent.Skin)
local Story = require(script.Parent.Story)

local Screen = {}
Screen.__index = Screen
local col = Color3.fromHex
local BAR = 0.105 -- share of the height taken by each letterbox bar
local LEFT = Enum.TextXAlignment.Left

local function gui(name: string, order: number, insets: Enum.ScreenInsets): ScreenGui
	local made = Instance.new("ScreenGui")
	made.Name, made.DisplayOrder, made.ScreenInsets, made.ResetOnSpawn = name, order, insets, false
	made.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	made.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return made
end
local function solid(parent: Instance, name: string): Frame
	local frame = K.frame(parent, name)
	frame.BackgroundColor3, frame.BackgroundTransparency = Color3.new(), 0
	return frame
end
local function fade(object: Instance, seconds: number, props: any)
	-- Fades are not motion: they stay with Reduced Motion on.
	if seconds <= 0 then
		for key, value in props do
			(object :: any)[key] = value
		end
	else
		TweenService:Create(object, TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), props):Play()
	end
end
-- A block of the design's own units, held to one corner or edge. floor = the least it shrinks to, so fingers can hit it.
local function block(self: any, name: string, anchor: Vector2, at: UDim2, w: number, h: number, floor: number?): Frame
	local frame = K.frame(self.safe, name, 0, 0, w, h)
	frame.AnchorPoint, frame.Position = anchor, at
	local scale = Instance.new("UIScale")
	scale.Parent = frame
	table.insert(self.scales, { scale = scale, floor = floor or 0.45 })
	return frame
end

function Screen.new(): any
	local self = setmetatable({ scales = {}, connections = {}, asked = {} }, Screen)
	self.Skip, self.Ready, self.Leave = Signal.new(), Signal.new(), Signal.new()
	self.Invite, self.Pick, self.Pets, self.Accept, self.Rested = Signal.new(), Signal.new(), Signal.new(), Signal.new(), Signal.new()
	self.back = gui("KrampusFilm", 40, Enum.ScreenInsets.None)
	self.front = gui("KrampusEvent", 41, Enum.ScreenInsets.CoreUISafeInsets)
	self.safe = K.full(self.front, "Safe")

	self.top, self.bottom = solid(self.back, "BarTop"), solid(self.back, "BarBottom")
	self.top.Size, self.bottom.Size = UDim2.fromScale(1, 0), UDim2.fromScale(1, 0)
	self.bottom.AnchorPoint, self.bottom.Position = Vector2.new(0, 1), UDim2.fromScale(0, 1)
	self.dark = solid(self.back, "Black")
	self.dark.Size, self.dark.BackgroundTransparency, self.dark.ZIndex = UDim2.fromScale(1, 1), 1, 5

	-- title card
	local card = block(self, "Title", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.74), 1200, 250)
	self.card = card
	self.headline = K.label(card, "Headline", "", 0, 0, 1200, 170, 164)
	K.grad(self.headline, "FFF1D6", "FF3A30")
	self.under = K.label(card, "Under", "", 0, 168, 1200, 54, 44, nil, col("FFDFA8"))
	card.Visible = false

	-- subtitles: the name in its own colour, then the words
	local line = block(self, "Subtitles", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1 - BAR, -8), 1080, 104, 0.6)
	self.words = K.label(line, "Words", "", 0, 0, 1080, 104, 44)
	self.words.RichText, self.words.TextWrapped = true, true
	self.words.TextYAlignment = Enum.TextYAlignment.Bottom
	line.Visible = false
	self.line = line

	-- SKIP
	local skip = block(self, "SkipBlock", Vector2.new(1, 1), UDim2.new(1, -14, 1, -10), 206, 74, 0.62)
	self.skipBlock = skip
	self.skipButton = Skin.button(skip, "Skip", "SKIP", 0, 0, 206, 70, Skin.Grey, 32, function()
		self.Skip:Fire()
	end)
	skip.Visible = false

	self:_lobby()
	self:_fight()

	local function layout()
		local size = self.safe.AbsoluteSize
		if size.X < 1 then
			return
		end
		local unit = math.min(size.X / 1672, size.Y / 845)
		for _, item in self.scales do
			item.scale.Scale = math.max(unit, item.floor)
		end
		-- Subtitles never reach the SKIP button's corner, nor the edges of an upright phone.
		local scale = math.max(unit, 0.6)
		local wide = math.min(1080, (size.X * 0.94) / scale)
		self.line.Size = UDim2.fromOffset(wide, 104)
		self.words.Size = UDim2.fromOffset(wide, 104)
	end
	table.insert(self.connections, self.safe:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout))
	layout()
	return self
end

function Screen:bars(on: boolean, seconds: number)
	fade(self.top, seconds, { Size = UDim2.fromScale(1, if on then BAR else 0) })
	fade(self.bottom, seconds, { Size = UDim2.fromScale(1, if on then BAR else 0) })
end
function Screen:black(on: boolean, seconds: number)
	fade(self.dark, seconds, { BackgroundTransparency = if on then 0 else 1 })
end
function Screen:title(on: boolean, text: string?, sub: string?)
	local show = on and text ~= nil
	if show then
		self.headline.Text, self.under.Text = text, sub or ""
		self.card.Visible = true
	end
	for _, label in { self.headline, self.under } do
		if show then
			label.TextTransparency, label.UIStroke.Transparency = 1, 1
		end
		fade(label, if show then 0.18 else 0.4, { TextTransparency = if show then 0 else 1 })
		fade(label.UIStroke, if show then 0.18 else 0.4, { Transparency = if show then 0 else 1 })
	end
end
-- A short word from the event, over everything, for a few seconds.
function Screen:notice(text: string)
	if self.note then
		self.note:Destroy()
	end
	-- Only the words, as the game writes them: white with a thick ink outline, the level in gold.
	local note = Html.label(self.safe, { name = "Notice", text = (text:gsub("Level %d+", '<font color="#FFD84A">%0</font>')), ts = 40, font = "Num", stroke = 10, strokeColor = Html.INK2, w = 1100, h = 64 })
	note.RichText = true
	self.note = note
	note.AnchorPoint, note.Position = Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0.2, 0)
	local size = self.safe.AbsoluteSize
	local full = math.clamp(math.min(size.X / 1672, size.Y / 845), 0.5, 2)
	local scale = Instance.new("UIScale")
	scale.Scale = full * 0.6
	scale.Parent = note
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = full }):Play()
	task.delay(3.6, function()
		if self.note ~= note then
			return
		end
		local out = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		for _, item in note:GetDescendants() do
			if item:IsA("UIStroke") then
				TweenService:Create(item, out, { Transparency = 1 }):Play()
			end
		end
		TweenService:Create(note, out, { TextTransparency = 1, Position = UDim2.new(0.5, 0, 0.17, 0) }):Play()
		task.wait(0.45)
		if self.note == note then
			self.note = nil
			note:Destroy()
		end
	end)
end
-- who = a key of Story.SPEAKERS. nil clears the line.
function Screen:subtitle(who: string?, text: string?)
	if self.said == text then
		return
	end
	self.said = text
	local speaker = who and Story.SPEAKERS[who]
	self.line.Visible = speaker ~= nil and text ~= nil
	if speaker and text then
		self.words.Text = `<font color="#{speaker.colour}">{speaker.name}:</font> {text}`
	end
end

-- state = nil hides it; { votes, total, voted }. Alone, one press is the whole vote, so no count is shown.
function Screen:skip(state: any)
	self.skipBlock.Visible = state ~= nil
	if not state then
		if GuiService.SelectedObject == self.skipButton.Hit then
			GuiService.SelectedObject = nil
		end
		return
	end
	self.skipButton:SetText(if state.total > 1 then `SKIP {state.votes}/{state.total}` else "SKIP")
	self.skipButton:SetEnabled(not state.voted)
	self.skipButton.Label.TextColor3 = if state.voted then col("92FF28") else Color3.new(1, 1, 1)
	if not state.voted and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = self.skipButton.Hit
	end
end

------------------------------------------------------------------ the lobby
function Screen:_lobby()
	local w, h = 1000, 726
	local panel = block(self, "Lobby", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.53), w, h, 0.42)
	panel.Visible = false
	self.panel = panel
	local head = Skin.window(panel, w, h, "Krampus Awakening", Skin.Red)
	self.clock = Skin.chip(head, { name = "Clock", x = w - 12 - 148, y = 16, w = 128, h = 46, text = "", ts = 27, color = "FFE066", z = 6 })
	Html.label(panel, { name = "Hint", text = "Starts when everyone is ready", ts = 22, font = "Bold", color = "E1E1EF", stroke = 4, x = 40, y = 97, w = w - 80, h = 34, z = 4 })
	self.seats = {}
	for i = 1, 4 do
		local card = Skin.card(panel, "Seat" .. i, 32 + (i - 1) * 238, 136, 222, 268)
		local open = Html.make("TextButton", card.frame, { Name = "Invite", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", Visible = false, ZIndex = 9 })
		open.Activated:Connect(function()
			self:guests(true)
		end)
		self.seats[i] = { card = card, open = open }
	end
	-- What Krampus may leave behind, with the server's own odds. Each comes once: after that the plate says so.
	self.chances = {}
	for i, drop in { { id = "title", text = "Title chance", w = 400 }, { id = "pet", text = "Krampus Pet chance", w = 520 } } do
		local plate = Html.box(panel, { name = drop.id .. "Chance", x = if i == 1 then 32 else 448, y = 414, w = drop.w, h = 62, grad = { "2C2846", "15132A" }, r = 6, b = 4, bc = "090710", z = 4 })
		if drop.id == "pet" then
			Html.icon(plate, "krampus", { name = "Icon", x = 12, y = 6, w = 50, h = 50, z = 5 })
		else
			Html.icon(plate, "trophy", { name = "Icon", x = 12, y = 6, w = 50, h = 50, z = 5 })
		end
		Html.label(plate, { name = "What", text = drop.text, ts = 28, stroke = 6, ax = "Left", x = 74, y = 6, w = drop.w - 200, h = 50, z = 5 })
		self.chances[drop.id] = Html.label(plate, { name = "Chance", text = "", ts = 34, stroke = 7, color = "FFE066", ax = "Right", x = drop.w - 138, y = 6, w = 120, h = 50, z = 5 })
	end
	Html.label(panel, { name = "First", text = "Choose who fights first", ts = 20, font = "Bold", color = "E1E1EF", stroke = 4, ax = "Left", x = 34, y = 484, w = 400, h = 30, z = 4 })
	self.tiles = {}
	for i = 1, 3 do
		self.tiles[i] = Skin.tile(panel, "Pet" .. i, 32 + (i - 1) * 104, 518, 94, function()
			self.Pick:Fire(i)
		end)
	end
	self.petsButton = Skin.button(panel, "ChangePets", "Change Pets", 348, 523, 268, 80, Skin.Blue, 32, function()
		self.Pets:Fire()
	end)
	self.inviteButton = Skin.button(panel, "InvitePlayers", "Invite Players", 636, 523, 332, 80, Skin.Pink, 34, function()
		self:guests(true)
	end)
	self.leaveButton = Skin.button(panel, "Leave", "Leave", 32, 626, 300, 78, Skin.Grey, 36, function()
		self.Leave:Fire()
	end)
	self.readyButton = Skin.button(panel, "Ready", "Ready", 348, 626, 620, 78, Skin.Green, 42, function()
		self.Ready:Fire()
	end)
	-- The Pets menu takes the panel's place while it is open; the seat in the party is kept.
	table.insert(self.connections, Players.LocalPlayer:GetAttributeChangedSignal("MenuOpen"):Connect(function()
		if self.lobbyView then
			self:lobby(self.lobbyView)
		end
	end))
	for _, signal in { Players.PlayerAdded, Players.PlayerRemoving } do
		table.insert(self.connections, signal:Connect(function()
			task.defer(function()
				if self.list then
					self:guests(true)
				end
			end)
		end))
	end
end

-- message = { untilTime, team }: this player must still wait. The panel opens as always, darkened, with the time left on top.
function Screen:rest(message: any)
	local mine = Players.LocalPlayer
	local view: any = { won = message.won, participants = { { userId = mine.UserId, name = mine.DisplayName, active = 1, team = message.team, ready = false } } }
	if #message.team == 0 then
		view.participants = {}
	end
	self:lobby(view)
	self.clock.Text = ""
	local w, h = 1000, 726
	local frame = Html.make("TextButton", self.panel, { Name = "Rest", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("07060F"), BackgroundTransparency = 0.22, Text = "", AutoButtonColor = false, Modal = false, ZIndex = 30 })
	Html.make("UICorner", frame, { CornerRadius = UDim.new(0, 6) })
	Html.icon(frame, "lock", { name = "Lock", x = w / 2 - 55, y = 122, w = 110, h = 110, z = 31 })
	Html.label(frame, { name = "Title", text = "Cooldown", ts = 64, stroke = 11, color = "FF4A4A", x = 0, y = 240, w = w, h = 76, z = 31 })
	Html.label(frame, { name = "Words", text = "You can face Krampus again in", ts = 28, font = "Bold", color = "E1E1EF", stroke = 5, x = 0, y = 322, w = w, h = 40, z = 31 })
	local clock = Html.label(frame, { name = "Time", text = "", ts = 104, stroke = 14, color = "FFE066", x = 0, y = 362, w = w, h = 126, z = 31 })
	local shut = Skin.button(frame, "Close", "Close", w / 2 - 170, 516, 340, 82, Skin.Grey, 38, function()
		self.Leave:Fire()
	end)
	shut.Root.ZIndex = 31
	self.resting = { frame = frame, view = view }
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = shut.Hit
	end
	task.spawn(function()
		while self.resting and self.resting.frame == frame do
			local left = math.ceil(message.untilTime - workspace:GetServerTimeNow())
			if left <= 0 then
				self:lobby(nil)
				self.Rested:Fire() -- the wait is over: ask for a place again, and the normal panel comes back
				return
			end
			clock.Text = string.format("%d:%02d", left // 60, left % 60)
			task.wait(0.2)
		end
	end)
end

-- Who can be asked in: everyone else in this server, and Roblox friends elsewhere through Roblox's own window.
function Screen:guests(on: boolean)
	local kept = if self.list then self.list.rows.CanvasPosition else Vector2.zero
	if self.list then
		self:_drop(self.list.frame)
		self.list = nil
	end
	local view = self.lobbyView
	if not on or not view then
		return
	end
	local w, h = 640, 560
	local frame = block(self, "Guests", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.53), w, h, 0.42)
	frame.ZIndex = 20
	Html.make("TextButton", frame, { Name = "Block", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 0 })
	Skin.window(frame, w, h, "Invite Players", Skin.Pink)
	Html.closeX(frame, { x = w - 78, y = 14, w = 62 }).Activated:Connect(function()
		self:guests(false)
	end)
	local rows = Html.make("ScrollingFrame", frame, {
		Name = "Rows", Position = UDim2.fromOffset(24, 104), Size = UDim2.fromOffset(w - 48, 348), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 8, ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 4,
	})
	self.list = { frame = frame, rows = rows }
	local count = 0
	for _, person in Players:GetPlayers() do
		if person ~= Players.LocalPlayer then
			local id = person.UserId
			local inside, asked = false, (self.asked[id] or 0) > os.clock()
			for _, member in view.participants do
				inside = inside or member.userId == id
			end
			local row = Html.box(rows, { name = person.Name, x = 4, y = 4 + count * 86, w = w - 68, h = 76, grad = { "2C2846", "15132A" }, r = 6, b = 4, bc = "090710", z = 4 })
			Html.make("ImageLabel", row, { Name = "Face", Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(60, 60), BackgroundTransparency = 1, Image = `rbxthumb://type=AvatarHeadShot&id={id}&w=100&h=100`, ZIndex = 5 })
			local name = Html.label(row, { name = "Who", text = person.DisplayName, ts = 26, stroke = 5, ax = "Left", x = 82, y = 8, w = 290, h = 60, z = 5 })
			name.TextTruncate = Enum.TextTruncate.AtEnd
			local busy = person:GetAttribute("InBattle") == true
			local text = if inside then "Joined" elseif busy then "Busy" elseif asked then "Invited" else "Invite"
			local button = Skin.button(row, "Ask", text, w - 68 - 186, 9, 174, 56, if text == "Invite" then Skin.Green else Skin.Grey, 26, function()
				self.asked[id] = os.clock() + 10
				self.Invite:Fire(id)
				self:guests(true)
				task.delay(10.1, function()
					if self.list then
						self:guests(true)
					end
				end)
			end)
			button:SetEnabled(text == "Invite")
			count += 1
		end
	end
	rows.CanvasSize, rows.CanvasPosition = UDim2.fromOffset(0, count * 86 + 8), kept
	if count == 0 then
		Html.label(frame, { name = "Nobody", text = "Nobody else is in this server yet.", ts = 24, font = "Bold", color = "E1E1EF", stroke = 4, x = 40, y = 230, w = w - 80, h = 60, z = 5 })
	end
	local outside = Skin.button(frame, "Outside", "Invite from Roblox", 24, h - 92, w - 48, 72, Skin.Blue, 32, function()
		task.spawn(function()
			local ok, can = pcall(SocialService.CanSendGameInviteAsync, SocialService, Players.LocalPlayer)
			if not ok or not can or not pcall(SocialService.PromptGameInvite, SocialService, Players.LocalPlayer) then
				self:notice("Roblox invitations are not available right now.")
			end
		end)
	end)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = outside.Hit
	end
end

-- Somebody asks this player in. message = { name, userId, session, endsAt }, nil closes the question.
function Screen:invitation(message: any)
	if self.asking then
		self:_drop(self.asking)
		self.asking = nil
	end
	if not message then
		return
	end
	local w, h = 620, 276
	local frame = block(self, "Invitation", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 96), w, h, 0.42)
	self.asking = frame
	Skin.window(frame, w, h, "Party Invite", Skin.Red)
	local words = Html.label(frame, { name = "Words", text = `{message.name} wants your help against Krampus!`, ts = 26, font = "Bold", stroke = 4, x = 28, y = 98, w = w - 56, h = 70, z = 5 })
	words.TextWrapped = true
	Skin.button(frame, "Decline", "Not Now", 24, 182, 210, 72, Skin.Grey, 30, function()
		self:invitation(nil)
	end)
	local join = Skin.button(frame, "Join", "Join", 250, 182, w - 274, 72, Skin.Green, 36, function()
		self:invitation(nil)
		self.Accept:Fire(message.session)
	end)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = join.Hit
	end
	task.delay(math.max(1, message.endsAt - workspace:GetServerTimeNow()), function()
		if self.asking == frame then
			self:invitation(nil)
		end
	end)
end
function Screen:_drop(frame: Frame)
	for i = #self.scales, 1, -1 do
		if self.scales[i].scale:IsDescendantOf(frame) then
			table.remove(self.scales, i)
		end
	end
	frame:Destroy()
end
local function me(view: any): any
	for _, member in view.participants do
		if member.userId == Players.LocalPlayer.UserId then
			return member
		end
	end
	return nil
end
Screen.me = me

function Screen:lobby(view: any)
	self.lobbyView = view
	if self.resting and view ~= self.resting.view then
		local old = self.resting
		self.resting = nil
		old.frame:Destroy()
	end
	local shown = view ~= nil and Players.LocalPlayer:GetAttribute("MenuOpen") ~= true
	local opening = shown and not self.panel.Visible
	self.panel.Visible = shown
	if not shown then
		self:guests(false)
		for _, tile in self.tiles do
			tile:clear()
		end
		for _, seat in self.seats do
			seat.key = nil
			seat.card:clear() -- no live pet or rarity clock is left running behind a closed panel
		end
		return
	end
	for i, slot in self.seats do
		local member, card = view.participants[i], slot.card
		local pet = member and member.team[member.active]
		local key = pet and pet.speciesId or ""
		if slot.key ~= key then
			slot.key = key
			if pet then
				card:pet(key, Config.Species[key].rarity)
			else
				card:empty()
			end
		end
		card.top.Text = if member then member.name else ""
		slot.open.Visible = member == nil
		card.name.Text = if pet then Config.Species[key].displayName else "Invite"
		card.line.Text = if not member then "" elseif member.ready then "Ready!" elseif member.unfit then "No team" else "Choosing..."
		card.line.TextColor3 = if member and member.ready then col("92FF28") else col("FFE066")
	end
	local odds, won = Bosses.Krampus.rewards, view.won or {}
	for id, label in self.chances do
		label.Text = if won[id] then "Owned" else string.format("%g%%", odds[id .. "Chance"] * 100)
		label.TextColor3 = if won[id] then col("92FF28") else col("FFE066")
		label.TextSize = if won[id] then 29 else 39 -- the word needs more room than a number
	end
	local mine = me(view)
	local ready = mine ~= nil and mine.ready
	for i, tile in self.tiles do
		local pet = mine and mine.team[i]
		tile:set(pet and pet.speciesId, pet and Config.Species[pet.speciesId].rarity, mine ~= nil and mine.active == i)
	end
	self.inviteButton:SetEnabled(#view.participants < 4)
	if self.list and self.list.count ~= #view.participants then
		self:guests(true)
		self.list.count = #view.participants
	end
	self.readyButton:SetText(if ready then "Waiting..." else "Ready")
	self.readyButton:SetEnabled(not ready and not (mine and mine.unfit))
	self.readyButton:SetOpacity(if ready then 0.6 else 1)
	if opening and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = self.readyButton.Hit
	end
end
function Screen:countdown(text: string)
	if self.clock.Text ~= text then
		self.clock.Text = text
	end
end

------------------------------------------------------------------ the fight
function Screen:_fight()
	-- the others' pets, on the left edge under the top bar
	local strip = block(self, "Party", Vector2.new(0, 0), UDim2.new(0, 14, 0, 62), 330, 280)
	strip.Visible = false
	self.strip = strip
	self.rows = {}
	for i = 1, 3 do
		local row = K.plate(K.frame(strip, "Mate" .. i, 0, (i - 1) * 92, 330, 84), "14101F", 6, 4)
		local name = K.label(row, "Who", "", 14, 4, 220, 34, 26, LEFT)
		local state = K.label(row, "State", "", 214, 4, 104, 34, 24, Enum.TextXAlignment.Right)
		local hp = K.bar(row, "HP", 302, 30)
		hp.frame.Position = UDim2.fromOffset(14, 42)
		self.rows[i] = { row = row, name = name, state = state, hp = hp }
	end
end
function Screen:party(view: any)
	local shown = 0
	if view then
		for _, member in view.participants do
			if member.userId ~= Players.LocalPlayer.UserId and shown < 3 then
				shown += 1
				local row, pet = self.rows[shown], member.team[member.active]
				row.name.Text = member.name
				row.state.Text = if member.spectator then "Down" elseif member.locked then "Set" else "..."
				row.state.TextColor3 = if member.spectator then col("FF6A6A") elseif member.locked then col("8CFF6A") else col("FFD28A")
				row.hp.update(pet.hp, pet.maxHp)
			end
		end
	end
	for i, row in self.rows do
		row.row.Visible = i <= shown
	end
	self.strip.Visible = shown > 0
end

------------------------------------------------------------------ the rewards
-- The same summary as every other battle (DesignUI BattleSummary), with what the event adds.
-- player = { level, xp } from before the fight.
function Screen:rewards(reward: any, player: any?)
	if not reward then
		if self.summary then
			self.summary:Hide()
		end
		return
	end
	if not self.summary then
		self.summaryEnv = Layout.mount({ Name = "KrampusSummary", Order = 42 })
		self.summaryEnv.BackdropGui.Enabled = false
		self.summary = BattleSummary.new(self.summaryEnv.Stage)
		self.summary.Continue:Connect(function()
			self.Leave:Fire()
		end)
	end
	local prizes = {}
	if reward.pet then
		table.insert(prizes, { icon = "krampus", name = "Krampus", tag = "EXCLUSIVE", rarity = "Exclusive" })
	end
	if reward.title then
		table.insert(prizes, { icon = "trophy", name = Config.Titles.naughty.id, tag = "TITLE", colors = { col("FF4A4A"), col("3BE07A") } })
	end
	local row
	if player and player.level and player.xp then
		local level, xp = player.level, player.xp + reward.xp
		while xp >= Progression.PlayerXpToNext(level) do
			xp -= Progression.PlayerXpToNext(level)
			level += 1
		end
		row = {
			lv = player.level, xp = player.xp, need = Progression.PlayerXpToNext(player.level), gain = reward.xp,
			finalLv = level, finalXp = xp, finalNeed = Progression.PlayerXpToNext(level),
		}
	end
	local cash = require(game:GetService("ReplicatedStorage").Shared.Format).Commas(reward.cash)
	self.summary:Show({
		result = "win", quiet = true, sub = "You won!", rows = {}, player = row, prizes = prizes,
		rewards = { { icon = "cash", text = "+$" .. cash, color = col("7CF03A") } },
	})
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = self.summary.Root:FindFirstChild("Continue", true):FindFirstChildWhichIsA("GuiButton", true)
	end
end

function Screen:Destroy()
	self:rewards(nil)
	self:lobby(nil)
	self:invitation(nil)
	for _, connection in self.connections do
		connection:Disconnect()
	end
	if self.summaryEnv then
		self.summaryEnv.Gui:Destroy()
		self.summaryEnv.BackdropGui:Destroy()
	end
	self.back:Destroy()
	self.front:Destroy()
	for _, signal in { self.Skip, self.Ready, self.Leave, self.Invite, self.Pick, self.Pets, self.Accept, self.Rested } do
		signal:Destroy()
	end
end
return Screen
