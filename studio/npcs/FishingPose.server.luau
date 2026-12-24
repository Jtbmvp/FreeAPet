--!strict
-- Workspace.Gui.FishingPose (Script): forest lake fisher NPC (R6).
-- Poses the arms, welds a toy fishing rod to the right hand, draws a line to a
-- bobber on the lake and loops a subtle cast/bob. No uploaded animation needed.

local TweenService = game:GetService("TweenService")

local npc = script.Parent :: Model
local torso = npc:WaitForChild("Torso") :: BasePart
local rightArm = npc:WaitForChild("Right Arm") :: BasePart
local hrp = npc:WaitForChild("HumanoidRootPart") :: BasePart
local rShoulder = torso:WaitForChild("Right Shoulder") :: Motor6D
local lShoulder = torso:WaitForChild("Left Shoulder") :: Motor6D

local WATER_Y = 20.73 -- LakeWater top surface
hrp.Anchored = true

local rBase, lBase = rShoulder.C0, lShoulder.C0
local R_UP, L_UP = 1.05, 0.9
local rPose = rBase * CFrame.Angles(0, 0, R_UP)
local lPose = lBase * CFrame.Angles(0, 0.35, -L_UP)
rShoulder.C0 = rPose
lShoulder.C0 = lPose

-- Sitting on the FishingSeat log (2026-12-13): legs forward. The head look-at is client-side
-- (FishermanClient rotates the Neck locally), so the server never touches the Neck.
local SIT = math.rad(86)
local rHip = torso:WaitForChild("Right Hip") :: Motor6D
local lHip = torso:WaitForChild("Left Hip") :: Motor6D
rHip.C0 = rHip.C0 * CFrame.Angles(0, 0, SIT)
lHip.C0 = lHip.C0 * CFrame.Angles(0, 0, -SIT)

-- right arm world CFrame from the pose (joints may not be solved yet)
local armCF = torso.CFrame * rPose * rShoulder.C1:Inverse()
local hand = armCF * CFrame.new(0, -1.05, 0)

local old = npc:FindFirstChild("FishingRod")
if old then old:Destroy() end
local rod = Instance.new("Model")
rod.Name = "FishingRod"

local function part(name: string, size: Vector3, cf: CFrame, color: Color3, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Shape = shape or Enum.PartType.Block
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.Massless = true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Studs, Enum.SurfaceType.Inlet
	p.Parent = rod
	return p
end

local look = hrp.CFrame.LookVector
local dir = (look * math.cos(math.rad(35)) + Vector3.yAxis * math.sin(math.rad(35))).Unit
local LEN = 7
local poleCF = CFrame.lookAt(hand.Position + dir * (LEN / 2 - 0.6), hand.Position + dir * LEN)
local pole = part("Pole", Vector3.new(0.22, 0.22, LEN), poleCF, Color3.fromRGB(124, 82, 46))
local grip = part("Grip", Vector3.new(0.34, 0.34, 1.2), poleCF * CFrame.new(0, 0, LEN / 2 - 0.9), Color3.fromRGB(40, 40, 40))
local reel = part("Reel", Vector3.new(0.3, 0.6, 0.6), poleCF * CFrame.new(0, -0.3, LEN / 2 - 1.8) * CFrame.Angles(0, 0, 0), Color3.fromRGB(200, 200, 205), Enum.PartType.Cylinder)
for _, p in { pole, grip, reel } do
	local w = Instance.new("Weld")
	w.Part0, w.Part1 = rightArm, p
	w.C0 = armCF:Inverse() * p.CFrame
	w.Parent = p
end
local tip = Instance.new("Attachment")
tip.Name = "Tip"
tip.Position = Vector3.new(0, 0, -LEN / 2)
tip.Parent = pole

local tipPos = (poleCF * CFrame.new(0, 0, -LEN / 2)).Position
local bobberPos = Vector3.new(tipPos.X, WATER_Y + 0.15, tipPos.Z) + look * 2.5
local bobber = part("Bobber", Vector3.new(0.6, 0.6, 0.6), CFrame.new(bobberPos), Color3.fromRGB(235, 50, 50), Enum.PartType.Ball)
bobber.Anchored = true
local cap = part("BobberCap", Vector3.new(0.62, 0.3, 0.62), CFrame.new(bobberPos + Vector3.new(0, 0.18, 0)), Color3.new(1, 1, 1), Enum.PartType.Cylinder)
cap.CFrame = CFrame.new(cap.Position) * CFrame.Angles(0, 0, math.pi / 2)
cap.Anchored = true
local bAtt = Instance.new("Attachment")
bAtt.Position = Vector3.new(0, 0.3, 0)
bAtt.Parent = bobber

local line = Instance.new("Beam")
line.Name = "Line"
line.Attachment0, line.Attachment1 = tip, bAtt
line.Width0, line.Width1 = 0.05, 0.05
line.Color = ColorSequence.new(Color3.fromRGB(245, 245, 245))
line.LightInfluence = 1
line.FaceCamera = true
line.Segments = 8
line.CurveSize0 = -1.5
line.Parent = pole
rod.Parent = npc

-- loop: gentle bob of arms + bobber, occasional little tug
local slow = TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
local quick = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local bobDown = { bobber.Position - Vector3.new(0, 0.18, 0), cap.Position - Vector3.new(0, 0.18, 0) }
local bobUp = { bobber.Position, cap.Position }

local function arms(info: TweenInfo, dr: number)
	TweenService:Create(rShoulder, info, { C0 = rBase * CFrame.Angles(0, 0, R_UP + dr) }):Play()
	TweenService:Create(lShoulder, info, { C0 = lBase * CFrame.Angles(0, 0.35, -(L_UP + dr)) }):Play()
end
local function bob(info: TweenInfo, down: boolean)
	local t = if down then bobDown else bobUp
	TweenService:Create(bobber, info, { Position = t[1] }):Play()
	TweenService:Create(cap, info, { Position = t[2] }):Play()
end

local n = 0
while npc.Parent do
	n += 1
	if n % 4 == 0 then
		-- tug: bobber dips, arms jerk up then settle
		bob(quick, true)
		arms(quick, 0.18)
		task.wait(0.35)
		arms(slow, 0)
		bob(slow, false)
		task.wait(1.6)
	else
		arms(slow, 0.06)
		bob(slow, true)
		task.wait(1.6)
		arms(slow, 0)
		bob(slow, false)
		task.wait(1.6)
	end
end
