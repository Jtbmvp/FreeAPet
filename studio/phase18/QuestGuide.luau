--!nonstrict
-- CLIENT. A soft light-blue glow on the quest object the player needs next, only from close by: it helps to spot the
-- object, not to skip the search. Opponents already get their glow from QuestTargetClient, and the way back to the
-- NPC its marker from NpcQuestClient; nothing here repeats them.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Guide = { NEAR = 45 }

-- The closest wanted object with something to see. wanted: object key -> prompt text.
function Guide.pick(parts: { Instance }, wanted: { [string]: string }, from: Vector3): Model?
	local best, distance = nil, Guide.NEAR
	for _, part in parts do
		local holder = part.Parent
		if part:IsA("BasePart") and holder and wanted[`{part:GetAttribute("QuestId")}.{part:GetAttribute("PointId")}`] and #holder:GetChildren() > 1 then
			local d = (part.Position - from).Magnitude
			if d < distance then best, distance = holder, d end
		end
	end
	return best
end

-- wanted(): what this player may use now. busy(): a dialogue or shop scene is open.
function Guide.new(wanted: () -> { [string]: string }, busy: () -> boolean): any
	local player = Players.LocalPlayer
	local glow = Instance.new("Highlight")
	glow.Name, glow.Enabled = "Phase18QuestGlow", false
	glow.FillColor, glow.OutlineColor = Color3.fromHex("38DCFF"), Color3.new(1, 1, 1) -- gold is lost on sand
	glow.FillTransparency, glow.OutlineTransparency, glow.DepthMode = 0.65, 0, Enum.HighlightDepthMode.Occluded
	glow.Parent = player:WaitForChild("PlayerGui")
	local running = true
	task.spawn(function()
		while running do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			local holder = if root and not busy() and player:GetAttribute("InBattle") ~= true
				then Guide.pick(CollectionService:GetTagged("Phase18QuestPoint"), wanted(), root.Position) else nil
			glow.Adornee, glow.Enabled = holder, holder ~= nil
			task.wait(0.25)
		end
	end)
	return { glow = glow, stop = function()
		running = false
		glow:Destroy()
	end }
end

return Guide
