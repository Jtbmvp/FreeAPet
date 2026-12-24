-- InteriorDoorsClient (StarterPlayerScripts, outside the Client folder): gives every prompt in the world
-- the game's own look by mounting Client.Controllers.ProximityPromptRenderer on it (read-only use of the module).
-- It began with the interior doors; since 2026-12-23 also the NPCs, sellers, quest props and portals, because
-- Roblox's default box did not show up at all on some of them. Prompts that are already Custom (ContextActions,
-- the Krampus town) look after themselves. If the renderer is missing or fails, the default Roblox style stays.
local Players = game:GetService("Players")

local player = Players.LocalPlayer
local scripts = player:WaitForChild("PlayerScripts")

local renderer
task.spawn(function()
	local client = scripts:WaitForChild("Client", 30)
	local controllers = client and client:WaitForChild("Controllers", 30)
	local mod = controllers and controllers:WaitForChild("ProximityPromptRenderer", 30)
	if mod and mod:IsA("ModuleScript") then
		local ok, res = pcall(require, mod)
		if ok then
			renderer = res
		end
	end
end)

local shown: { [ProximityPrompt]: boolean } = {} -- on the screen now, whoever draws the box

local function isOurs(inst: Instance): boolean
	return inst:IsA("ProximityPrompt")
		and inst.Style == Enum.ProximityPromptStyle.Default
		and inst:IsDescendantOf(workspace)
end

-- The renderer owns the Style from here on: it keeps it Custom while its box exists, also after the place streams
-- out and back in, and removes the box when the prompt is destroyed. Mounting twice changes nothing.
local function mount(prompt: ProximityPrompt)
	if not renderer then
		return
	end
	local ok, ready = pcall(renderer.Mount, prompt)
	if ok and ready == true then
		prompt.Style = Enum.ProximityPromptStyle.Custom
		if shown[prompt] and prompt.Enabled then -- Roblox drew its box before ours was ready: show it again, as ours
			prompt.Enabled = false
			prompt.Enabled = true
		end
	else
		pcall(renderer.Unmount, prompt)
		prompt.Style = Enum.ProximityPromptStyle.Default
	end
end

-- Prompts stream in and out (StreamingEnabled), so check again whenever one is shown.
local ProximityPromptService = game:GetService("ProximityPromptService")
ProximityPromptService.PromptShown:Connect(function(prompt)
	shown[prompt] = true
	if isOurs(prompt) then
		mount(prompt)
	end
end)
ProximityPromptService.PromptHidden:Connect(function(prompt)
	shown[prompt] = nil
end)

-- Mount the ones already present / streamed in, so the very first Shown is ours.
task.spawn(function()
	while not renderer do
		task.wait(0.5)
	end
	for _, d in workspace:GetDescendants() do
		if isOurs(d) then
			mount(d)
		end
	end
	workspace.DescendantAdded:Connect(function(d)
		if d:IsA("ProximityPrompt") then
			task.defer(function()
				if isOurs(d) then
					mount(d)
				end
			end)
		end
	end)
end)
