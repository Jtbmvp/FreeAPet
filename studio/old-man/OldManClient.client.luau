--!nonstrict
-- StarterPlayerScripts.OldManClient (2026-12-18): the Old Man of the Forgotten Kingdom village.
-- Pose (local Motor6D C0s, per player): leans back against the east wall of House_1 with his arms crossed
-- and one leg crossed, breathing slowly. Until this player caught the Phantom Steed (attribute OldManHelped)
-- he is worn out: head nodding off, a big yawn now and then. Afterwards he stands a bit straighter, rested.
-- Head follows the nearest player and turns to the camera while talking. The server's dialogue pages
-- play in CinematicDialogue (same as the other NPCs).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local Folder = ReplicatedStorage:WaitForChild("OldMan")
local D = require(Folder:WaitForChild("OldManData"))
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

local LOOK_RANGE = 20
local MAX_YAW, MAX_UP, MAX_DOWN = math.rad(70), math.rad(30), math.rad(40)
local rad = math.rad

local dialogue: any = nil
local yaw, pitch, lean = 0, 0, rad(10)
local yawnAt, nextYawn = -math.huge, os.clock() + 6
local rng = Random.new()

RunService.RenderStepped:Connect(function(dt)
	if not neck.Parent or (Workspace.CurrentCamera.CFrame.Position - head.Position).Magnitude > 160 then
		return
	end
	local t = os.clock()
	local helped = player:GetAttribute(D.HELPED_ATTR) == true
	local a = 1 - math.exp(-dt * 5)

	-- yawn (worn out only): head back, shoulders up, ~1.6 s
	if not helped and t >= nextYawn then
		yawnAt, nextYawn = t, t + rng:NextNumber(9, 16)
	end
	local since = t - yawnAt
	local yawn = if since < 0.5 then since / 0.5 elseif since < 1.6 then 1 - (since - 0.5) / 1.1 else 0
	yawn = math.clamp(yawn, 0, 1)

	-- body: leaning back on the wall, slow breathing (slower and deeper while worn out)
	local breath = math.sin(t * (if helped then 1.5 else 1.1))
	lean += ((if helped then rad(7) else rad(10)) - lean) * a
	rootJoint.C0 = CFrame.Angles(lean + breath * rad(0.7), 0, 0) * base.root
	rHip.C0 = base.rh * CFrame.Angles(0, 0, rad(-4))
	lHip.C0 = base.lh * CFrame.Angles(0, rad(-12), rad(-12)) -- left leg crossed in front

	-- arms crossed over the chest, rising a little with each breath and with a yawn
	local up = breath * rad(1.5) + yawn * rad(8)
	rShoulder.C0 = base.rs * CFrame.Angles(0, rad(55), rad(70) + up)
	lShoulder.C0 = base.ls * CFrame.Angles(0, rad(-48), -(rad(62) + up))

	-- head: nods off while worn out, follows the nearest player, turns to the camera while talking
	local torsoCF = root.CFrame * rootJoint.C0 * rootJoint.C1:Inverse()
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
	local rest = if helped then -rad(4) else -rad(24) + math.sin(t * 0.7) * rad(5) -- dozing
	local ty, tp = 0, rest + yawn * rad(45)
	if target and yawn < 0.2 then
		local d = torsoCF:VectorToObjectSpace(target - origin)
		local y = math.atan2(-d.X, -d.Z)
		if math.abs(y) < rad(125) then -- not right behind him (the wall)
			ty = math.clamp(y, -MAX_YAW, MAX_YAW)
			tp = math.clamp(math.atan2(d.Y, Vector2.new(d.X, d.Z).Magnitude), -MAX_DOWN, MAX_UP)
		end
	end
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
