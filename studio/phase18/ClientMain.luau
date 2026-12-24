--!nonstrict
-- CLIENT. Plays server pages in the existing CinematicDialogue, runs the tracker, shows only the quest
-- objects this player needs, and drives restock signs. It decides nothing.
-- start(presentation?): the shop scene, ShopScene.new(). presentation.open(view, request, from, model),
--   presentation.close(reason); optional intro(model, merchantId), event(kind, body), restocked(view).
--   view.products is in PHYSICAL order: move the camera from 1 to #products, to products[i].display.
--   request(action, body) -> result, for "ShopView", "Buy" and "Close".
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Displays = require(script.Parent.ShopDisplays)
local SoundCue = require(script.Parent.SoundCue)
local ShopLock = require(script.Parent.ShopLock)
local QuestCard = require(script.Parent.QuestCard)
local Gestures = require(script.Parent.NpcGestures)
local Client = {}
-- Everything the client side needs, for whoever installs it.
Client.MODULES = { "ClientMain", "QuestTracker", "ShopDisplays", "MerchantRegistry", "ShopScene", "ShopCamera", "ShopControls", "ShopLock", "MerchantPoses", "SoundCue", "QuestCard", "QuestGuide", "NpcGestures" }

function Client.countdown(seconds: number): string
	local s = math.max(0, math.ceil(seconds))
	return string.format("%02d:%02d:%02d", s // 3600, s % 3600 // 60, s % 60)
end

function Client.start(presentation: any?): any
	local Cinematic = require(ReplicatedStorage:WaitForChild("CinematicDialogue"))
	local folder = ReplicatedStorage:WaitForChild("Phase18")
	local request, push = folder:WaitForChild("Request"), folder:WaitForChild("Push")
	local dialogue, sessionId, shopId, running = nil, nil, nil, true
	local known: { any }? = nil -- the last tracker list, to hear what is new
	local tracker = require(script.Parent.QuestTracker).new(function() return dialogue ~= nil or shopId ~= nil end)

	local function ask(action: string, body: any): any
		local ok, result = pcall(request.InvokeServer, request, action, body)
		return if ok and type(result) == "table" then result else { ok = false, code = "Error" }
	end
	local function arranged(view: any): any
		local out, problems = Displays.arrange(view, Displays.find(view.merchantId, view.biome))
		for _, text in problems do warn(`[Phase18] {view.merchantId} shop: {text}`) end
		return out
	end
	local function shopAsk(action: string, body: any): any
		local result = ask(action, body)
		if result.view then result.view = arranged(result.view) end
		return result
	end
	local showAll: (() -> ())? = nil -- puts back what the conversation took out of sight
	local function endDialogue()
		if showAll then showAll() end
		showAll = nil
		local d = dialogue
		dialogue, sessionId = nil, nil
		if d then d:close() end
		tracker.update()
	end
	local function converse(page: any, model: Model)
		endDialogue()
		sessionId = page.sessionId
		local own = if page.merchant and presentation and presentation.intro then presentation.intro(model, page.merchant) else nil
		if sessionId ~= page.sessionId then return end -- closed during the introduction, which already put the view back
		local d = Cinematic.open({ subject = model, focus = model:FindFirstChild("Head") })
		if own and d.saved then d.saved.cf, d.saved.fov, d.saved.type = own.cf, own.fov, own.type end
		dialogue = d
		showAll = ShopLock.clearView()
		tracker.update()
		local before: string? = nil
		while page.options do
			if not page.merchant then Gestures.play(model, page.npc, Gestures.of(page.node, before)) end
			before = page.node
			local labels = {}
			for _, o in page.options do table.insert(labels, o.label) end
			local pick = d:ask(page.text, labels)
			if dialogue ~= d then return end -- the server closed it, or another one opened
			if not pick then
				ask("Close", { sessionId = page.sessionId })
				break
			end
			page = ask("Choose", { sessionId = page.sessionId, option = page.options[pick].id })
			if dialogue ~= d then return end
		end
		if page.shop and presentation then
			shopId = page.shop.sessionId
			-- Straight from the dialogue's view to the shelves: finish its way back at once, in this same frame.
			local camera = Workspace.CurrentCamera
			local from, back = { cf = camera.CFrame, fov = camera.FieldOfView }, d.saved
			endDialogue()
			if d.finish and back then
				d.finish()
				camera.CFrame, camera.FieldOfView = back.cf, back.fov
			end
			presentation.open(arranged(page.shop), shopAsk, from, model)
			return
		end
		endDialogue()
	end

	-- A prompt is shown only for the object that is next. The server checks again anyway.
	local wanted: { [string]: string } = {} -- object -> prompt text
	local taken: { [string]: boolean } = {} -- objects this player picked up
	local function dress(part: Instance)
		local p = part:FindFirstChild("Phase18Point")
		local key = `{part:GetAttribute("QuestId")}.{part:GetAttribute("PointId")}`
		local action, holder = wanted[key], part.Parent
		if holder and holder:GetAttribute("Phase18Prop") then
			for _, item in holder:GetDescendants() do
				if item:IsA("BasePart") then
					local stays = item.Parent.Name == "Plinth" -- the pedestal a taken object stood on
					item.LocalTransparencyModifier = if taken[key] and not stays then 1 else 0
				end
			end
		end
		if p then
			p.ActionText, p.Enabled = action or p.ActionText, action ~= nil
		end
	end
	local function dressAll() for _, part in CollectionService:GetTagged("Phase18QuestPoint") do dress(part) end end

	local connections = {
		push.OnClientEvent:Connect(function(kind, body)
			if kind == "Page" then
				converse(body.page, body.model)
			elseif kind == "Closed" then
				if body.sessionId == sessionId and body.reason ~= "Replaced" then
					if not dialogue and presentation then presentation.close(body.reason) end -- during the introduction
					endDialogue()
				elseif body.sessionId == shopId then
					shopId = nil
					tracker.update()
					if presentation then presentation.close(body.reason) end
				end
			elseif kind == "Tracker" then
				local news = SoundCue.questNews(known, body.quests)
				if news then SoundCue.play("quest." .. news) end
				known = body.quests
				tracker.set(body.quests)
				wanted, taken = body.targets, body.taken or {}
				dressAll()
			elseif kind == "Card" then
				QuestCard.show(body)
			elseif (kind == "Purchased" or kind == "PurchaseSaved") and presentation and presentation.event then
				presentation.event(kind, body)
			end
		end),
		CollectionService:GetInstanceAddedSignal("Phase18QuestPoint"):Connect(function(part)
			part:WaitForChild("Phase18Point", 10)
			dress(part)
		end),
		folder:GetAttributeChangedSignal("NextRestockAt"):Connect(function()
			if shopId and presentation and presentation.restocked then
				local fresh = shopAsk("ShopView", { sessionId = shopId })
				if fresh.ok then presentation.restocked(fresh.view) end
			end
		end),
	}
	dressAll()
	local guide = require(script.Parent.QuestGuide).new(function() return wanted end, function() return dialogue ~= nil or shopId ~= nil end)
	-- A quest opponent waits for one player. Everybody else's is taken out of this client's world.
	local me, animals = game:GetService("Players").LocalPlayer.UserId, Workspace:FindFirstChild("Animals")
	local function others(model: Instance)
		local owner = model:GetAttribute("QuestTarget")
		if owner and owner ~= me and model:GetAttribute("State") == "Quest" then model.Parent = nil end
	end
	if animals then
		table.insert(connections, animals.ChildAdded:Connect(function(model) task.defer(others, model) end))
		for _, model in animals:GetChildren() do others(model) end
	end
	-- Restock signs: any TextLabel tagged Phase18Restock (Claude 1's RestockSign).
	task.spawn(function()
		while running do
			local text = Client.countdown((folder:GetAttribute("NextRestockAt") or 0) - Workspace:GetServerTimeNow())
			for _, sign in CollectionService:GetTagged("Phase18Restock") do
				if sign:IsA("TextLabel") then sign.Text = text end
			end
			task.wait(1)
		end
	end)
	local first = ask("Tracker", {})
	if first.ok then
		known = first.quests
		tracker.set(first.quests)
		wanted, taken = first.targets, first.taken or {}
		dressAll()
	end

	local function stop()
		if not running then return end
		running = false
		for _, c in connections do c:Disconnect() end
		sessionId = nil
		if presentation and presentation.close then presentation.close("Stopped") end
		endDialogue()
		guide.stop()
		QuestCard.hide()
		Gestures.stop()
		tracker.destroy()
	end
	-- Switched off on the server: its last messages may not arrive, so nobody may be left inside a shop.
	table.insert(connections, folder.AncestryChanged:Connect(function()
		if not folder:IsDescendantOf(game) then stop() end
	end))
	if not folder:IsDescendantOf(game) then stop() end
	return { tracker = tracker, stop = stop }
end

return Client
