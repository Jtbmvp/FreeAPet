--!nonstrict
-- StarterPlayerScripts.FishermanClient (2026-12-13): the Fisherman at the Forest waterfall lake.
-- Head follows the nearest player (local Neck.C0, smooth, clamped), the server's dialogue pages
-- play in CinematicDialogue. The shop is the shared TravelerShopClient (2026-12-15).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local Folder = ReplicatedStorage:WaitForChild("Fisherman")
local D = require(Folder:WaitForChild("FishermanData"))
local Cinematic = require(ReplicatedStorage:WaitForChild("CinematicDialogue"))
local Remotes = Folder:WaitForChild("Remotes")
local DialogRemote = Remotes:WaitForChild("Dialog") :: RemoteEvent
local ActionRemote = Remotes:WaitForChild("Action") :: RemoteEvent

local npc = Workspace:WaitForChild(D.MODEL)
local head = npc:WaitForChild("Head") :: BasePart
local torso = npc:WaitForChild("Torso") :: BasePart
local neck = torso:WaitForChild("Neck") :: Motor6D

---------------------------------------------------------------- head look
local LOOK_RANGE = 20
local MAX_YAW, MAX_UP, MAX_DOWN = math.rad(75), math.rad(30), math.rad(35)
local REST_PITCH = -math.rad(12) -- watching the bobber
local neckBase = neck.C0
local yaw, pitch = 0, REST_PITCH
local dialogue: any = nil

RunService.RenderStepped:Connect(function(dt)
	if not neck.Parent or (Workspace.CurrentCamera.CFrame.Position - head.Position).Magnitude > 160 then
		return
	end
	local origin = torso.CFrame * neckBase.Position
	local target: Vector3? = nil
	if dialogue then
		target = Cinematic.eyes() or Workspace.CurrentCamera.CFrame.Position -- looks into the player's eyes
	else
		local best = LOOK_RANGE
		for _, other in Players:GetPlayers() do
			local h = other.Character and other.Character:FindFirstChild("Head")
			local d = h and (h.Position - origin).Magnitude
			if d and d < best then
				best, target = d, h.Position
			end
		end
	end
	local ty, tp = 0, REST_PITCH
	if target then
		local d = torso.CFrame:VectorToObjectSpace(target - origin)
		local y = math.atan2(-d.X, -d.Z)
		if math.abs(y) < math.rad(125) then -- not right behind him
			ty = math.clamp(y, -MAX_YAW, MAX_YAW)
			tp = math.clamp(math.atan2(d.Y, Vector2.new(d.X, d.Z).Magnitude), -MAX_DOWN, MAX_UP)
		end
	end
	local a = 1 - math.exp(-dt * 5)
	yaw += (ty - yaw) * a
	pitch += (tp - pitch) * a
	neck.C0 = CFrame.new(neckBase.Position) * CFrame.fromEulerAnglesYXZ(pitch, yaw, 0) * neckBase.Rotation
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
			dialogue = Cinematic.open({ subject = npc, focus = head, side = "left" }) -- rod is in his right hand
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
