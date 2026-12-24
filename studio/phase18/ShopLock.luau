--!nonstrict
-- CLIENT. What a shop scene switches off on this screen only: HUD, movement, prompts, and the sight of
-- players and their pets near the shop. release() puts everything back; it is safe to call twice.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local Workspace = game:GetService("Workspace")
local Lock = { RANGE = 90 }

local CORE = { Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health, Enum.CoreGuiType.EmotesMenu }
local SWITCHES = { "BillboardGui", "ParticleEmitter", "Trail", "Beam", "Highlight", "Light" }

local function controls(): any
	local ok, found = pcall(function()
		return require(Players.LocalPlayer.PlayerScripts.PlayerModule):GetControls()
	end)
	return if ok then found else nil
end

function Lock.engage(): any
	local player = Players.LocalPlayer
	local self = { released = false }
	local guis, core, connections = {}, {}, {}
	local looks: { [Instance]: number }, switches, names, seen = {}, {}, {}, {}
	local prompts = ProximityPromptService.MaxPromptsVisible

	for _, gui in player.PlayerGui:GetChildren() do
		if gui:IsA("ScreenGui") and gui.Enabled and not gui:GetAttribute("Phase18Shop") then
			gui.Enabled = false
			table.insert(guis, gui)
		end
	end
	for _, kind in CORE do
		core[kind] = StarterGui:GetCoreGuiEnabled(kind)
		pcall(StarterGui.SetCoreGuiEnabled, StarterGui, kind, false)
	end
	local movement = controls()
	if movement then pcall(movement.Disable, movement) end
	ProximityPromptService.MaxPromptsVisible = 0
	-- On this client only: pet action buttons go away and the music ducks, as in the other NPC dialogues.
	local talking = player:GetAttribute("InDialog")
	player:SetAttribute("InDialog", true)

	local function take(item: any)
		if item:IsA("BasePart") or item:IsA("Decal") then
			if looks[item] == nil then looks[item] = item.LocalTransparencyModifier end
			item.LocalTransparencyModifier = 1
		elseif item:IsA("Humanoid") then
			names[item] = item.DisplayDistanceType
			item.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		else
			for _, class in SWITCHES do
				if item:IsA(class) and item.Enabled then
					switches[item] = true
					item.Enabled = false
				end
			end
		end
	end
	local function hide(model: Instance?)
		if not model or seen[model] then return end
		seen[model] = true
		for _, item in model:GetDescendants() do take(item) end
		table.insert(connections, model.DescendantAdded:Connect(take))
	end
	local function sweep()
		local from = Workspace.CurrentCamera.CFrame.Position
		for _, other in Players:GetPlayers() do
			local character = other.Character
			if character and (other == player or (character:GetPivot().Position - from).Magnitude < Lock.RANGE) then hide(character) end
		end
		local animals = Workspace:FindFirstChild("Animals")
		for _, pet in if animals then animals:GetChildren() else {} do -- wild pets are part of the world: only their name tags go
			if pet:IsA("Model") and (pet:GetPivot().Position - from).Magnitude < Lock.RANGE then
				if pet:GetAttribute("CosmeticFollower") then
					hide(pet)
				else
					for _, item in pet:GetDescendants() do if item:IsA("BillboardGui") then take(item) end end
				end
			end
		end
	end
	sweep()
	local since = 0
	table.insert(connections, RunService.PreRender:Connect(function(dt)
		since += dt
		if since > 0.5 then
			since = 0
			sweep() -- someone walked up, or respawned
			-- Another screen that closes late switches walking back on; the player would drift out of the shop's reach.
			if movement then pcall(movement.Disable, movement) end
		end
		for item in looks do -- the default camera script writes this for the local character
			if (item :: any).LocalTransparencyModifier ~= 1 then (item :: any).LocalTransparencyModifier = 1 end
		end
	end))

	-- Everyone back in sight. Separate, so they are there again while the camera glides home.
	function self.reveal()
		for _, c in connections do c:Disconnect() end
		table.clear(connections)
		for item, value in looks do (item :: any).LocalTransparencyModifier = value end
		for item in switches do (item :: any).Enabled = true end
		for humanoid, value in names do humanoid.DisplayDistanceType = value end
		table.clear(looks) table.clear(switches) table.clear(names)
	end
	function self.hidden(): number
		local n = 0
		for _ in seen do n += 1 end
		return n
	end
	function self.release()
		if self.released then return end
		self.released = true
		self.reveal()
		for _, gui in guis do if gui.Parent then gui.Enabled = true end end
		for kind, on in core do pcall(StarterGui.SetCoreGuiEnabled, StarterGui, kind, on) end
		if movement then pcall(movement.Enable, movement) end
		ProximityPromptService.MaxPromptsVisible = prompts
		player:SetAttribute("InDialog", talking)
	end
	return self
end

-- For a conversation: the player's own name floats behind the words and big team pets walk in front of the NPC.
-- Out of sight on this screen while it lasts. Returns what puts them back.
function Lock.clearView(): () -> ()
	local character, animals = Players.LocalPlayer.Character, Workspace:FindFirstChild("Animals")
	local looks: { [any]: number }, off: { any } = {}, {}
	local function sweep()
		local from = Workspace.CurrentCamera.CFrame.Position
		for _, pet in if animals then animals:GetChildren() else {} do
			if not (pet:IsA("Model") and pet:GetAttribute("CosmeticFollower") and (pet:GetPivot().Position - from).Magnitude < 40) then continue end
			for _, item in pet:GetDescendants() do
				if item:IsA("BasePart") or item:IsA("Decal") then
					if looks[item] == nil then looks[item] = item.LocalTransparencyModifier end
					item.LocalTransparencyModifier = 1
				else
					for _, class in SWITCHES do
						if item:IsA(class) and item.Enabled then
							item.Enabled = false
							table.insert(off, item)
						end
					end
				end
			end
		end
	end
	local tag = character and character:FindFirstChild("PlayerTag", true)
	if tag and tag:IsA("BillboardGui") and tag.Enabled then
		tag.Enabled = false
		table.insert(off, tag)
	end
	sweep()
	local running = true
	task.spawn(function()
		while task.wait(0.25) and running do sweep() end
	end)
	return function()
		if not running then return end
		running = false
		for item, value in looks do item.LocalTransparencyModifier = value end
		for _, item in off do item.Enabled = true end
	end
end

return Lock
