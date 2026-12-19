--!nonstrict
-- StarterPlayerScripts.VillainClient (2026-12-18): talking to Bram (cabin), the Old Mummy (pyramid) and Sir Gareth
-- (castle), the biome villains. Scene + battle challenge: ReplicatedStorage.Villains.VillainScene. Prompts come from
-- VillainServer. Their heads (user R6 models) follow the nearest player with a local Neck.C0, and look into your
-- eyes while you talk to them (CinematicDialogue.eyes). Mr. Frost has his own MrFrostClient.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local Cinematic = require(ReplicatedStorage:WaitForChild("CinematicDialogue"))
local Folder = ReplicatedStorage:WaitForChild("Villains")
local D = require(Folder:WaitForChild("VillainData"))
local Scene = require(Folder:WaitForChild("VillainScene"))
-- (2026-12-18) procedural idles (axe / bandages / ghost float); their neck offset is added to the look-at below
local Idle = require(Folder:WaitForChild("VillainIdle"))

local talking: string? = nil
local dialogue: any = nil

type HeadRig = { head: BasePart, torso: BasePart, neck: Motor6D, base: CFrame, yaw: number, pitch: number, idle: any }
local rigs: { [string]: HeadRig } = {}

local function watch(id: string, model: Model)
	local root = model:WaitForChild("HumanoidRootPart", 60)
	local prompt = root and root:WaitForChild("TalkPrompt", 60)
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.Triggered:Connect(function()
			if talking then
				return
			end
			talking = id
			Scene.play(id, model, model:FindFirstChild("Head") :: BasePart?, function(d)
				dialogue = d
			end)
			talking, dialogue = nil, nil
		end)
	end
	local torso = model:WaitForChild("Torso", 30)
	local head = model:WaitForChild("Head", 30)
	local neck = torso and torso:WaitForChild("Neck", 10)
	if torso and torso:IsA("BasePart") and head and head:IsA("BasePart") and neck and neck:IsA("Motor6D") then
		rigs[id] = { head = head, torso = torso, neck = neck, base = neck.C0, yaw = 0, pitch = 0, idle = Idle.rig(id, model) }
	end
end

for _, id in D.Order do
	if id ~= "Igloo" then
		task.spawn(function()
			local interiors = Workspace:WaitForChild("Map"):WaitForChild("Interiors", 60)
			local room = interiors and interiors:WaitForChild(D.Villains[id].interior, 60)
			local model = room and room:WaitForChild("QuestNpc", 60)
			if model then
				watch(id, model :: Model)
			end
		end)
	end
end

RunService.RenderStepped:Connect(function(dt)
	local camPos = Workspace.CurrentCamera.CFrame.Position
	local now = os.clock()
	for id, rig in rigs do
		if not rig.neck.Parent or (camPos - rig.head.Position).Magnitude > 120 then
			continue
		end
		local extra = if rig.idle then Idle.step(rig.idle, now, dt, talking == id and dialogue ~= nil) else Vector3.zero
		local origin = rig.torso.CFrame * rig.base.Position
		local target: Vector3? = if talking == id and dialogue then Cinematic.eyes() else nil
		if not target then
			local best = 20
			for _, other in Players:GetPlayers() do
				local h = other.Character and other.Character:FindFirstChild("Head")
				local d = h and (h.Position - origin).Magnitude
				if d and d < best then
					best, target = d, h.Position
				end
			end
		end
		local ty, tp = 0, 0
		if target then
			local d = rig.torso.CFrame:VectorToObjectSpace(target - origin)
			local y = math.atan2(-d.X, -d.Z)
			if math.abs(y) < math.rad(125) then -- not right behind
				ty = math.clamp(y, -math.rad(70), math.rad(70))
				tp = math.clamp(math.atan2(d.Y, Vector2.new(d.X, d.Z).Magnitude), -math.rad(35), math.rad(30))
			end
		end
		local a = 1 - math.exp(-dt * 3) -- slower than the friendly NPCs: a cold, steady stare
		rig.yaw += (ty - rig.yaw) * a
		rig.pitch += (tp - rig.pitch) * a
		rig.neck.C0 = CFrame.new(rig.base.Position)
			* CFrame.fromEulerAnglesYXZ(rig.pitch + math.rad(extra.X), rig.yaw + math.rad(extra.Y), math.rad(extra.Z))
			* rig.base.Rotation
	end
end)

player:GetAttributeChangedSignal("InBattle"):Connect(function()
	if player:GetAttribute("InBattle") == true and dialogue then
		dialogue:close()
	end
end)
