--!nonstrict
-- Where the quest objects stand: Claude 1's final models from ReplicatedStorage.Assets.QuestProps.
-- A part in the world tagged Phase18QuestPoint with the same QuestId and PointId always wins: then nothing
-- is placed for it. Nothing is created unless Runtime runs with the quests flag. Positions were checked
-- for flat ground, free space and a walkable path from the NPC (2026-12-22).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Placements = { FOLDER = "Phase18QuestProps" }

-- position = ground; look = where the object faces
Placements.at = {
	["MissingCatch.SpiritWolfThief"] = { position = Vector3.new(1250, 20, 3560), look = Vector3.new(0, 0, 1) }, -- north shore of the lake
	["LastDrop.AbandonedCloth"] = { position = Vector3.new(1338, -15, 4475), look = Vector3.new(-1, 0, 0) }, -- in sight of the Thirsty Man
	["LastDrop.Footprints"] = { position = Vector3.new(1310, -15, 4470), look = Vector3.new(-1, 0, 0) }, -- pointing at the canteen
	["LastDrop.Canteen"] = { position = Vector3.new(1284, -15, 4470), look = Vector3.new(0, 0, 1) },
	["LastDrop.CanteenThief"] = { position = Vector3.new(1282, -15, 4490), look = Vector3.new(0, 0, -1) }, -- 20 studs from the canteen
	["FrozenTrial.FrozenTrial"] = { position = Vector3.new(660, 45, 4450), look = Vector3.new(0, 0, -1) }, -- south shore of the frozen lake
	["RoyalRelic.Relic"] = { position = Vector3.new(-200, 72.5, 3452), look = Vector3.new(0, 0, 1) }, -- inside the collapsed chapel
	["RoyalRelic.RelicGuardian"] = { position = Vector3.new(-196, 70, 3500), look = Vector3.new(0, 0, -1) }, -- outside the chapel, where a battle with three big pets fits from every side
}

-- Models per object. The fights have none: their opponent is the battle's job.
local LOOKS: any = {
	AbandonedCloth = { "Quest_AbandonedCloth" }, Canteen = { "Quest_WaterCanteen" }, Relic = { "Quest_RoyalRelic" },
	Footprints = { "Quest_FootprintLeft", "Quest_FootprintRight" },
}
local STEPS, STRIDE, FEET = 7, 1.9, 0.55 -- the trail: number of prints, studs between them, distance from the middle line

-- Lowest visible point under the model's pivot (0 for models that pivot on the ground).
local function depth(model: Model): number
	local pivot, low = model:GetPivot(), 0
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			local c, s = pivot:ToObjectSpace(p.CFrame), p.Size
			low = math.min(low, c.Y - (math.abs(c.XVector.Y) * s.X + math.abs(c.YVector.Y) * s.Y + math.abs(c.ZVector.Y) * s.Z) / 2)
		end
	end
	return low
end

-- points = QuestObjectives.allPoints(). Returns the folder; Runtime destroys it on stop.
function Placements.build(points: { any }): Folder
	local present = {}
	for _, part in CollectionService:GetTagged("Phase18QuestPoint") do
		if part:IsDescendantOf(Workspace) then present[`{part:GetAttribute("QuestId")}.{part:GetAttribute("PointId")}`] = true end
	end
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local library = assets and assets:FindFirstChild("QuestProps")
	local folder = Instance.new("Folder")
	folder.Name = Placements.FOLDER
	for _, p in points do
		local key = p.questId .. "." .. p.pointId
		local spot = Placements.at[key]
		if present[key] or not spot then continue end
		local ground = CFrame.lookAlong(spot.position, spot.look)
		local holder = Instance.new("Model") -- arrives whole on a streaming client
		holder.Name, holder.ModelStreamingMode = p.pointId, Enum.ModelStreamingMode.Atomic
		local at = ground * CFrame.new(0, 1.5, 0)
		local function add(name: string, cf: CFrame)
			local source = library and library:FindFirstChild(name)
			if not source then
				warn("[Phase18] missing quest prop " .. name) -- the prompt still works
				return
			end
			local model = source:Clone()
			model:PivotTo(cf * CFrame.new(0, -depth(source), 0))
			model.Parent = holder
			local prompt = model:FindFirstChild("Prompt", true)
			if prompt and prompt:IsA("Attachment") then at = prompt.WorldCFrame end
		end
		local look = LOOKS[p.pointId]
		if look and #look == 1 then
			add(look[1], ground)
		elseif look then
			for i = 1, STEPS do
				local left = i % 2 == 1
				add(look[if left then 1 else 2], ground * CFrame.new(if left then -FEET else FEET, 0, ((STEPS + 1) / 2 - i) * STRIDE))
			end
		end
		local root = Instance.new("Part") -- holds the prompt; every distance check uses it
		root.Name, root.Size, root.CFrame, root.Transparency = "Point", Vector3.one, at, 1
		root.Anchored, root.CanCollide, root.CanTouch, root.CanQuery = true, false, false, false
		root:SetAttribute("QuestId", p.questId)
		root:SetAttribute("PointId", p.pointId)
		root.Parent = holder
		holder.PrimaryPart = root
		holder:SetAttribute("Phase18Prop", true)
		CollectionService:AddTag(root, "Phase18QuestPoint")
		holder.Parent = folder
	end
	folder.Parent = Workspace
	return folder
end

return Placements
