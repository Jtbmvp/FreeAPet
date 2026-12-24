--!strict
-- Presentation only: clone the existing PetBattles identity components.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Card = {}

function Card.new(stage: GuiObject, observable: any?, fetchThumbnail: any?): any
	local template = ReplicatedStorage:FindFirstChild("OwnerBillboard")
	local portrait = template and template:FindFirstChild("AvatarFrame")
	local picture = portrait and portrait:FindFirstChild("Avatar")
	local plate = template and template:FindFirstChild("Name")
	if not portrait or not portrait:IsA("Frame") or not picture or not picture:IsA("ImageLabel") or not plate or not plate:IsA("TextLabel") then
		warn("[PvpIntroCard] Identity template unavailable")
		return nil
	end
	local root = Instance.new("Frame")
	root.Name = "PvpIntroCard"
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.Active = false -- Existing intro owns mouse/touch/ButtonA skip.
	root.Size = UDim2.fromOffset(210, 114)
	root.ZIndex = 30
	root.Visible = false
	-- Both are placed by scale, so they keep the look of the board over a base.
	local face = portrait:Clone()
	face.BackgroundColor3 = Color3.fromRGB(24, 26, 36)
	face.BackgroundTransparency = 0.25 -- behind the initial, until the photo arrives
	face.ZIndex = 2
	face.Parent = root
	local avatar = face:FindFirstChild("Avatar") :: ImageLabel
	avatar.Image = ""
	avatar.ImageTransparency = 0
	avatar.ZIndex = 2
	local nameLabel = plate:Clone()
	nameLabel.Parent = root
	nameLabel.Text = ""
	nameLabel.RichText = false
	nameLabel.ZIndex = 3
	local fallback = nameLabel:Clone()
	fallback.Name = "PortraitFallback"
	fallback.AnchorPoint = Vector2.zero
	fallback.Position = UDim2.fromScale(0, 0)
	fallback.Size = UDim2.fromScale(1, 1)
	fallback.Parent = avatar
	root.Parent = stage
	local source = observable or require(script.Parent.Parent.Battle.PvpIntro)
	local fetch = fetchThumbnail or function(userId: number)
		return Players:GetUserThumbnailAsync(userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
	end
	local alive, generation = true, 0
	local sequenceId, side, userId, playerCard = nil, nil, nil, nil
	local worker: thread? = nil
	local disconnect: (() -> ())? = nil
	local destroying: RBXScriptConnection? = nil
	local function invalidate()
		generation += 1
		if worker then
			pcall(task.cancel, worker)
			worker = nil
		end
	end
	local function hide()
		invalidate()
		sequenceId, side, userId, playerCard = nil, nil, nil, nil
		root.Visible = false
		avatar.Image = ""
		avatar.ImageTransparency = 0
		nameLabel.Text = ""
		fallback.Text = ""
		fallback.Visible = true
	end
	local function render(state: any)
		if not alive then return end
		local card = state.card
		if not state.active or (state.phase ~= "trainer" and state.phase ~= "summon") or not card then
			hide()
			return
		end
		local same = root.Visible and sequenceId == state.sequenceId and side == card.side
			and userId == card.userId and playerCard == card.isPlayer
		if not same then
			invalidate()
			sequenceId, side, userId, playerCard = state.sequenceId, card.side, card.userId, card.isPlayer
			avatar.Image = ""
			avatar.ImageTransparency = 0
			fallback.Visible = true
		end
		local name = if card.displayName ~= "" then card.displayName else card.name
		nameLabel.Text = name or ""
		local nextChar = utf8.offset(nameLabel.Text, 2)
		fallback.Text = string.sub(nameLabel.Text, 1, if nextChar then nextChar - 1 else #nameLabel.Text)
		local foe = card.side == "foe"
		root.AnchorPoint = Vector2.new(if foe then 1 else 0, 1)
		root.Position = UDim2.new(if foe then 1 else 0, if foe then -16 else 16, 1, -20)
		root.Visible = true
		if same or not card.isPlayer or not card.thumbnail or not card.userId or card.userId <= 0 then return end
		local ticket, requestedId = generation, card.userId
		worker = task.defer(function()
			for attempt = 1, 3 do
				local ok, image, ready = pcall(fetch, requestedId)
				if not alive or ticket ~= generation or not root.Parent or not root.Visible then return end
				if ok and ready and type(image) == "string" and image ~= "" then
					avatar.Image = image
					-- IsLoaded notifications can lag or be absent for cached rbxthumb images.
					-- Keep the initial until the image has actually decoded; never block the intro.
					local deadline = os.clock() + 2.5
					while not avatar.IsLoaded and os.clock() < deadline do
						task.wait(0.1)
						if not alive or ticket ~= generation or not root.Parent or not root.Visible then return end
					end
					if avatar.IsLoaded then
						avatar.ImageTransparency = 0
						fallback.Visible = false
					end
					worker = nil
					return
				end
				if attempt < 3 then task.wait(attempt * 0.25) end
			end
			worker = nil
		end)
	end
	local function stop()
		if not alive then return end
		alive = false
		hide()
		if disconnect then disconnect(); disconnect = nil end
		if destroying then destroying:Disconnect(); destroying = nil end
	end
	destroying = root.Destroying:Connect(stop)
	disconnect = source.Observe(render) -- Includes the current state, without waiting for a photo.
	return {
		Root = root,
		Hide = function() if alive then hide() end end,
		Destroy = function() stop(); root:Destroy() end,
	}
end

return Card
