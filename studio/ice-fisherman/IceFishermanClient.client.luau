--!nonstrict
-- StarterPlayerScripts.IceFishermanClient (2026-12-18): the Ice Fisherman on the frozen lake (Ice Island).
-- Pose (local Motor6D C0s, per player): sits on the FishingSpot stool, leaning over the ice hole with a
-- short ice-fishing rod; the line drops into the hole to a bobber that bobs and, now and then, dips
-- with a tug (rod tip jerks, arms lift). Once this player finished his quest (attribute IceFisherHelped)
-- his bucket is full of fish and the fish bite more often. Head follows the nearest player and turns to
-- the camera while talking. The server's dialogue pages play in CinematicDialogue (same as the others).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local Folder = ReplicatedStorage:WaitForChild("IceFisherman")
local D = require(Folder:WaitForChild("IceFisherData"))
local Cinematic = require(ReplicatedStorage:WaitForChild("CinematicDialogue"))
local Remotes = Folder:WaitForChild("Remotes")
local DialogRemote = Remotes:WaitForChild("Dialog") :: RemoteEvent
local ActionRemote = Remotes:WaitForChild("Action") :: RemoteEvent

local npc = Workspace:WaitForChild(D.MODEL)
local head = npc:WaitForChild("Head") :: BasePart
local torso = npc:WaitForChild("Torso") :: BasePart
local root = npc:WaitForChild("HumanoidRootPart") :: BasePart
local rootJoint = root:WaitForChild("RootJoint") :: Motor6D
local neck = torso:WaitForChild("Neck") :: Motor6D
local rShoulder = torso:WaitForChild("Right Shoulder") :: Motor6D
local lShoulder = torso:WaitForChild("Left Shoulder") :: Motor6D
local rHip = torso:WaitForChild("Right Hip") :: Motor6D
local lHip = torso:WaitForChild("Left Hip") :: Motor6D

local base = { root = rootJoint.C0, neck = neck.C0, rs = rShoulder.C0, ls = lShoulder.C0, rh = rHip.C0, lh = lHip.C0 }

-- The ice hole he fishes in and his bucket (FrozenLake.FishingSpot), stored on the model by
-- BuildIceFisherSpot so streaming never matters. Fallback: 3 studs in front of him.
local holeTop = npc:GetAttribute("IceHoleTop")
if typeof(holeTop) ~= "Vector3" then
	holeTop = root.Position + root.CFrame.LookVector * 3 - Vector3.new(0, 2.2, 0)
end
local bucketTop = npc:GetAttribute("IceBucketTop") -- CFrame at the bucket's rim

---------------------------------------------------------------- local props (rod, line, bobber, fish)
local props = Instance.new("Model")
props.Name = "IceFishermanRod"
local function part(name: string, size: Vector3, color: Color3, shape: Enum.PartType?, parent: Instance?): Part
	local p = Instance.new("Part")
	p.Name, p.Size, p.Color = name, size, color
	p.Shape = shape or Enum.PartType.Block
	p.Material = Enum.Material.Plastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Studs, Enum.SurfaceType.Inlet
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.CastShadow = false
	p.Parent = parent or props
	return p
end
local ROD_LEN = 3.6 -- short ice-fishing rod
local pole = part("Pole", Vector3.new(0.18, 0.18, ROD_LEN), Color3.fromRGB(70, 110, 160))
local grip = part("Grip", Vector3.new(0.3, 0.3, 1), Color3.fromRGB(40, 40, 46))
local reel = part("Reel", Vector3.new(0.25, 0.5, 0.5), Color3.fromRGB(210, 210, 218), Enum.PartType.Cylinder)
local bobber = part("Bobber", Vector3.new(0.45, 0.45, 0.45), Color3.fromRGB(235, 50, 50), Enum.PartType.Ball)
local cap = part("BobberCap", Vector3.new(0.22, 0.47, 0.47), Color3.new(1, 1, 1), Enum.PartType.Cylinder)
local tip = Instance.new("Attachment")
tip.Name = "Tip"
tip.Position = Vector3.new(0, 0, -ROD_LEN / 2)
tip.Parent = pole
local bAtt = Instance.new("Attachment")
bAtt.Position = Vector3.new(0, 0.22, 0)
bAtt.Parent = bobber
local line = Instance.new("Beam")
line.Name = "Line"
line.Attachment0, line.Attachment1 = tip, bAtt
line.Width0, line.Width1 = 0.04, 0.04
line.Color = ColorSequence.new(Color3.fromRGB(245, 245, 245))
line.LightInfluence = 1
line.FaceCamera = true
line.Segments = 6
line.Parent = pole

-- fish in the bucket once this player helped him (the map already has one)
local catch = Instance.new("Model")
catch.Name = "Catch"
if typeof(bucketTop) == "CFrame" then
	local colors = { Color3.fromRGB(255, 150, 120), Color3.fromRGB(140, 200, 255), Color3.fromRGB(255, 205, 110) }
	for i, c in colors do
		local cf = bucketTop * CFrame.new((i - 2) * 0.35, 0.15, (i % 2) * 0.3 - 0.15) * CFrame.Angles(0, i * 1.3, math.rad(70 + i * 8))
		local body = part("Fish", Vector3.new(0.45, 0.45, 1.1), c, nil, catch)
		body.CFrame = cf
		local tail = part("Tail", Vector3.new(0.1, 0.5, 0.4), c, nil, catch)
		tail.CFrame = cf * CFrame.new(0, 0, 0.7)
	end
end
props.Parent = Workspace

---------------------------------------------------------------- pose + rod + head look
local LOOK_RANGE = 20
local MAX_YAW, MAX_UP, MAX_DOWN = math.rad(75), math.rad(30), math.rad(40)
local rad = math.rad
local SIT = rad(70) -- legs angled down to the ice from the low stool
local REST_PITCH = -rad(22) -- watching the hole

local dialogue: any = nil
local yaw, pitch = 0, REST_PITCH
local tug, tugAt, nextTug = 0, -math.huge, os.clock() + 4
local rng = Random.new()

RunService.RenderStepped:Connect(function(dt)
	if not neck.Parent or (Workspace.CurrentCamera.CFrame.Position - head.Position).Magnitude > 160 then
		return
	end
	local t = os.clock()
	local helped = player:GetAttribute(D.HELPED_ATTR) == true
	catch.Parent = if helped then props else nil

	-- tug: quick dip of the bobber and jerk of the rod; more bites once the lake is safe again
	if t >= nextTug then
		tugAt = t
		nextTug = t + if helped then rng:NextNumber(3.5, 6) else rng:NextNumber(6, 11)
	end
	local since = t - tugAt
	tug = if since < 0.18 then since / 0.18 elseif since < 0.9 then 1 - (since - 0.18) / 0.72 else 0
	tug = math.clamp(tug, 0, 1)
	local bob = math.sin(t * 2.1) * 0.5 + 0.5 -- gentle idle bob

	-- body: leans over the hole, breathing
	local breath = math.sin(t * 1.6)
	rootJoint.C0 = CFrame.Angles(-(rad(10) + breath * rad(0.8)), 0, 0) * base.root
	rHip.C0 = base.rh * CFrame.Angles(0, 0, SIT - rad(10))
	lHip.C0 = base.lh * CFrame.Angles(0, 0, -(SIT - rad(10)))

	-- arms forward, holding the rod low over the hole; jerk up on a tug
	local lift = rad(58) + bob * rad(2) + tug * rad(14)
	rShoulder.C0 = base.rs * CFrame.Angles(0, -0.12, lift)
	lShoulder.C0 = base.ls * CFrame.Angles(0, 0.3, -(lift - rad(6)))

	local torsoCF = root.CFrame * rootJoint.C0 * rootJoint.C1:Inverse()
	local arm = torsoCF * rShoulder.C0 * rShoulder.C1:Inverse()
	local hand = (arm * CFrame.new(0, -1.05, 0)).Position
	local tipGoal = holeTop + Vector3.new(0, 1.3 + tug * 0.6 + bob * 0.05, 0)
	local dir = (tipGoal - hand).Unit
	local gripCF = CFrame.lookAt(hand, hand + dir)
	pole.CFrame = gripCF * CFrame.new(0, 0, -(ROD_LEN / 2 - 0.5))
	grip.CFrame = gripCF * CFrame.new(0, 0, 0.1)
	reel.CFrame = gripCF * CFrame.new(0, -0.3, -0.45) * CFrame.Angles(0, math.pi / 2, 0)
	local bobberY = holeTop.Y + 0.12 - bob * 0.08 - tug * 0.35
	bobber.CFrame = CFrame.new(holeTop.X, bobberY, holeTop.Z)
	cap.CFrame = CFrame.new(holeTop.X, bobberY + 0.14, holeTop.Z) * CFrame.Angles(0, 0, math.pi / 2)

	-- head: watches the hole, follows the nearest player, turns to the camera while talking
	local origin = torsoCF * base.neck.Position
	local target: Vector3? = nil
	if dialogue then
		target = Cinematic.eyes() or Workspace.CurrentCamera.CFrame.Position -- looks into the player's eyes
	else
		local best = LOOK_RANGE
		for _, other in Players:GetPlayers() do
			local oh = other.Character and other.Character:FindFirstChild("Head")
			local d = oh and (oh.Position - origin).Magnitude
			if d and d < best then
				best, target = d, oh.Position
			end
		end
	end
	local ty, tp = 0, REST_PITCH - tug * rad(6)
	if target then
		local d = torsoCF:VectorToObjectSpace(target - origin)
		local y = math.atan2(-d.X, -d.Z)
		if math.abs(y) < rad(125) then -- not right behind him
			ty = math.clamp(y, -MAX_YAW, MAX_YAW)
			tp = math.clamp(math.atan2(d.Y, Vector2.new(d.X, d.Z).Magnitude), -MAX_DOWN, MAX_UP)
		end
	end
	local a = 1 - math.exp(-dt * 5)
	yaw += (ty - yaw) * a
	pitch += (tp - pitch) * a
	neck.C0 = CFrame.new(base.neck.Position) * CFrame.fromEulerAnglesYXZ(pitch, yaw, 0) * base.neck.Rotation
end)

---------------------------------------------------------------- dialogue
local nodeToken = 0
local function endDialogue()
	if dialogue then
		dialogue:close()
		dialogue = nil
	end
end

DialogRemote.OnClientEvent:Connect(function(message)
	if typeof(message) ~= "table" then
		return
	end
	if message.kind == "node" and typeof(message.text) == "string" and typeof(message.options) == "table" then
		if not dialogue or not dialogue:isOpen() then
			dialogue = Cinematic.open({ subject = npc, focus = head, side = "left" })
		end
		nodeToken += 1
		local token = nodeToken
		local labels = {}
		for _, o in message.options do
			table.insert(labels, tostring(o.label))
		end
		local d = dialogue
		task.spawn(function()
			local pick = d:ask(message.text, labels)
			if token ~= nodeToken or d ~= dialogue then
				return
			end
			local option = pick and message.options[pick]
			if option then
				ActionRemote:FireServer(option.id)
			else
				dialogue = nil
				d:close()
				ActionRemote:FireServer("close")
			end
		end)
	elseif message.kind == "close" then
		nodeToken += 1
		endDialogue()
	end
end)

player:GetAttributeChangedSignal("InBattle"):Connect(function()
	if player:GetAttribute("InBattle") == true then
		nodeToken += 1
		endDialogue()
	end
end)
