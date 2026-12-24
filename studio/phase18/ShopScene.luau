--!nonstrict
-- CLIENT. The merchant visit: introduction, gliding from product to product, buying, thank-you, and a
-- safe way back. ShopScene.new() is the presentation for ClientMain.start(). It decides nothing: prices,
-- stock and purchases are the server's answers.
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Camera = require(script.Parent.ShopCamera)
local Controls = require(script.Parent.ShopControls)
local Lock = require(script.Parent.ShopLock)
local Merchants = require(script.Parent.MerchantRegistry)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Poses = require(ReplicatedStorage:FindFirstChild("MerchantPoses") or script.Parent.MerchantPoses) -- the one MerchantIdle runs
local Client = require(script.Parent.ClientMain)
local SoundCue = require(script.Parent.SoundCue)

local Scene = {}
Scene.PRODUCT_FOV = 50
Scene.INTRO = 2.4 -- seconds, the first visit of a play session: the whole shop, then its keeper; any press skips it
Scene.AGAIN = 1.5 -- every later visit: straight to the keeper, who greets again
Scene.THANKS_AGAIN = 10 -- seconds before the camera visits the merchant again; the line always shows
-- Only while the shared audio system is off; with it, the merchant.* cues play.
Scene.SOUNDS = { open = "rbxassetid://9126283592", bought = "rbxassetid://1840076509", refused = "rbxassetid://9119717523", move = "rbxassetid://9119717523" }
-- Views of a merchant, from its head: { forward, side, up, fov }. wide opens the introduction, close ends it.
Scene.SHOTS = {
	GnomBert = { wide = { 17, 3, 3.5, 55 }, close = { 5.5, 2.5, 1, 42 } }, -- from the side: his capsule stands in front of him
	Zahir = { wide = { 17, -3, 3, 55 }, close = { 5, 2.6, -0.3, 42 } }, -- below the lantern
	Mori = { wide = { 17, 4, 3, 55 }, close = { 7, -1.5, 0.5, 42 } },
	Sebastian = { wide = { 19, -6, 2.5, 55 }, close = { 7.5, -1.5, 0.5, 42 } },
}
local NOTICE = {
	RateLimited = "One moment, please.", Busy = "You can't buy that right now.", ProfileNotReady = "Your data is still loading.",
	StaleConfirmation = "That offer has expired. Try again.",
	RotationChanged = "The shelves were just restocked. Take another look.",
}
local ENDED = { InvalidSession = true, SessionExpired = true, TooFar = true }
local RED = Color3.fromHex("FFB0A4")

function Scene.new(): any
	Poses.start()
	local player = Players.LocalPlayer
	local scene, visit, met = {}, nil, {}
	local log: { any } = {} -- the last 20 visits that ended and what ended them
	local function note(v: any, why: string)
		if v.noted or not v.controls then return end
		v.noted = true
		table.insert(log, { merchant = v.merchant.id, why = why, after = os.clock() - v.began, device = UserInputService.PreferredInput.Name })
		if #log > 20 then table.remove(log, 1) end
	end

	local function sound(name: string)
		if SoundCue.play("merchant." .. (if name == "bought" then "purchase" else name)) or not Scene.SOUNDS[name] then return end
		local s = Instance.new("Sound")
		s.SoundId, s.Volume = Scene.SOUNDS[name], if name == "move" then 0.25 else 0.5
		local group = SoundService:FindFirstChild("SFX")
		if group and group:IsA("SoundGroup") then s.SoundGroup = group end
		s.PlayOnRemove, s.Parent = true, SoundService
		s:Destroy()
	end

	-- A camera view of the merchant. Pulled in when something solid stands in between.
	local function shot(v: any, spec: { number }, scale: number?): CFrame?
		local root = v.model and v.model:FindFirstChild("HumanoidRootPart")
		local head = v.model and v.model:FindFirstChild("Head")
		if not root or not head then return nil end
		local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit
		local side = look:Cross(Vector3.yAxis)
		local aim = head.Position - Vector3.new(0, 0.5, 0)
		local offset = (look * spec[1] + side * spec[2] + Vector3.new(0, spec[3] + 0.5, 0)) * (scale or 1)
		local params = RaycastParams.new()
		params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, v.ignore()
		params:AddToFilter(v.model)
		local hit = Workspace:Spherecast(aim, 0.4, offset, params)
		if hit then offset = offset.Unit * math.max(3, hit.Distance - 0.3) end
		return CFrame.lookAt(aim + offset, aim)
	end

	local finish
	local function begin(model: Model?, merchantId: string, from: any?): any
		if visit then finish(visit, true) end
		local camera = Workspace.CurrentCamera
		local v
		v = { model = model, merchant = Merchants.byId[merchantId], connections = {}, thanked = -math.huge, closed = false, began = os.clock(),
			saved = { cf = camera.CFrame, fov = camera.FieldOfView, type = camera.CameraType } }
		function v.ignore(): { Instance }
			local list = {}
			local shop = Workspace:FindFirstChild("Shop_" .. v.merchant.biome)
			table.insert(list, shop and shop:FindFirstChild("Blockers")) -- invisible: never in the camera's way
			for _, p in Players:GetPlayers() do table.insert(list, p.Character) end
			table.insert(list, Workspace:FindFirstChild("Animals"))
			return list
		end
		visit = v
		v.lock = Lock.engage()
		v.camera = Camera.new(if from then from.cf else camera.CFrame, if from then from.fov else camera.FieldOfView, v.ignore)
		-- The server closes these visits too; this is only faster.
		local function interrupted() scene.close("Interrupted") end -- died, respawned or a battle began
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then table.insert(v.connections, humanoid.Died:Connect(interrupted)) end
		table.insert(v.connections, player.CharacterRemoving:Connect(interrupted))
		table.insert(v.connections, player:GetAttributeChangedSignal("InBattle"):Connect(function()
			if player:GetAttribute("InBattle") == true then interrupted() end
		end))
		return v
	end

	-- Back to exactly what was there. instant: death, battle, teleport, or another visit starting.
	function finish(v: any, instant: boolean)
		if v.done then return end
		v.closed = true
		for _, c in v.connections do c:Disconnect() end
		table.clear(v.connections)
		if v.stopPose then v.stopPose() v.stopPose = nil end
		if v.controls then v.controls.destroy() v.controls = nil end
		local function home()
			if v.done then return end
			v.done = true
			if visit == v then visit = nil end
			local mine = v.camera:owns()
			v.camera:stop()
			local camera = Workspace.CurrentCamera
			if mine then -- a battle or cutscene that already took over keeps the camera
				camera.CameraType = v.saved.type
				if not instant then camera.CFrame = v.saved.cf end
			end
			if math.abs(camera.FieldOfView - v.camera.fov) < 0.01 then camera.FieldOfView = v.saved.fov end
			v.lock.release()
		end
		if instant then
			home()
		else
			v.lock.reveal()
			v.camera:go(v.saved.cf, v.saved.fov, 0.6, home, true)
		end
	end

	local function restockText(v: any): string
		return Client.countdown(v.view.nextRestockAt - Workspace:GetServerTimeNow())
	end
	local function draw(v: any)
		if not v.controls then return end
		v.controls.show({ product = v.view.products[v.index], index = v.index, total = #v.view.products, cash = v.view.cash,
			offer = v.offer, locked = v.busy or v.camera.moving, details = v.details, restock = restockText(v) })
	end
	local function setView(v: any, view: any)
		local id = v.view and v.view.products[v.index] and v.view.products[v.index].productId
		v.view = view
		for i, p in view.products do if p.productId == id then v.index = i end end
		draw(v)
	end
	local function refresh(v: any)
		local r = v.request("ShopView", { sessionId = v.view.sessionId })
		if not v.closed and r.ok then setView(v, r.view) end
	end

	local function moveTo(v: any, index: number, seconds: number?)
		v.index, v.offer = index, nil
		local p = v.view.products[index]
		local function arrived() if not v.closed then draw(v) end end
		if p.camera and p.look then
			local a, b = p.camera.WorldPosition, p.look.WorldPosition
			local far = (a - v.camera.cf.Position).Magnitude
			-- On a small screen the text covers more of the view: look a little lower, so the product stands above it.
			local lift = 1.5 * math.max(0, v.controls.covered - 0.26) * math.tan(math.rad(Scene.PRODUCT_FOV / 2))
			v.camera:go(CFrame.lookAt(a, b) * CFrame.Angles(-math.atan(lift), 0, 0), Scene.PRODUCT_FOV, seconds or math.clamp(0.35 + far * 0.07, 0.45, 1.2), arrived)
		else
			local cf = shot(v, Scene.SHOTS[v.merchant.id].wide) -- its shelf has not arrived here yet: still named, priced and buyable
			if cf then v.camera:go(cf, 55, 0.6, arrived) end
		end
		draw(v)
	end

	local function close(v: any)
		local request, id = v.request, v.view.sessionId
		finish(v, false)
		request("Close", { sessionId = id })
	end

	local function buy(v: any)
		local p = v.view.products[v.index]
		if v.busy or v.camera.moving then return end
		if v.offer and os.clock() - v.offer.at < 0.6 then return end -- one press never both asks and confirms
		if not v.offer and p.status ~= "AVAILABLE" then
			sound("refused")
			v.controls.say(Merchants.messages[p.status], 3, RED)
			return
		end
		v.busy = true
		draw(v)
		local body = { sessionId = v.view.sessionId, productId = p.productId, rotationKey = v.view.rotationKey,
			requestId = HttpService:GenerateGUID(false), confirmation = v.offer and v.offer.token }
		local r = v.request("Buy", body)
		if r.code == "Error" then -- the answer was lost: the same request id can never be charged twice
			task.wait(0.5)
			r = v.request("Buy", body)
		end
		v.busy = false
		if v.closed then return end
		v.offer = nil
		if r.ok then
			sound("bought")
			refresh(v)
		elseif r.code == "ConfirmationRequired" then
			local offer = { token = r.confirmation, price = r.price, at = os.clock() }
			sound("confirm")
			v.offer = offer
			task.delay(r.expiresIn, function()
				if v.offer == offer and not v.closed then v.offer = nil draw(v) end
			end)
		elseif ENDED[r.code] then
			note(v, "server: " .. r.code)
			finish(v, false)
			return
		else
			sound("refused")
			v.controls.say(r.message or NOTICE[r.code] or "That didn't go through. Try again.", 3.5, RED)
			if r.code ~= "RateLimited" and r.code ~= "InsufficientCash" then refresh(v) end
		end
		draw(v)
	end

	-- Only after the server accepted a purchase. Pressing anything ends it early.
	local function thank(v: any, body: any)
		if v.lastPaid == body.requestId then return end
		v.lastPaid = body.requestId
		v.controls.say(`"{body.thanks}"`, 3.2)
		local spec = Scene.SHOTS[v.merchant.id].close
		local cf = shot(v, spec)
		if not cf or v.visiting or os.clock() - v.thanked < Scene.THANKS_AGAIN then return end
		v.thanked, v.visiting, v.skip = os.clock(), true, false
		v.controls.quiet(true)
		v.camera:go(cf, spec[4], 0.7)
		task.wait(0.45)
		if not v.closed then v.stopPose = Poses.play(v.model, body.mood, "thanks") end
		local till = os.clock() + 2.4
		while not v.closed and not v.skip and os.clock() < till do task.wait() end
		if v.closed then return end
		v.visiting = false
		v.controls.quiet(false)
		moveTo(v, v.index, 0.6)
	end

	local function pressed(v: any, action: string, how: string)
		if v.closed then return end
		if v.visiting then v.skip = true return end
		if action == "Close" then
			SoundCue.play("merchant.close")
			note(v, "player, " .. how)
			close(v)
		elseif action == "Buy" then
			buy(v)
		elseif action == "Details" then -- stays open from product to product, to compare
			v.details = not v.details
			sound("move")
			draw(v)
		elseif action == "Cancel" then
			if not v.offer then return end
			v.offer = nil
			SoundCue.play("merchant.move")
			draw(v)
		elseif not v.busy then
			local index = v.index + (if action == "Next" then 1 else -1)
			if v.view.products[index] then
				sound("move")
				moveTo(v, index)
			end
		end
	end

	-- PRESENTATION ------------------------------------------------------------------------------------
	-- A short look at the shop and its keeper, before the dialogue. Yields. Returns the player's own view
	-- { cf, fov, type } for the dialogue to go back to, or nil when there is nothing to go back from.
	function scene.intro(model: Model, merchantId: string): any
		if not Scene.SHOTS[merchantId] then return nil end
		if GuiService.ReducedMotionEnabled then -- no camera flight, but still a greeting
			Poses.play(model, Merchants.byId[merchantId].mood, "greet")
			return nil
		end
		local first = not met[merchantId]
		met[merchantId] = true
		local v = begin(model, merchantId)
		local shots = Scene.SHOTS[merchantId]
		-- Ends with the player's own field of view, because the dialogue narrows whatever it finds: closer instead of narrower.
		local fov = v.saved.fov
		local wide, near = shot(v, shots.wide), shot(v, shots.close, math.tan(math.rad(shots.close[4] / 2)) / math.tan(math.rad(fov / 2)))
		if not wide or not near then finish(v, true) return nil end
		local skip = false
		table.insert(v.connections, UserInputService.InputBegan:Connect(function(input)
			local t = input.UserInputType
			if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch or t == Enum.UserInputType.Keyboard or t == Enum.UserInputType.Gamepad1 then skip = true end
		end))
		local lead, long = if first then 0.75 else 0, if first then Scene.INTRO else Scene.AGAIN
		if first then v.camera:go(wide, shots.wide[4], 0.7) end
		local began, posed = os.clock(), false
		while not v.closed and not skip and os.clock() - began < lead + long do
			local t = os.clock() - began
			if t >= lead and not posed then
				posed = true
				v.stopPose = Poses.play(model, v.merchant.mood, "greet")
				v.camera:go(near, fov, if first then long - 0.5 else 0.8, nil, true)
			end
			task.wait()
		end
		if v.closed then return nil end
		-- Hand over to the dialogue in this same frame: HUD state is given back, the camera stays where it is.
		local saved = v.saved
		v.done, v.closed, visit = true, true, nil
		for _, c in v.connections do c:Disconnect() end
		v.camera:stop()
		Workspace.CurrentCamera.FieldOfView = fov
		v.lock.release()
		return saved
	end

	-- from = { cf, fov }: where the dialogue's camera was. model = the merchant.
	function scene.open(view: any, request: any, from: any?, model: Model?)
		local v = begin(model, view.merchantId, from)
		v.view, v.request, v.index, v.busy = view, request, 1, false
		v.controls = Controls.new(view.shopName, function(action, how) pressed(v, action, how) end)
		sound("open")
		moveTo(v, 1, 1.1)
		task.spawn(function() -- time to the next restock
			while not v.closed do
				if v.controls then v.controls.clock(restockText(v)) end
				task.wait(0.25) -- the text itself changes once a second
			end
		end)
	end

	function scene.close(reason: string?)
		local v = visit
		if not v then return end
		note(v, reason or "unknown")
		local instant = reason == "Interrupted" or player:GetAttribute("InBattle") == true
			or (v.camera.cf.Position - v.saved.cf.Position).Magnitude > 60 -- teleported
		local request, view = v.request, v.view
		if instant or not v.closed then finish(v, instant) end
		if reason == "Interrupted" and request then task.spawn(request, "Close", { sessionId = view.sessionId }) end
	end

	function scene.event(kind: string, body: any)
		local v = visit
		if kind == "Purchased" and v and v.controls and not v.closed and body.merchantId == v.merchant.id then thank(v, body) end
	end

	function scene.restocked(view: any)
		local v = visit
		if not v or v.closed or not v.view or v.view.sessionId ~= view.sessionId then return end
		v.offer = nil
		setView(v, view)
		sound("restock")
		v.controls.say("New stock has just arrived!", 4)
	end

	-- For tests and the debugger.
	function scene.history(): { any } return log end
	function scene.state(): any
		local v = visit
		return if v then { index = v.index, moving = v.camera.moving, cuts = v.camera.cuts, offer = v.offer ~= nil, visiting = v.visiting,
			busy = v.busy, closed = v.closed, hidden = v.lock.hidden(), browsing = v.controls ~= nil, view = v.view } else nil
	end
	return scene
end

return Scene
