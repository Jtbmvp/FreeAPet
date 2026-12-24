-- Christmas Update 2026 · RESTORE (run in Studio Edit). Reverts the lobby to its pre-Christmas look.
-- Backup: ServerStorage.ChristmasBackup_20261205 (Lobby, Ground, Bases, mountain models, Lighting, LightingJSON,
-- MapV6Mood_orig) and C:\Users\duart\FreeAPet-Backups\christmas-20261205\lighting_original.json.
local n = 0
local decor = workspace.Map:FindFirstChild("ChristmasDecor")
if decor then decor:Destroy() end
for _, root in ipairs({ workspace.Map.Collision, workspace.Map.Bases }) do
	for i, d in ipairs(root:GetDescendants()) do
		if i % 5000 == 0 then task.wait() end
		local c = d:GetAttribute("XmasOrigColor")
		if c ~= nil then
			d.Color = c
			d:SetAttribute("XmasOrigColor", nil)
			n += 1
		end
	end
end
for _, name in ipairs({ "Merchant_ItemShop", "Merchant_Cosmetics" }) do
	local npc = workspace.Map.Collision.NewMap_V6.Lobby.Shops:FindFirstChild(name)
	for _, a in ipairs({ "XmasSantaHat", "XmasScarf" }) do
		local x = npc and npc:FindFirstChild(a)
		if x then x:Destroy() end
	end
end
-- Lighting: restore the lobby profile in StarterPlayerScripts.Client.MapV6Mood from the comment line above it
-- (or copy the profile from ServerStorage.ChristmasBackup_20261205.MapV6Mood_orig).
return ("restored %d parts"):format(n)
