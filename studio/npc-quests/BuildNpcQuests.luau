--!nonstrict
-- BuildNpcQuests (MIDAS, 2026-11-29; NPCs updated 2026-12-05). Run once in Studio Edit (command bar / MCP
-- execute_luau) to (re)create everything the NPC quests need besides the scripts:
--   ReplicatedStorage.NpcQuests.Remotes (Dialog, Action, State, Ready)
--   Workspace.Map.Interiors.<Castle|Cabin|Pyramid>Interior.QuestNpc (igloo: BuildMrFrost.luau)
--   Workspace.NpcQuestItems.{SpiritFlame(4), GoldenScarab(5)} (Frost Crystals removed 2026-12-18)
-- Scripts (same folder): QuestData -> ReplicatedStorage.NpcQuests.QuestData,
-- NpcQuestServer -> ServerScriptService, NpcQuestClient -> StarterPlayerScripts.
-- Idempotent: replaces its own objects only.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local V = Vector3.new
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local function R(x, y, z) return CFrame.Angles(math.rad(x or 0), math.rad(y or 0), math.rad(z or 0)) end
local DARK = rgb(25, 27, 35)

-------------------------------------------------------------------- remotes
local folder = RS:FindFirstChild("NpcQuests") or Instance.new("Folder")
folder.Name = "NpcQuests"
folder.Parent = RS
local remotes = folder:FindFirstChild("Remotes") or Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = folder
for _, n in { "Dialog", "Action", "State", "Ready" } do
	if not remotes:FindFirstChild(n) then
		local e = Instance.new("RemoteEvent")
		e.Name = n
		e.Parent = remotes
	end
end

-------------------------------------------------------------------- NPCs
local I = workspace.Map.Interiors
local METAL = Enum.Material.Metal

-- 2026-12-05: Castle/Cabin/Pyramid use the owner's own NPC models (R6, made in Studio),
-- not built here. adopt() keeps an existing QuestNpc; if it is missing it restores the
-- owner's model from ServerStorage.NpcBackup_20261205.<Name>_UserOriginalPlacement and
-- moves it to the quest spot. The old built R15 rigs live in that backup folder too
-- (<Name>_OurOldQuestNpc). The igloo NPC is now a snowman (Mr. Frost), built below.
local BACKUP = game:GetService("ServerStorage"):FindFirstChild("NpcBackup_20261205")
local function feetY(m)
	local y = math.huge
	for _, n in { "Left Leg", "Right Leg", "LeftFoot", "RightFoot" } do
		local p = m:FindFirstChild(n)
		if p then y = math.min(y, p.Position.Y - p.Size.Y / 2) end
	end
	return y
end
local function adopt(room, userName, title, accent, pos, lookAt, backup, srcName)
	local m = room:FindFirstChild("QuestNpc")
	if m and m:GetAttribute("NpcSource") == "UserModel" then
		return m
	end
	local bk = backup or BACKUP
	local src = bk and bk:FindFirstChild(srcName or (userName .. "_UserOriginalPlacement"))
	if not src then
		warn(`[BuildNpcQuests] owner model {userName} not found; leaving {room.Name}.QuestNpc as is`)
		return m
	end
	if m then m:Destroy() end
	m = src:Clone()
	m.Name = "QuestNpc"
	m:SetAttribute("NpcSource", "UserModel")
	m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	m:PivotTo(CFrame.lookAt(pos, V(lookAt.X, pos.Y, lookAt.Z)))
	m:PivotTo(m:GetPivot() + V(0, pos.Y - feetY(m), 0))
	m.HumanoidRootPart.Anchored = true
	local h = m:FindFirstChildOfClass("Humanoid")
	h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	local np = m.Head:FindFirstChild("Nameplate")
	if np then np:Destroy() end -- NPCs have no nameplates (2026-12-13)
	m.Parent = room
	return m
end
-- Igloo: Mr. Frost, the snow biome villain (2026-12-18). Built by BuildMrFrost.luau (model + lair), not here.


adopt(I.CastleInterior, "Sir Gareth", "Ghost Knight", rgb(160, 240, 255), V(-83.5, -399.445, 3551), V(-121, 0, 3551))
adopt(I.CabinInterior, "Bram", "Lumberjack", rgb(127, 228, 108), V(1320.25, -398.15, 3656.975), V(1313, 0, 3643.2))
-- Pyramid (2026-12-18): the owner's Mummy replaced Dr. Amira (same Golden Scarabs quest, id "Pyramid").
-- Dr. Amira is kept in ServerStorage.NpcBackup_20261218.DrAmira_QuestNpc and is not rebuilt.
adopt(I.PyramidInterior, "Old Mummy", "Tomb Guardian", rgb(255, 210, 60), V(1378, -396.872, 4397.2), V(1378, 0, 4414.6),
	game:GetService("ServerStorage"):FindFirstChild("NpcBackup_20261218"), "Mummy_UserOriginalPlacement")


-------------------------------------------------------------------- quest items
local function IP(parent, name, size, cf, color, opts)
	opts = opts or {}
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color = name, size, cf, color
	p.Material, p.Transparency = opts.mat or Enum.Material.Plastic, opts.tr or 0
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = opts.collide or false, opts.collide or false, false
	p.Parent = parent
	return p
end
local function sparkle(parent, color)
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(color)
	pe.Size, pe.Transparency = NumberSequence.new(0.35, 0), NumberSequence.new(0.2, 1)
	pe.Lifetime, pe.Rate, pe.Speed = NumberRange.new(0.8, 1.5), 5, NumberRange.new(0.5, 1.2)
	pe.SpreadAngle, pe.LightEmission, pe.Parent = Vector2.new(180, 180), 1, parent
end
-- Ground points sampled by raycast on each island (open sky, flat, spread out).
local SETS = {
	SpiritFlame = { V(-70.1, 70, 3657.1), V(-79.7, 70, 3442.9), V(-157, 70, 3657.1), V(-166.7, 70, 3454.8) },
	GoldenScarab = { V(1466.2, -15, 4367), V(1466.2, -15, 4581.2), V(1456.4, -14.6, 4474.1), V(1368.2, -15, 4605), V(1329, -15, 4367) },
}
local META = { SpiritFlame = { "Light", "Spirit Brazier" }, GoldenScarab = { "Pick up", "Golden Scarab" } }
local root = workspace:FindFirstChild("NpcQuestItems")
if root then root:Destroy() end
root = Instance.new("Folder")
root.Name = "NpcQuestItems"
for setName, list in SETS do
	local set = Instance.new("Folder")
	set.Name = setName
	set.Parent = root
	for i, g in list do
		local m = Instance.new("Model")
		m.Name = setName .. "_" .. i
		m:SetAttribute("ItemIndex", i)
		m:SetAttribute("QuestItem", setName)
		local hit = IP(m, "Hit", V(3, 4, 3), CFrame.new(g + V(0, 2, 0)), Color3.new(1, 1, 1), { tr = 1 })
		local pr = Instance.new("ProximityPrompt")
		pr.ActionText, pr.ObjectText = META[setName][1], META[setName][2]
		pr.HoldDuration, pr.MaxActivationDistance, pr.RequiresLineOfSight = 0.4, 10, false
		pr.KeyboardKeyCode = Enum.KeyCode.E
		pr.Parent = hit
		if setName == "GoldenScarab" then
			IP(m, "SandMound", V(2.4, 0.5, 2.4), CFrame.new(g + V(0, 0.2, 0)), rgb(230, 200, 140))
			local spin = Instance.new("Model")
			spin.Name = "Spin"
			spin.Parent = m
			local c = CFrame.new(g + V(0, 1.4, 0))
			local shell = IP(spin, "Shell", V(1.1, 0.6, 1.3), c, rgb(255, 195, 50), { mat = Enum.Material.Metal })
			IP(spin, "Dome", V(0.9, 0.25, 1.1), c * CFrame.new(0, 0.4, 0.05), rgb(255, 215, 90), { mat = Enum.Material.Metal })
			IP(spin, "Head", V(0.6, 0.4, 0.4), c * CFrame.new(0, 0, -0.82), rgb(230, 165, 30), { mat = Enum.Material.Metal })
			IP(spin, "Gem", V(0.25, 0.25, 0.1), c * CFrame.new(0, 0.42, -0.4), rgb(40, 200, 190), { mat = Enum.Material.Neon })
			spin.PrimaryPart = shell
			local l = Instance.new("PointLight")
			l.Color, l.Brightness, l.Range, l.Parent = rgb(255, 210, 90), 0.6, 9, shell
			sparkle(shell, rgb(255, 225, 120))
		else -- SpiritFlame brazier; the flame is shown per player by the client
			local stone, dark = rgb(120, 115, 135), rgb(80, 76, 95)
			IP(m, "Base", V(2.6, 0.6, 2.6), CFrame.new(g + V(0, 0.3, 0)), dark, { collide = true })
			IP(m, "Pillar", V(1.5, 3, 1.5), CFrame.new(g + V(0, 2.1, 0)), stone, { collide = true })
			IP(m, "Bowl", V(2.6, 0.6, 2.6), CFrame.new(g + V(0, 3.9, 0)), dark, { collide = true })
			for _, o in { V(1.15, 0, 0), V(-1.15, 0, 0), V(0, 0, 1.15), V(0, 0, -1.15) } do
				IP(m, "Rim", V(o.X ~= 0 and 0.3 or 2.6, 0.5, o.Z ~= 0 and 0.3 or 2.6), CFrame.new(g + V(0, 4.45, 0) + o), stone)
			end
			IP(m, "Moss", V(1.52, 0.3, 1.52), CFrame.new(g + V(0, 1.0, 0)), rgb(120, 160, 110))
			local flame = Instance.new("Model")
			flame.Name = "Flame"
			flame.Parent = m
			local f = IP(flame, "Core", V(1, 1.4, 1), CFrame.new(g + V(0, 4.9, 0)) * R(0, 45, 0), rgb(130, 240, 255), { mat = Enum.Material.Neon, tr = 0.15 })
			local fire = Instance.new("Fire")
			fire.Color, fire.SecondaryColor, fire.Size, fire.Heat, fire.Enabled = rgb(120, 230, 255), rgb(200, 250, 255), 4, 8, false
			fire.Parent = f
			local l = Instance.new("PointLight")
			l.Color, l.Brightness, l.Range, l.Enabled, l.Parent = rgb(130, 235, 255), 1, 14, false, f
			hit.Size, hit.CFrame = V(4, 6, 4), CFrame.new(g + V(0, 3, 0))
		end
		m.PrimaryPart = hit
		m.Parent = set
	end
end
root.Parent = workspace
print("[BuildNpcQuests] done")
