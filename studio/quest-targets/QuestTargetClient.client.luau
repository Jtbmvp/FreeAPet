--!nonstrict
-- StarterPlayerScripts.QuestTargetClient (2026-12-15): marks this player's quest pet (model attribute
-- QuestTarget == my UserId, see QuestTargetService) with a soft gold highlight and a thin light beam
-- rising from it, so it is easy to find a short walk from the NPC. Other players see a normal pet.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local me = Players.LocalPlayer.UserId
local GOLD = Color3.fromRGB(255, 214, 90)

local function unmark(model: Model)
	for _, name in { "QuestTargetGlow", "QuestTargetBeam", "QuestTargetA0", "QuestTargetA1" } do
		local x = model:FindFirstChild(name, true)
		if x then
			x:Destroy()
		end
	end
end

local function mark(model: Model)
	local root = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
	if not root or model:FindFirstChild("QuestTargetGlow") then
		return
	end
	local glow = Instance.new("Highlight")
	glow.Name = "QuestTargetGlow"
	glow.FillColor, glow.OutlineColor = GOLD, GOLD
	glow.FillTransparency, glow.OutlineTransparency = 0.85, 0.2
	glow.DepthMode = Enum.HighlightDepthMode.Occluded
	glow.Parent = model
	local a0 = Instance.new("Attachment")
	a0.Name = "QuestTargetA0"
	a0.Position = Vector3.new(0, model:GetExtentsSize().Y / 2, 0)
	a0.Parent = root
	local a1 = Instance.new("Attachment")
	a1.Name = "QuestTargetA1"
	a1.Position = a0.Position + Vector3.new(0, 26, 0)
	a1.Parent = root
	local beam = Instance.new("Beam")
	beam.Name = "QuestTargetBeam"
	beam.Attachment0, beam.Attachment1 = a0, a1
	beam.Color = ColorSequence.new(GOLD)
	beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	beam.Width0, beam.Width1 = 0.9, 0.3
	beam.LightEmission, beam.LightInfluence = 1, 0
	beam.FaceCamera = true
	beam.Parent = root
end

local function check(model: Instance)
	if not model:IsA("Model") then
		return
	end
	if model:GetAttribute("QuestTarget") == me and model:GetAttribute("State") ~= "Battling" then
		mark(model)
	else
		unmark(model)
	end
end

local function watch(model: Instance)
	if model:IsA("Model") then
		check(model)
		model:GetAttributeChangedSignal("QuestTarget"):Connect(function()
			check(model)
		end)
		model:GetAttributeChangedSignal("State"):Connect(function()
			check(model)
		end)
	end
end

local animals = Workspace:WaitForChild("Animals")
animals.ChildAdded:Connect(watch)
for _, model in animals:GetChildren() do
	watch(model)
end
