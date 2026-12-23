--!strict
-- The VIP area in the lobby (2026-12-23): Workspace.VipLounge. Clients of VIP players let their own character
-- through the barrier; this service is the real check. Anybody inside without the pass is put back at the
-- entrance, and touching the barrier without it opens the VIP purchase prompt.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shop = require(ReplicatedStorage.Shared.Config.RobuxShop)
local BoostService = require(script.Parent.BoostService)

local VipAreaService = {}
local PROMPT_EVERY = 12 -- seconds between two prompts for the same player
local lastPrompt: { [Player]: number } = {}
local started = false

local function offer(player: Player)
	local now = os.clock()
	if player:GetAttribute("InBattle") or Shop.vip.passId == 0 or now - (lastPrompt[player] or -math.huge) < PROMPT_EVERY then
		return
	end
	lastPrompt[player] = now
	MarketplaceService:PromptGamePassPurchase(player, Shop.vip.passId)
end

function VipAreaService.Start()
	if started then
		return
	end
	started = true
	local lounge = Workspace:FindFirstChild("VipLounge")
	if not lounge then
		warn("[VIP] Workspace.VipLounge is missing")
		return
	end
	local barrier = lounge:WaitForChild("Barrier") :: BasePart
	local zone = lounge:WaitForChild("Zone") :: BasePart
	local exit = lounge:WaitForChild("Exit") :: BasePart
	barrier.Touched:Connect(function(hit)
		local player = hit.Parent and Players:GetPlayerFromCharacter(hit.Parent)
		if player and not BoostService.IsVip(player) then
			offer(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastPrompt[player] = nil
	end)
	task.spawn(function()
		local half = zone.Size / 2
		while true do
			for _, player in Players:GetPlayers() do
				local character = player.Character
				local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if character and root and not BoostService.IsVip(player) then
					local at = zone.CFrame:PointToObjectSpace(root.Position)
					if math.abs(at.X) < half.X and math.abs(at.Y) < half.Y and math.abs(at.Z) < half.Z then
						character:PivotTo(exit.CFrame)
						offer(player)
					end
				end
			end
			task.wait(0.25)
		end
	end)
end

return VipAreaService
