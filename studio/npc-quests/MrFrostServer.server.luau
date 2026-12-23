--!nonstrict
-- ServerScriptService.MrFrostServer (2026-12-18): Mr. Frost, the snow biome villain in the igloo
-- (Map.Interiors.IglooInterior.QuestNpc, built by BuildMrFrost). No quest, no reward, no boss fight:
-- this only adds the "Talk" prompt (the menacing dialogue is client-side, MrFrostClient).
-- (2026-12-22, B3) His idle (sway, breath, head tilt, claw) moved unchanged to MrFrostClient, like the other
-- villains. The server must never write HumanoidRootPart, HeadRoot or ClawRoot: it fought the client's look-at.
local Workspace = game:GetService("Workspace")

local room = Workspace:WaitForChild("Map"):WaitForChild("Interiors"):WaitForChild("IglooInterior")
local model = room:WaitForChild("QuestNpc")
local root = model:WaitForChild("HumanoidRootPart") :: BasePart

local prompt = root:FindFirstChild("TalkPrompt") :: ProximityPrompt?
if not prompt then
	local p = Instance.new("ProximityPrompt")
	p.Name = "TalkPrompt"
	p.ActionText = "Talk"
	p.ObjectText = "Mr. Frost"
	p.KeyboardKeyCode = Enum.KeyCode.E
	p.HoldDuration = 0
	p.MaxActivationDistance = 10
	p.RequiresLineOfSight = false
	p.UIOffset = Vector2.new(0, 60)
	p.Parent = root
end
