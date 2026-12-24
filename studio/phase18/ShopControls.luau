--!nonstrict
-- CLIENT. The few things on screen while browsing: product, price, stock, what it does, arrows, Buy, Close Shop.
-- Draws what the scene tells it and reports what was pressed. Keys and controller buttons use the Input
-- Action System in one sinking context, so nothing else reacts to them meanwhile.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local ChatBar = game:GetService("TextChatService"):FindFirstChildOfClass("ChatInputBarConfiguration")
local Controls = {}

-- Someone writing in the chat must not close the shop with an X or buy with an E. Roblox's own chat box is not
-- a TextBox this script can see, so its setting is asked too.
function Controls.typing(): boolean
	return UserInputService:GetFocusedTextBox() ~= nil or (ChatBar ~= nil and ChatBar.IsFocused)
end

local KEYS = {
	Previous = { Enum.KeyCode.Left, Enum.KeyCode.A, Enum.KeyCode.DPadLeft, Enum.KeyCode.ButtonL1 },
	Next = { Enum.KeyCode.Right, Enum.KeyCode.D, Enum.KeyCode.DPadRight, Enum.KeyCode.ButtonR1 },
	Buy = { Enum.KeyCode.E, Enum.KeyCode.Return, Enum.KeyCode.ButtonA },
	Cancel = { Enum.KeyCode.F, Enum.KeyCode.ButtonX }, -- only while a price waits for a yes
	Close = { Enum.KeyCode.X, Enum.KeyCode.ButtonB },
	Details = { Enum.KeyCode.I, Enum.KeyCode.ButtonY },
	Nothing = { Enum.KeyCode.W, Enum.KeyCode.S, Enum.KeyCode.Up, Enum.KeyCode.Down, Enum.KeyCode.Space, Enum.KeyCode.Q },
}

function Controls.cash(n: number): string
	local s = string.format("%d", n):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	return "$" .. s
end

-- pressed(action, how): "Previous" | "Next" | "Buy" | "Cancel" | "Details" | "Close"; how = "screen" | "key", for the log
function Controls.new(shopName: string, pressed: (string, string) -> ()): any
	local player = Players.LocalPlayer
	local Core = player.PlayerScripts.Client.DesignUI.Core
	local Html, Theme = require(Core.Html), require(Core.Theme)
	local self = {}
	local connections = {}

	local gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "Phase18Shop", false, 70
	gui:SetAttribute("Phase18Shop", true)
	local scales = {}
	local function group(name: string, anchor: Vector2, position: UDim2, w: number, h: number): Frame
		local f = Html.make("Frame", gui, { Name = name, AnchorPoint = anchor, Position = position, Size = UDim2.fromOffset(w, h) })
		table.insert(scales, Html.make("UIScale", f))
		return f
	end
	local function plate(parent, options, action)
		options.b, options.r, options.press, options.pressScale, options.hit = 5, 8, 3, 0.97, 0
		local p = Html.plate(parent, options)
		p.Hit.Selectable = false -- controller buttons act directly; there is no cursor to move
		table.insert(connections, p.Activated:Connect(function() pressed(action, "screen") end))
		return p
	end

	local HEIGHT = 296
	local bottom = group("Product", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -14), 900, HEIGHT)
	local count = Html.label(bottom, { name = "Count", w = 900, h = 28, ts = 20, font = "Bold", stroke = 5, color = Theme.Colors.Muted })
	local title = Html.label(bottom, { name = "Title", y = 26, w = 900, h = 60, ts = 46, stroke = 9 })
	local status = Html.label(bottom, { name = "Status", y = 86, w = 900, h = 40, ts = 28, font = "Num", stroke = 7, rich = true })
	-- One short sentence, always there; two lines at most.
	local about = Html.label(bottom, { name = "Description", y = 124, w = 900, h = 64, ts = 25, font = "Bold", stroke = 6, wrap = true })
	local buy = plate(bottom, { name = "Buy", x = 295, y = 196, w = 310, h = 92, grad = Theme.Grad.Green, text = "BUY", ts = 32, stroke = 7 }, "Buy")
	local cancel = plate(bottom, { name = "Cancel", x = 460, y = 196, w = 310, h = 92, grad = Theme.Grad.Grey, text = "CANCEL", ts = 32, stroke = 7 }, "Cancel")
	cancel:SetVisible(false)
	local info = plate(bottom, { name = "Details", x = 786, y = 200, w = 84, h = 84, grad = Theme.Grad.Blue, text = "i", ts = 40, stroke = 7 }, "Details")

	local left = group("Left", Vector2.new(0, 0.5), UDim2.new(0, 24, 0.5, 0), 112, 112)
	local right = group("Right", Vector2.new(1, 0.5), UDim2.new(1, -24, 0.5, 0), 112, 112)
	local previous = plate(left, { name = "Previous", w = 112, h = 112, grad = Theme.Grad.Orange, text = "<", ts = 58, stroke = 8 }, "Previous")
	local next_ = plate(right, { name = "Next", w = 112, h = 112, grad = Theme.Grad.Orange, text = ">", ts = 58, stroke = 8 }, "Next")

	local corner = group("Corner", Vector2.new(1, 0), UDim2.new(1, -20, 0, 8), 300, 80)
	local close = plate(corner, { name = "Close", w = 300, h = 80, grad = Theme.Grad.Close, text = "CLOSE SHOP", ts = 28, stroke = 7 }, "Close")
	local wallet = group("Wallet", Vector2.new(0, 0), UDim2.new(0, 24, 0, 8), 420, 96)
	local cash = Html.label(wallet, { name = "Cash", w = 420, h = 60, ts = 38, stroke = 9, font = "Num", ax = "Left", color = Theme.Colors.Cash })
	local clock = Html.label(wallet, { name = "Restock", y = 60, w = 420, h = 32, ts = 24, stroke = 6, font = "Num", ax = "Left", color = Theme.Colors.Muted })

	-- The rules of this product, only when asked for: beside the "i" when there is room, else top middle, between the cash and Close (see fit).
	local facts = group("Facts", Vector2.new(1, 0), UDim2.new(1, -150, 0, 100), 480, 0)
	local sheet = Html.box(facts, { name = "Sheet", w = 480, h = 0, bg = Html.GLASS, alpha = 0.86, r = 8, b = 4, auto = "Y", visible = false })
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom, pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 14), UDim.new(0, 14), UDim.new(0, 18), UDim.new(0, 18)
	pad.Parent = sheet
	local rules = Html.label(sheet, { name = "Rules", w = 444, h = 0, ts = 21, font = "Bold", stroke = 5, ax = "Left", ay = "Top", wrap = true, rich = true, auto = "Y" })
	rules.Size = UDim2.new(1, 0, 0, 0)

	local top = group("Line", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0.13, 0), 1050, 120)
	local line = Html.label(top, { name = "Text", w = 1050, h = 120, ts = 36, stroke = 9, wrap = true })

	-- Input
	local context = Instance.new("InputContext")
	context.Name, context.Priority, context.Sink = "Phase18ShopInput", 3000, true
	local actions = {}
	for name, keys in KEYS do
		local action = Instance.new("InputAction")
		action.Name, action.Type = name, Enum.InputActionType.Bool
		for _, key in keys do
			local binding = Instance.new("InputBinding")
			binding.KeyCode = key
			binding.Parent = action
		end
		action.Parent = context
		actions[name] = action
		if name ~= "Nothing" then
			table.insert(connections, action.Pressed:Connect(function()
				if not Controls.typing() then pressed(name, "key") end
			end))
		end
	end
	context.Parent = gui

	-- The key next to the word, for the device in use. Touch needs none.
	local hints = { { buy, "Buy", 1, 3 }, { cancel, "Cancel", 1, 2 }, { close, "Close", 1, 2 } } -- plate, action, keyboard and controller entry of KEYS
	local words = { [buy] = "BUY", [cancel] = "CANCEL", [close] = "CLOSE SHOP" }
	local images = {}
	for _, h in hints do
		images[h[1]] = Html.make("ImageLabel", h[1].Content, { Name = "Button", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0), Size = UDim2.fromOffset(44, 44), Visible = false })
	end
	local function relabel()
		local kind = UserInputService.PreferredInput
		for _, h in hints do
			local p, keys = h[1], KEYS[h[2]]
			local image = if kind == Enum.PreferredInput.Gamepad then UserInputService:GetImageForKeyCode(keys[h[4]]) else ""
			images[p].Image, images[p].Visible = image, image ~= ""
			p:SetText(words[p] .. if kind == Enum.PreferredInput.KeyboardAndMouse then `  [{UserInputService:GetStringForKeyCode(keys[h[3]])}]` else "")
		end
	end
	table.insert(connections, UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(relabel))
	relabel()
	local function fit()
		local size = Workspace.CurrentCamera.ViewportSize
		-- Phones: never smaller than a thumb. Narrow windows: the 900 wide block still fits between the arrows' edges.
		local s = math.min(math.clamp(size.Y / 1080, 0.54, 1.6), (size.X - 20) / 920)
		for _, scale in scales do scale.Scale = s end
		self.covered = HEIGHT * s / size.Y -- share of the screen height behind the product block
		local beside = 436 * s -- right edge of the "i", from the middle of the screen
		local room = (size.X / 2 - beside - 20) / s
		local near = room >= 330
		local wide = if near then math.min(480, room) else 480
		facts.AnchorPoint = if near then Vector2.new(0, 1) else Vector2.new(0.5, 0)
		facts.Position = if near then UDim2.new(0.5, beside, 1, -18) else UDim2.new(0.5, 0, 0, 8)
		facts.Size, sheet.Size = UDim2.fromOffset(wide, 0), UDim2.fromOffset(wide, 0)
		sheet.AnchorPoint = Vector2.new(0, if near then 1 else 0) -- grows upwards from the button, or down from the top edge
	end
	table.insert(connections, gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))
	table.insert(connections, Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit))
	fit()

	local token = 0
	-- One line of text near the top: a refusal, a notice or the merchant speaking.
	function self.say(text: string, seconds: number?, color: Color3?)
		token += 1
		local mine = token
		line.Text, line.TextColor3 = text, color or Color3.new(1, 1, 1)
		if text ~= "" then
			task.delay(seconds or 3, function() if token == mine then line.Text = "" end end)
		end
	end
	-- Time to the next restock, always on screen.
	function self.clock(text: string) clock.Text = "NEXT RESTOCK " .. text end
	-- s = { product, index, total, cash, offer?, locked, details?, restock (text) }
	function self.show(s: any)
		local p, offer = s.product, s.offer
		count.Text = `{shopName}   ·   {s.index} / {s.total}` .. (if p.owned > 0 then `   ·   You own {p.owned}` else "")
		about.Text = (p.description or p.effects[1]) .. (if p.note then " " .. p.note else "")
		title.Text = p.name
		cash.Text = Controls.cash(s.cash)
		self.clock(s.restock)
		local open = p.status == "AVAILABLE"
		local word = if open then `<font color="#92FF28">AVAILABLE</font>` else `<font color="#FF8A7A">{if p.status == "SOLD_OUT" then "SOLD OUT" else "UNAVAILABLE"}</font>`
		if offer then
			status.Text = `Buy one for <font color="#92FF28">{Controls.cash(offer.price)}</font>?`
		elseif open then
			status.Text = `<font color="#92FF28">{Controls.cash(p.price)}</font>   ·   {word}   ·   {p.stock} in stock`
		else
			status.Text = `{Controls.cash(p.price)}   ·   {word}`
		end
		words[buy] = if offer then "CONFIRM" else "BUY"
		buy.Root.Position = UDim2.fromOffset(if offer then 130 else 295, 196) -- alone in the middle, or beside Cancel
		cancel:SetVisible(offer ~= nil)
		buy:SetGrad(if offer then Theme.Grad.Gold elseif open then Theme.Grad.Green else Theme.Grad.Grey)
		relabel()
		buy:SetOpacity(if s.locked then 0.65 else 1) -- 1 = no dimming
		sheet.Visible = s.details == true
		info:SetGrad(if s.details then Theme.Grad.Gold else Theme.Grad.Blue)
		local list = {}
		for _, text in p.effects do if text ~= p.description then table.insert(list, `<font color="#92FF28">{text}</font>`) end end
		for _, text in p.restrictions do table.insert(list, "•  " .. text) end
		rules.Text = table.concat(list, "\n")
		previous:SetVisible(s.index > 1)
		next_:SetVisible(s.index < s.total)
	end
	-- Only the merchant's line stays while the merchant is on screen.
	function self.quiet(on: boolean)
		for _, f in { bottom, left, right, corner, wallet, facts } do f.Visible = not on end
		top.Position = UDim2.new(0.5, 0, if on then 0.78 else 0.13, 0) -- like a subtitle, not across the face
	end
	function self.destroy()
		for _, c in connections do c:Disconnect() end
		gui:Destroy()
	end
	self.gui = gui
	gui.Parent = player.PlayerGui
	return self
end

return Controls
