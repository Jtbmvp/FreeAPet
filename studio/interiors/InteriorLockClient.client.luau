--!nonstrict
-- StarterPlayerScripts.InteriorLockClient (2026-12-18): shows the interior doors as locked for this
-- player until they talked to that biome's story NPC (door attributes RequiresNpc / RequiresNpcName,
-- player attribute NpcMet_<key> set by the server's NpcMet). Local prompt text only: the server
-- (InteriorDoorsServer) still checks on enter and sends the "talk to ... first" toast.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local player = Players.LocalPlayer
local TAG = "InteriorDoorPrompt" -- added by InteriorDoorsServer to every door prompt

local original: { [ProximityPrompt]: { action: string, object: string } } = {}
local wired: { [ProximityPrompt]: boolean } = {}

local function refresh(prompt: ProximityPrompt)
	local door = prompt.Parent
	local key = door and door:GetAttribute("RequiresNpc")
	if type(key) ~= "string" then
		return
	end
	local base = original[prompt]
	if not base then
		base = { action = prompt.ActionText, object = prompt.ObjectText }
		original[prompt] = base
	end
	if player:GetAttribute("NpcMet_" .. key) == true then
		prompt.ActionText, prompt.ObjectText = base.action, base.object
	else
		local name = door:GetAttribute("RequiresNpcName")
		prompt.ActionText = "Locked"
		prompt.ObjectText = `Talk to the {if type(name) == "string" then name else key} first`
	end
end

local function add(prompt: Instance)
	if not prompt:IsA("ProximityPrompt") then
		return
	end
	refresh(prompt)
	local door = prompt.Parent
	local key = door and door:GetAttribute("RequiresNpc")
	if type(key) == "string" and not wired[prompt] then
		wired[prompt] = true
		local conn = player:GetAttributeChangedSignal("NpcMet_" .. key):Connect(function()
			refresh(prompt)
		end)
		prompt.Destroying:Connect(function()
			conn:Disconnect()
			original[prompt], wired[prompt] = nil, nil
		end)
	end
end

CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
for _, prompt in CollectionService:GetTagged(TAG) do
	add(prompt)
end
