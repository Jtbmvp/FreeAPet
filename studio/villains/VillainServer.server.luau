--!nonstrict
-- ServerScriptService.VillainServer (2026-12-18): the interior NPCs are the biome villains (ReplicatedStorage.Villains).
-- Bram (cabin), Old Mummy (pyramid), Sir Gareth (castle): "Talk" prompt + a slow, heavy idle (the user's own R6
-- models, untouched). Mr. Frost (igloo) keeps MrFrostServer for his prompt and idle.
-- The scenes are client-only (VillainClient / MrFrostClient); the only thing the client asks the server is the
-- battle challenge, which is checked here (known villain, near it, not in battle, rate limit) and answered with
-- the "BATTLE COMING SOON" toast. No battle yet, nothing saved.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Folder = ReplicatedStorage:WaitForChild("Villains")
local D = require(Folder:WaitForChild("VillainData"))
local ChallengeRemote = Folder:WaitForChild("Remotes"):WaitForChild("Challenge") :: RemoteEvent
local NotifyService = require(ServerScriptService:WaitForChild("Server"):WaitForChild("Services"):WaitForChild("NotifyService"))

local IDLE_R6 = "rbxassetid://180435571"
local IDLE_R15 = "rbxassetid://507766388"
local IDLE_SPEED = 0.55 -- slow and heavy: the villains breathe, they don't fidget

local roots: { [string]: BasePart } = {}
local lastChallenge: { [Player]: number } = {}

local function setup(id: string, model: Model)
	local villain = D.Villains[id]
	local root = model:WaitForChild("HumanoidRootPart", 30) :: BasePart?
	if not root then
		warn(`[Villain] {id}: no HumanoidRootPart`)
		return
	end
	roots[id] = root
	if id == "Igloo" then
		return -- MrFrostServer owns his prompt and idle
	end
	local prompt = root:FindFirstChild("TalkPrompt") :: ProximityPrompt?
	if not prompt then
		local p = Instance.new("ProximityPrompt")
		p.Name = "TalkPrompt"
		p.KeyboardKeyCode = Enum.KeyCode.E
		p.HoldDuration = 0
		p.MaxActivationDistance = 10
		p.RequiresLineOfSight = false
		p.Parent = root
		prompt = p
	end
	(prompt :: ProximityPrompt).ActionText = "Talk";
	(prompt :: ProximityPrompt).ObjectText = villain.name
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
		animator.Parent = humanoid
		local animation = Instance.new("Animation")
		animation.AnimationId = if humanoid.RigType == Enum.HumanoidRigType.R6 then IDLE_R6 else IDLE_R15
		local ok, track = pcall(function()
			return (animator :: Animator):LoadAnimation(animation)
		end)
		if ok and track then
			track.Looped = true
			track.Priority = Enum.AnimationPriority.Idle
			track:Play(0.3, 1, IDLE_SPEED)
		end
	end
end

for _, id in D.Order do
	local villain = D.Villains[id]
	task.spawn(function()
		local interiors = Workspace:WaitForChild("Map"):WaitForChild("Interiors", 60)
		local room = interiors and interiors:WaitForChild(villain.interior, 60)
		local model = room and room:WaitForChild("QuestNpc", 60)
		if model then
			setup(id, model :: Model)
		else
			warn(`[Villain] {villain.interior}.QuestNpc is missing`)
		end
	end)
end

local function challenge(player: Player, id: unknown)
	if typeof(id) ~= "string" or not D.Villains[id] then
		return false
	end
	local now = os.clock()
	if now - (lastChallenge[player] or -math.huge) < 1.5 then
		return false
	end
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	local root = roots[id]
	if player:GetAttribute("InBattle") or not hrp or not root or (hrp.Position - root.Position).Magnitude > D.TALK_DISTANCE then
		return false
	end
	lastChallenge[player] = now
	NotifyService.Send(player, { text = D.COMING_SOON, kind = "info", icon = "info" } :: any)
	return true
end

ChallengeRemote.OnServerEvent:Connect(challenge)
Players.PlayerRemoving:Connect(function(player)
	lastChallenge[player] = nil
end)

-- Studio-only QA hook: same checks as the remote. (player, "challenge", id) -> bool
if game:GetService("RunService"):IsStudio() then
	local hook = Instance.new("BindableFunction")
	hook.Name = "VillainStudioTest"
	hook.OnInvoke = function(player: Player, what: string, id: string)
		if what == "challenge" then
			lastChallenge[player] = nil
			return challenge(player, id)
		end
		return nil
	end
	hook.Parent = game:GetService("ServerStorage")
end
