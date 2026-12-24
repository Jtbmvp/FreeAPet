--!nonstrict
-- ReplicatedStorage.Villains.VillainScene (2026-12-18, client only): plays a villain's scene in CinematicDialogue
-- (VillainData): the pages, then the challenge with "Let's battle!" / "Not yet.". Battle -> asks VillainServer
-- (which shows the "BATTLE COMING SOON" toast; no battle yet). Used by VillainClient and MrFrostClient.
--   VillainScene.play("Cabin", model, focusPart, function(d) current = d end) -- yields until it ends
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Cinematic = require(ReplicatedStorage:WaitForChild("CinematicDialogue"))
local Folder = script.Parent
local D = require(Folder:WaitForChild("VillainData"))
local ChallengeRemote = Folder:WaitForChild("Remotes"):WaitForChild("Challenge") :: RemoteEvent

local M = {}
local busy = false

function M.play(id: string, model: Model, focus: BasePart?, onDialogue: ((any) -> ())?)
	local villain = D.Villains[id]
	if not villain or busy or Players.LocalPlayer:GetAttribute("InBattle") then
		return
	end
	busy = true
	local dialogue = Cinematic.open({ subject = model, focus = focus })
	if onDialogue then
		onDialogue(dialogue)
	end
	local reached = true
	for _, page in villain.scene do
		if not dialogue:isOpen() or not dialogue:ask(page[1], { page[2] }) then
			reached = false
			break
		end
	end
	if reached and dialogue:isOpen() then
		local pick = dialogue:ask(villain.challenge, D.BATTLE_OPTIONS)
		if pick == 1 then
			ChallengeRemote:FireServer(id)
			if dialogue:isOpen() then
				dialogue:ask(villain.accept, { "(Leave)" })
			end
		elseif pick == 2 and dialogue:isOpen() then
			dialogue:ask(villain.decline, { "(Leave)" })
		end
	end
	dialogue:close()
	if onDialogue then
		onDialogue(nil)
	end
	busy = false
end

return M
