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

local mounted: { [ProximityPrompt]: boolean } = {}

local function isOurs(inst: Instance): boolean
	return inst:IsA("ProximityPrompt")
		and inst.Style == Enum.ProximityPromptStyle.Default
		and inst:IsDescendantOf(workspace)
end

local function mount(prompt: ProximityPrompt)
	if mounted[prompt] or not renderer then
		return
	end
	local ok, ready = pcall(renderer.Mount, prompt)
	if ok and ready == true then
		mounted[prompt] = true
		prompt.Style = Enum.ProximityPromptStyle.Custom
		prompt.Destroying:Connect(function()
			mounted[prompt] = nil
			pcall(renderer.Unmount, prompt)
		end)
	else
		pcall(renderer.Unmount, prompt)
		prompt.Style = Enum.ProximityPromptStyle.Default
	end
end

-- Prompts stream in and out (StreamingEnabled), so mount whenever one is about to be shown.
local ProximityPromptService = game:GetService("ProximityPromptService")
ProximityPromptService.PromptShown:Connect(function(prompt)
	if isOurs(prompt) and not mounted[prompt] and renderer then
		mount(prompt)
		-- The first Shown fired before the renderer was installed: re-show it once.
		if mounted[prompt] then
			prompt.Enabled = false
			prompt.Enabled = true
		end
	end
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
