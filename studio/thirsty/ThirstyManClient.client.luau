--!nonstrict
-- StarterPlayerScripts.ThirstyManClient (2026-12-15): the Thirsty Man in the Desert.
-- Pose (local Motor6D C0s, per player): slumped against a rock, slow heavy breathing, head hanging,
-- empty canteen on the sand; once this player finished his quest (attribute ThirstyHealed) he sits
-- up and drinks from the canteen now and then. Head follows the nearest player and lifts to the
-- camera while talking. The server's dialogue pages play in CinematicDialogue (same as the Fisherman).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local Folder = ReplicatedStorage:WaitForChild("ThirstyMan")
local D = require(Folder:WaitForChild("ThirstyData"))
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
local spot = Workspace:WaitForChild("ThirstyManSpot", 30)
local canteen = spot and spot:WaitForChild("Canteen", 30) :: Model?
local canteenGround = canteen and canteen:GetPivot()

local base = {
	root = rootJoint.C0, neck = neck.C0, rs = rShoulder.C0, ls = lShoulder.C0, rh = rHip.C0, lh = lHip.C0,
}

---------------------------------------------------------------- pose + head look
local LOOK_RANGE = 20
local MAX_YAW, MAX_UP, MAX_DOWN = math.rad(70), math.rad(30), math.rad(45)
local rad = math.rad
local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

local dialogue: any = nil
local health = if player:GetAttribute(D.HEALED_ATTR) == true then 1 else 0 -- 0 dying .. 1 healthy (eased)
local yaw, pitch = 0, -rad(38)
local canteenInHand = false

RunService.RenderStepped:Connect(function(dt)
	if not neck.Parent or (Workspace.CurrentCamera.CFrame.Position - head.Position).Magnitude > 160 then
		return
	end
	local t = os.clock()
	local healed = player:GetAttribute(D.HEALED_ATTR) == true
	health += ((if healed then 1 else 0) - health) * (1 - math.exp(-dt * 1.5))
	local h = health

	-- body: lean back on the rock, breathing (slow and heavy when dying)
	local breath = math.sin(t * lerp(1.1, 1.9, h))
	local lean = lerp(rad(22), rad(7), h) + breath * lerp(rad(1.8), rad(0.6), h)
	rootJoint.C0 = CFrame.Angles(lean, 0, 0) * base.root
	local sit = rad(90) - lean
	rHip.C0 = base.rh * CFrame.Angles(0, 0, sit) * CFrame.Angles(0.15, 0, 0)
	lHip.C0 = base.lh * CFrame.Angles(0, 0, -(sit - rad(35))) -- left knee up

	-- arms: limp on the sand (dying); healthy: canteen resting on the knee, a sip every ~7 s
	local sip = 0
	if h > 0.5 then
		local phase = t % 7
		if phase < 2.2 then
			sip = math.sin(phase / 2.2 * math.pi) -- up, hold, down
			sip = math.clamp(sip * 1.6, 0, 1)
		end
	end
	local armBreath = breath * lerp(0.04, 0.01, h)
	local rForward = lerp(0.05, 0.55, h) + sip * 2.0
	rShoulder.C0 = base.rs * CFrame.Angles(lerp(-0.12, 0.25, h) + sip * 0.35, 0, rForward + armBreath)
	lShoulder.C0 = base.ls * CFrame.Angles(lerp(0.12, -0.05, h), 0, -(lerp(0.05, 0.35, h) + armBreath))

	-- head: hangs while dying (lifts now and then), looks at the nearest player / the camera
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
	local rest = lerp(-rad(38), -rad(4), h)
	if h < 0.5 and (t % 9) < 1.6 then
		rest += math.sin((t % 9) / 1.6 * math.pi) * rad(22) -- weakly looks up for help
	end
	local ty, tp = lerp(rad(12), 0, h), rest
	if target then
		local d = torsoCF:VectorToObjectSpace(target - origin)
		local y = math.atan2(-d.X, -d.Z)
		if math.abs(y) < rad(125) then
			ty = math.clamp(y, -MAX_YAW, MAX_YAW)
			tp = math.clamp(math.atan2(d.Y, Vector2.new(d.X, d.Z).Magnitude), -MAX_DOWN, MAX_UP)
		end
	end
	if sip > 0 then
		tp = lerp(tp, rad(25), sip) -- tips his head back to drink
	end
	local a = 1 - math.exp(-dt * lerp(2.5, 5, h)) -- tired: slower head
	yaw += (ty - yaw) * a
	pitch += (tp - pitch) * a
	neck.C0 = CFrame.new(base.neck.Position) * CFrame.fromEulerAnglesYXZ(pitch, yaw, 0) * base.neck.Rotation

	-- canteen: in his right hand when healthy, empty on the sand when dying
	if canteen and canteenGround then
		if h > 0.5 then
			local arm = torsoCF * rShoulder.C0 * rShoulder.C1:Inverse()
			canteen:PivotTo(arm * CFrame.new(0, -1.15, -0.1) * CFrame.Angles(0, math.pi / 2, 0))
			canteenInHand = true
		elseif canteenInHand then
			canteen:PivotTo(canteenGround)
			canteenInHand = false
		end
	end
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
