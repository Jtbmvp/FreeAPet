-- ReplicatedFirst.PetBattlesLoading (LocalScript)
-- Pet Battles loading screen: shows on join, waits for game:IsLoaded() + key assets + the character
-- (with a max timeout so it never blocks), then fades/zooms out into the game.
-- While it is up, LocalPlayer attribute "LoadingScreen" = true: the daily and tutorial popups wait for it.
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local IMG = {
	logo = "rbxassetid://129204083382178",
	capsule = "rbxassetid://105302519233527",
	stud = "rbxassetid://102359023454172",
}
local MIN_TIME, MAX_TIME = 3.2, 18
local NAVY = Color3.fromRGB(20, 24, 54)
local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold)
local BIOMES = { -- Forest, Desert, Ice, Forgotten Kingdom
	Color3.fromRGB(64, 178, 92), Color3.fromRGB(238, 170, 70), Color3.fromRGB(80, 178, 236), Color3.fromRGB(132, 92, 226),
}
local TIPS = {
	"Talk to NPCs to unlock new capsules!",
	"Each biome hides a Legendary pet... keep exploring!",
	"Rarer capsules catch stronger pets.",
	"Win battles to level up your team!",
	"Claim your Daily Reward every day for bonus loot.",
	"Villains guard the interiors. Beat them for special capsules!",
	"Explore the Forest, Desert, Ice and the Forgotten Kingdom!",
}
local STATUS = { "Loading the world...", "Waking up the pets...", "Polishing capsules...", "Almost there!" }

local player = Players.LocalPlayer
player:SetAttribute("LoadingScreen", true)
local t0 = os.clock()

local function new(class: string, props: { [string]: any }, children: { Instance }?): any
	local o = Instance.new(class)
	for k, v in props do
		if k ~= "Parent" then
			(o :: any)[k] = v
		end
	end
	for _, c in children or {} do
		c.Parent = o
	end
	if props.Parent then
		o.Parent = props.Parent
	end
	return o
end
local function corner(r: UDim?) return new("UICorner", { CornerRadius = r or UDim.new(1, 0) }) end
local function stroke(th: number, col: Color3?) return new("UIStroke", { Thickness = th, Color = col or NAVY, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) end
local function label(props: { [string]: any }, maxSize: number)
	props.BackgroundTransparency = 1; props.FontFace = FONT; props.TextScaled = true
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	return new("TextLabel", props, {
		new("UITextSizeConstraint", { MaxTextSize = maxSize, MinTextSize = 10 }),
		new("UIStroke", { Thickness = 2.5, Color = NAVY, LineJoinMode = Enum.LineJoinMode.Round }),
	})
end

-- ---------- build ----------
local gui = new("ScreenGui", {
	Name = "PetBattlesLoading", IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.None,
	DisplayOrder = 1000, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
local root = new("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = NAVY, BorderSizePixel = 0, Parent = gui })
local rootScale = new("UIScale", { Parent = root })
local bg = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = BIOMES[1], BorderSizePixel = 0, ZIndex = 0, Parent = root }, {
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(120, 120, 150)) }),
})

local TILE = 64
local studs = new("ImageLabel", {
	BackgroundTransparency = 1, Image = IMG.stud, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(TILE, TILE),
	Size = UDim2.new(1, TILE * 2, 1, TILE * 2), ImageTransparency = 0.4, ZIndex = 1, Parent = root,
})
-- rotating light rays behind the logo
local rays = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromScale(2.2, 2.2),
	SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, ZIndex = 2, Parent = root })
for i = 1, 12 do
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.09, 1),
		Rotation = i * 15, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.9, BorderSizePixel = 0, ZIndex = 2, Parent = rays }, {
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 0), NumberSequenceKeypoint.new(0.5, 1), NumberSequenceKeypoint.new(0.7, 0), NumberSequenceKeypoint.new(1, 1) }) }),
	})
end
new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = NAVY, BorderSizePixel = 0, ZIndex = 3, Parent = root }, {
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55),
		NumberSequenceKeypoint.new(0.3, 1), NumberSequenceKeypoint.new(0.62, 1), NumberSequenceKeypoint.new(1, 0.35) }) }),
})

-- floating capsules and paws (parallax: far = small, slow, faint)
local floaters = {}
local function paw(parent: Instance, z: number): Frame
	local f = new("Frame", { BackgroundTransparency = 1, ZIndex = z, Parent = parent })
	new("UIAspectRatioConstraint", { Parent = f })
	local function dot(x, y, w, h)
		new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(w, h),
			BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = z, Parent = f }, { corner() })
	end
	dot(0.5, 0.66, 0.5, 0.42); dot(0.16, 0.38, 0.2, 0.25); dot(0.38, 0.17, 0.2, 0.25); dot(0.62, 0.17, 0.2, 0.25); dot(0.84, 0.38, 0.2, 0.25)
	return f
end
local rng = Random.new()
local function spawnFloater(i: number, initial: boolean)
	local depth = rng:NextNumber(0.35, 1)
	local isPaw = i % 3 == 0
	local inst
	if isPaw then
		inst = paw(root, 4)
		for _, d in inst:GetChildren() do
			if d:IsA("Frame") then d.BackgroundTransparency = 0.55 + 0.3 * (1 - depth) end
		end
	else
		inst = new("ImageLabel", { BackgroundTransparency = 1, Image = IMG.capsule, ZIndex = 4, ImageTransparency = 0.45 * (1 - depth), Parent = root })
		new("UIAspectRatioConstraint", { Parent = inst })
	end
	local s = (isPaw and 0.07 or 0.15) * depth
	inst.AnchorPoint = Vector2.new(0.5, 0.5)
	inst.Size = UDim2.fromScale(s, s)
	inst.SizeConstraint = Enum.SizeConstraint.RelativeYY
	floaters[i] = { inst = inst, x = rng:NextNumber(0.04, 0.96), y = initial and rng:NextNumber(0.1, 1.1) or 1.15,
		speed = 0.035 + 0.06 * depth, phase = rng:NextNumber(0, 6.28), spin = rng:NextNumber(-20, 20), rot = rng:NextNumber(-25, 25) }
end
for i = 1, 11 do spawnFloater(i, true) end

-- logo
local logoHolder = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromScale(0.62, 0.62),
	BackgroundTransparency = 1, ZIndex = 6, Parent = root }, {
	new("UIAspectRatioConstraint", { AspectRatio = 2 }), new("UISizeConstraint", { MaxSize = Vector2.new(860, 430) }),
})
local logo = new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1, Image = IMG.logo, ZIndex = 6, Parent = logoHolder })
local logoScale = new("UIScale", { Scale = 0, Parent = logo })

-- progress bar (stud style) + % + status + tips
local panel = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.74), Size = UDim2.new(0.5, 0, 0.17, 0),
	BackgroundTransparency = 1, ZIndex = 7, Parent = root }, {
	new("UISizeConstraint", { MinSize = Vector2.new(260, 90), MaxSize = Vector2.new(600, 150) }),
})
local status = label({ Position = UDim2.fromScale(0, 0), Size = UDim2.fromScale(1, 0.22), Text = STATUS[1], ZIndex = 8, Parent = panel }, 22)
local bar = new("Frame", { Position = UDim2.fromScale(0, 0.27), Size = UDim2.fromScale(1, 0.32), BackgroundColor3 = NAVY, ZIndex = 8, Parent = panel },
	{ corner(), stroke(3, Color3.new(1, 1, 1)) })
local fillClip = new("Frame", { Position = UDim2.new(0, 4, 0, 4), Size = UDim2.new(1, -8, 1, -8), BackgroundTransparency = 1, ZIndex = 9, Parent = bar })
local fill = new("Frame", { Size = UDim2.fromScale(0.02, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 9, Parent = fillClip }, {
	corner(),
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 233, 92), Color3.fromRGB(255, 138, 18)) }),
})
new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = IMG.stud, ScaleType = Enum.ScaleType.Tile,
	TileSize = UDim2.fromOffset(22, 22), ImageColor3 = Color3.fromRGB(255, 200, 80), ZIndex = 10, Parent = fill }, { corner() })
new("Frame", { Position = UDim2.fromScale(0.03, 0.1), Size = UDim2.fromScale(0.94, 0.32), BackgroundColor3 = Color3.new(1, 1, 1),
	BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 11, Parent = fill }, { corner() })
local pct = label({ Position = UDim2.fromScale(0, 0), Size = UDim2.fromScale(1, 1), Text = "0%", ZIndex = 12, Parent = bar }, 26)
local tip = label({ Position = UDim2.fromScale(-0.2, 0.66), Size = UDim2.fromScale(1.4, 0.24), Text = "TIP: " .. TIPS[1], ZIndex = 8,
	TextColor3 = Color3.fromRGB(255, 240, 170), Parent = panel }, 22)

gui.Parent = player:WaitForChild("PlayerGui")
-- fetch our own sprites first (behind the default screen) so the logo never pops in blank; capped at 5 s
local spritesReady = false
task.spawn(function()
	pcall(ContentProvider.PreloadAsync, ContentProvider, { logo, studs, floaters[1].inst })
	spritesReady = true
end)
local w0 = os.clock()
while not spritesReady and os.clock() - w0 < 5 do
	task.wait()
end
t0 = os.clock()
ReplicatedFirst:RemoveDefaultLoadingScreen()

-- ---------- animation ----------
TweenService:Create(logoScale, TweenInfo.new(0.9, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
local shown = 0
local conn = RunService.RenderStepped:Connect(function(dt)
	local t = os.clock() - t0
	studs.Position = UDim2.fromOffset(-((t * 22) % TILE), -((t * 14) % TILE))
	rays.Rotation = t * 6
	logo.Position = UDim2.new(0.5, 0, 0.5, math.sin(t * 2.2) * 6)
	logo.Rotation = math.sin(t * 1.3) * 1.5
	for i, f in floaters do
		f.y -= f.speed * dt
		if f.y < -0.15 then
			f.inst:Destroy(); spawnFloater(i, false)
		else
			f.inst.Position = UDim2.fromScale(f.x + math.sin(t * 0.8 + f.phase) * 0.015, f.y)
			f.inst.Rotation = f.rot + math.sin(t + f.phase) * f.spin
		end
	end
end)
task.spawn(function() -- biome tint cycle
	local i = 1
	while gui.Parent do
		task.wait(3)
		i = i % #BIOMES + 1
		TweenService:Create(bg, TweenInfo.new(1.6, Enum.EasingStyle.Sine), { BackgroundColor3 = BIOMES[i] }):Play()
	end
end)
task.spawn(function() -- rotating tips
	local i = 1
	while gui.Parent do
		task.wait(3.4)
		i = i % #TIPS + 1
		TweenService:Create(tip, TweenInfo.new(0.25), { TextTransparency = 1 }):Play()
		task.wait(0.25)
		tip.Text = "TIP: " .. TIPS[i]
		TweenService:Create(tip, TweenInfo.new(0.25), { TextTransparency = 0 }):Play()
	end
end)

-- ---------- loading ----------
local loaded, preloadFrac, charReady = 0, 0, 0
task.spawn(function()
	if not game:IsLoaded() then game.Loaded:Wait() end
	loaded = 1
	local list: { any } = { IMG.logo, IMG.capsule, IMG.stud }
	local rs = game:GetService("ReplicatedStorage")
	local assets = rs:FindFirstChild("Assets")
	local caps = assets and assets:FindFirstChild("Capsules")
	if caps then table.insert(list, caps) end
	local pg = player:FindFirstChild("PlayerGui")
	if pg then
		for _, g in pg:GetChildren() do
			if g ~= gui then table.insert(list, g) end
		end
	end
	local n, done = #list, 0
	local ok, err = pcall(ContentProvider.PreloadAsync, ContentProvider, list, function()
		done += 1
		preloadFrac = math.min(1, done / math.max(n, 1))
	end)
	if not ok then warn("[PetBattlesLoading] preload:", err) end
	preloadFrac = 1
end)
task.spawn(function()
	local deadline = os.clock() + 12
	while not player.Character and os.clock() < deadline do task.wait(0.1) end
	charReady = 1
end)

while true do
	local t = os.clock() - t0
	local target = 0.2 * loaded + 0.55 * preloadFrac + 0.25 * charReady
	target = math.max(target, math.min(0.9, t / MAX_TIME)) -- never looks stuck
	local ready = loaded == 1 and preloadFrac >= 1 and charReady == 1 and t >= MIN_TIME
	if ready or t >= MAX_TIME then break end
	shown += (math.min(target, 0.97) - shown) * 0.12
	pct.Text = math.floor(shown * 100) .. "%"
	fill.Size = UDim2.fromScale(math.max(0.04, shown), 1)
	status.Text = STATUS[math.clamp(math.floor(shown * #STATUS) + 1, 1, #STATUS)]
	task.wait()
end
TweenService:Create(fill, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(1, 1) }):Play()
status.Text = "Let's go!"
local s0 = shown
for a = 0, 1, 0.1 do
	pct.Text = math.floor((s0 + (1 - s0) * a) * 100) .. "%"
	task.wait(0.035)
end
pct.Text = "100%"
task.wait(0.3)

-- ---------- exit ----------
player:SetAttribute("LoadingScreen", nil)
TweenService:Create(logoScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.12 }):Play()
task.wait(0.2)
local fade = TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
TweenService:Create(root, fade, { GroupTransparency = 1 }):Play()
TweenService:Create(rootScale, fade, { Scale = 1.12 }):Play()
task.wait(0.75)
conn:Disconnect()
gui:Destroy()
