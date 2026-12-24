--!nocheck
-- BuildCapsuleModels.luau — run in Studio (Edit, command bar or MCP execute_luau).
-- Recreates the 6 themed capsules from ReplicatedStorage.Assets.BattleCapsule (the original is only cloned,
-- never changed) into ReplicatedStorage.Assets.Capsules: FrostCapsule, SandCapsule, LeafCapsule,
-- RoyalCapsule, QuickCapsule, ChristmasCapsule, TimerCapsule, LastChanceCapsule. Same rig, PrimaryPart, Motor6Ds, clip data and part names;
-- themed parts are extra MeshParts jointed (Motor6D) to jnt_root / jnt_lid / jnt_dial so the Open/Close/
-- Throw/Shake/Lock clips move them with the shell.
-- Meshes: modelled in Blender (FreeAPet-mm/assets/capsules/make_capsule_parts.py -> capsule_parts.fbx,
-- uploaded as Model 119643076267680, group jot4b Productions). Visual only: no gameplay data here
-- (rule: capsules never change the pet nor give bonuses; types only differ in catch chance and visuals).

local AssetService = game:GetService("AssetService")
local RS = game:GetService("ReplicatedStorage")

local SRC = RS.Assets.BattleCapsule
local RIG = "PetBattles models_rig_pet_capsule_rig"

-- mesh id, Blender dims {x,y,z}, Blender bbox centre {x,y,z}; Roblox = (x, z, -y)
local MESH = {
	Badge_Disc = { 128786982801296, { 0.43, 0.06, 0.43 }, { 0, 0, 0 } },
	Badge_Rim = { 79413390773336, { 0.47, 0.03, 0.47 }, { 0, -0.035, 0 } },
	Frost_Emblem = { 117757397289841, { 0.4061, 0.07, 0.44 }, { 0, 0, 0 } },
	Frost_Crystals = { 81718370022433, { 0.3425, 0.3449, 0.4448 }, { 0.0116, -0.0013, 0.1976 } },
	Frost_Icicles = { 80669213025211, { 1.441, 1.44, 0.295 }, { 0, 0, -0.1325 } },
	Sand_Emblem = { 103853976071039, { 0.42, 0.1, 0.4181 }, { 0, 0, 0.0641 } },
	Sand_Pyramid = { 86308273737467, { 0.34, 0.34, 0.28 }, { 0, 0, 0.14 } },
	Sand_PyramidCap = { 123269749074041, { 0.14, 0.14, 0.09 }, { 0, 0, 0.045 } },
	Sand_Band = { 132882531973939, { 1.49, 1.49, 0.12 }, { 0, 0, 0.06 } },
	Sand_Glyphs = { 135923300317675, { 1.54, 1.54, 0.07 }, { 0, 0, 0.06 } },
	Leaf_Emblem = { 107089223061226, { 0.2172, 0.08, 0.4177 }, { 0.0045, 0, -0.0397 } },
	Leaf_EmblemVein = { 78049508670659, { 0.1621, 0.02, 0.2881 }, { 0.0052, -0.04, 0 } },
	Leaf_Sprout = { 93000374876144, { 0.5776, 0.05, 0.3165 }, { -0.0253, 0, 0.1558 } },
	Leaf_Vine = { 110799763530589, { 1.2825, 1.2751, 0.7071 }, { -0.0059, 0.0087, 0.35 } },
	Leaf_VineLeaves = { 87227259550020, { 1.3365, 1.3326, 0.6421 }, { 0.0526, -0.014, 0.3841 } },
	Royal_Emblem = { 74841583349210, { 0.4409, 0.12, 0.302 }, { 0, 0, 0.041 } },
	Royal_EmblemGem = { 134938692344834, { 0.09, 0.065, 0.09 }, { 0, -0.0075, 0 } },
	Royal_Gem = { 77012958606875, { 0.26, 0.26, 0.21 }, { 0, 0, -0.035 } },
	Royal_Coronet = { 140721980292618, { 0.78, 0.78, 0.237 }, { 0, 0, 0.1185 } },
	Quick_Emblem = { 117606273746861, { 0.21, 0.1, 0.38 }, { 0.005, 0, 0 } },
	Quick_Wings = { 79681648255318, { 1.69, 0.612, 0.51 }, { 0, 0.256, 0.085 } },
	Quick_Stripes = { 78389408255816, { 1.4235, 0.4791, 0.225 }, { 0, -0.465, 0.1125 } },
	Xmas_Star = { 70682803520122, { 0.2853, 0.08, 0.2714 }, { 0, 0, 0.0143 } },
	Xmas_Holly = { 119358202827249, { 0.4356, 0.07, 0.2159 }, { 0, 0, -0.01 } },
	Xmas_Berries = { 76423148210159, { 0.17, 0.09, 0.155 }, { 0, -0.04, -0.0025 } },
	Xmas_BandRed = { 90823455678506, { 1.49, 1.49, 0.13 }, { 0, 0, 0.065 } },
	Xmas_BandWhite = { 114392105981884, { 1.49, 1.49, 0.13 }, { 0, 0, 0.065 } },
	-- batch 2: make_capsule_parts2.py -> capsule_parts2.fbx, Model 94670447404413
	Timer_Emblem = { 127127630633056, { 0.38, 0.06, 0.38 }, { 0, -0.005, 0 } },
	Timer_Hands = { 139440486530988, { 0.2203, 0.04, 0.1024 }, { 0.0161, -0.04, 0.0274 } },
	Timer_HourglassFrame = { 102891108916949, { 0.22, 0.22, 0.37 }, { 0, 0, 0.185 } },
	Timer_HourglassGlass = { 121006806915686, { 0.15, 0.15, 0.27 }, { 0, 0, 0.165 } },
	Timer_HourglassSand = { 136000022589543, { 0.124, 0.124, 0.22 }, { 0, 0, 0.145 } },
	Last_Emblem = { 91713735045354, { 0.488, 0.1, 0.419 }, { 0, 0, -0.037 } },
	Last_HPFrame = { 138835521880876, { 0.36, 0.05, 0.175 }, { 0, 0, 0.0875 } },
	Last_HPFill = { 110650461378087, { 0.06, 0.02, 0.05 }, { -0.126, -0.015, 0.12 } },
}

local SHELL = { "pet_capsule_body", "lid_armor", "handle" }
local DARK = { "pet_capsule_body2", "front_plate", "struts", "lid_collar", "lid_underside", "lid_window", "lid_arrow",
	"lid_cap", "hinge", "dial_hub", "dial_teeth", "latch_L", "latch_R", "latch_knuckle_L", "latch_knuckle_R" }
local ACCENT = { "front_arrow", "chamber_top_rim", "floor_ring", "base_glow", "holo_paw", "lid_glow", "dial_ring",
	"latch_glow_L", "latch_glow_R" }
local GLASS = { "chamber_glass", "chamber_glass_inner", "chamber_top", "chamber_floor" }

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local BADGE = Vector3.new(0, 1.53, 0.775) -- round button on the lid front, over lid_window
local BADGE_S = 0.85
local EMBLEM = Vector3.new(0, 1.53, 0.83)
local TOP = Vector3.new(0, 1.87, 0) -- top of the dial

-- part = {mesh, anchor (where the Blender origin lands), scale, color, material, joint, transparency?}
local THEMES = {
	{ name = "FrostCapsule", type = "Frost", biome = "Ice",
		shell = rgb(226, 242, 255), dark = rgb(64, 118, 176), accent = rgb(130, 228, 255), glass = rgb(165, 225, 255),
		badge = rgb(52, 104, 168),
		parts = {
			{ "Frost_Emblem", EMBLEM, 0.78, rgb(248, 252, 255), "SmoothPlastic", "jnt_lid" },
			{ "Frost_Crystals", TOP, 0.9, rgb(150, 215, 255), "Ice", "jnt_dial", 0.15 },
			{ "Frost_Icicles", Vector3.new(0, 1.37, 0), 1.07, rgb(200, 238, 255), "Ice", "jnt_lid" },
		} },
	{ name = "SandCapsule", type = "Sand", biome = "Desert",
		shell = rgb(232, 200, 138), dark = rgb(170, 88, 52), accent = rgb(255, 188, 56), glass = rgb(255, 212, 130),
		badge = rgb(36, 92, 176),
		parts = {
			{ "Sand_Emblem", EMBLEM - Vector3.new(0, 0.04, 0), 0.78, rgb(255, 200, 70), "SmoothPlastic", "jnt_lid" },
			{ "Sand_Pyramid", TOP, 0.9, rgb(214, 168, 98), "SmoothPlastic", "jnt_dial" },
			{ "Sand_PyramidCap", TOP + Vector3.new(0, 0.252, 0), 0.9, rgb(255, 196, 60), "Neon", "jnt_dial" },
			{ "Sand_Band", Vector3.new(0, 0.36, 0), 1, rgb(240, 180, 50), "SmoothPlastic", "jnt_root" },
			{ "Sand_Glyphs", Vector3.new(0, 0.36, 0), 1, rgb(36, 92, 176), "SmoothPlastic", "jnt_root" },
		} },
	{ name = "LeafCapsule", type = "Leaf", biome = "Forest",
		shell = rgb(118, 188, 78), dark = rgb(118, 80, 48), accent = rgb(172, 255, 108), glass = rgb(175, 240, 145),
		darkMaterial = "Wood", badge = rgb(104, 70, 42),
		parts = {
			{ "Leaf_Emblem", EMBLEM + Vector3.new(0, 0.03, 0), 0.8, rgb(84, 178, 62), "SmoothPlastic", "jnt_lid" },
			{ "Leaf_EmblemVein", EMBLEM + Vector3.new(0, 0.03, 0), 0.8, rgb(215, 255, 160), "SmoothPlastic", "jnt_lid" },
			{ "Leaf_Sprout", TOP, 0.75, rgb(86, 168, 58), "SmoothPlastic", "jnt_dial" },
			{ "Leaf_Vine", Vector3.new(0, 0.62, 0), 1, rgb(92, 118, 46), "SmoothPlastic", "jnt_root" },
			{ "Leaf_VineLeaves", Vector3.new(0, 0.62, 0), 1, rgb(96, 182, 66), "SmoothPlastic", "jnt_root" },
		} },
	{ name = "RoyalCapsule", type = "Royal", biome = "Forgotten Kingdom",
		-- dark, aged look for the foggy abandoned kingdom (user feedback 2026-12-13)
		shell = rgb(52, 26, 74), dark = rgb(22, 16, 28), accent = rgb(150, 105, 45), glass = rgb(110, 90, 140),
		handle = rgb(140, 100, 50), badge = rgb(22, 16, 28),
		parts = {
			{ "Royal_Emblem", EMBLEM - Vector3.new(0, 0.02, 0), 0.78, rgb(166, 124, 58), "SmoothPlastic", "jnt_lid" },
			{ "Royal_EmblemGem", Vector3.new(0, 1.444, 0.89), 1, rgb(120, 30, 50), "SmoothPlastic", "jnt_lid" },
			{ "Royal_Coronet", Vector3.new(0, 1.8, 0), 1, rgb(150, 110, 52), "SmoothPlastic", "jnt_dial" },
			{ "Royal_Gem", Vector3.new(0, 2.02, 0), 1, rgb(95, 60, 120), "Glass", "jnt_dial", 0.1 },
		} },
	-- red lid / white body (user feedback 2026-12-13)
	{ name = "QuickCapsule", type = "Quick", biome = nil,
		shell = rgb(220, 30, 36), dark = rgb(36, 36, 44), accent = rgb(255, 90, 70), glass = rgb(255, 215, 210),
		body = rgb(248, 248, 248), handle = rgb(248, 248, 248), badge = rgb(248, 248, 248),
		parts = {
			{ "Quick_Emblem", EMBLEM, 0.85, rgb(220, 30, 36), "SmoothPlastic", "jnt_lid" },
			{ "Quick_Wings", Vector3.new(0, 1.42, 0.05), 1, rgb(250, 250, 250), "SmoothPlastic", "jnt_lid" },
			-- Quick_Stripes (mesh kept in the FBX) clipped into the base bulge; left out on purpose
		} },
	{ name = "ChristmasCapsule", type = "Christmas", biome = nil,
		shell = rgb(206, 28, 40), dark = rgb(26, 108, 58), accent = rgb(255, 228, 150), glass = rgb(205, 255, 222),
		body = rgb(248, 248, 248), handle = rgb(248, 248, 248), badge = rgb(248, 248, 248),
		parts = {
			{ "Xmas_Holly", EMBLEM, 0.8, rgb(30, 140, 60), "SmoothPlastic", "jnt_lid" },
			{ "Xmas_Berries", EMBLEM, 0.8, rgb(235, 22, 34), "SmoothPlastic", "jnt_lid" },
			{ "Xmas_Star", Vector3.new(0, 2.02, 0), 1, rgb(255, 214, 72), "Neon", "jnt_dial" },
			{ "Xmas_BandRed", Vector3.new(0, 0.36, 0), 1, rgb(214, 30, 42), "SmoothPlastic", "jnt_root" },
			{ "Xmas_BandWhite", Vector3.new(0, 0.36, 0), 1, rgb(250, 250, 250), "SmoothPlastic", "jnt_root" },
		} },
	-- catch chance rises each turn (mechanic later): clock face + hourglass
	{ name = "TimerCapsule", type = "Timer", biome = nil,
		shell = rgb(36, 160, 165), dark = rgb(150, 162, 172), accent = rgb(110, 255, 225), glass = rgb(170, 240, 235),
		badge = rgb(245, 248, 250),
		parts = {
			{ "Timer_Emblem", EMBLEM, 0.95, rgb(44, 58, 70), "SmoothPlastic", "jnt_lid" },
			{ "Timer_Hands", EMBLEM, 0.95, rgb(28, 34, 40), "SmoothPlastic", "jnt_lid" },
			{ "Timer_HourglassFrame", TOP, 0.9, rgb(170, 180, 190), "SmoothPlastic", "jnt_dial" },
			{ "Timer_HourglassGlass", TOP, 0.9, rgb(210, 245, 255), "Glass", "jnt_dial", 0.35 },
			{ "Timer_HourglassSand", TOP, 0.9, rgb(240, 200, 110), "SmoothPlastic", "jnt_dial" },
		} },
	-- huge catch chance under 10% HP (mechanic later): wine/maroon + crimson (two reds), cracked heart, low-HP bar
	{ name = "LastChanceCapsule", type = "LastChance", biome = nil,
		shell = rgb(110, 16, 34), dark = rgb(58, 8, 18), accent = rgb(255, 28, 48), glass = rgb(190, 50, 60),
		badge = rgb(58, 8, 18),
		parts = {
			{ "Last_Emblem", EMBLEM, 0.7, rgb(232, 30, 50), "SmoothPlastic", "jnt_lid" },
			{ "Last_HPFrame", TOP, 1, rgb(76, 26, 34), "SmoothPlastic", "jnt_dial" },
			{ "Last_HPFill", TOP, 1, rgb(255, 30, 40), "Neon", "jnt_dial" },
		} },
}

local folder = RS.Assets:FindFirstChild("Capsules") or Instance.new("Folder")
folder.Name = "Capsules"
folder.Parent = RS.Assets

local function paint(rig, names, color, material)
	for _, n in names do
		local p = rig:FindFirstChild(n)
		if p then
			p.Color = color
			if material then p.Material = Enum.Material[material] end
		end
	end
end

local function addPart(model, rig, key, anchor, s, color, mat, joint, tr)
	local m = MESH[key]
	local ref = rig.front_plate
	local mp = AssetService:CreateMeshPartAsync("rbxassetid://" .. m[1], {
		CollisionFidelity = Enum.CollisionFidelity.Box,
		RenderFidelity = Enum.RenderFidelity.Precise,
	})
	mp.Name = key
	mp.Size = Vector3.new(m[2][1], m[2][3], m[2][2]) * s
	mp.CFrame = CFrame.new(anchor + Vector3.new(m[3][1], m[3][3], -m[3][2]) * s)
	mp.Color = color
	mp.Material = Enum.Material[mat]
	mp.Transparency = tr or 0
	for _, prop in { "Anchored", "CanCollide", "CanTouch", "CanQuery", "CastShadow", "Massless" } do
		mp[prop] = ref[prop]
	end
	local j = model:FindFirstChild(joint) or rig:FindFirstChild(joint)
	local motor = Instance.new("Motor6D")
	motor.Name = key .. "Motor6D"
	motor.Part0 = j
	motor.Part1 = mp
	motor.C0 = j.CFrame:ToObjectSpace(mp.CFrame)
	motor.Parent = mp
	mp.Parent = rig
	return mp
end

assert(SRC:GetPivot().Position.Magnitude < 1e-3, "BattleCapsule is expected at the origin")
for _, th in THEMES do
	local old = folder:FindFirstChild(th.name)
	if old then old:Destroy() end
	local model = SRC:Clone()
	model.Name = th.name
	local rig = model[RIG]
	paint(rig, SHELL, th.shell)
	paint(rig, DARK, th.dark, th.darkMaterial)
	paint(rig, ACCENT, th.accent)
	paint(rig, GLASS, th.glass)
	if th.body then rig.pet_capsule_body.Color = th.body end
	if th.handle then rig.handle.Color = th.handle end
	if th.darkMaterial then -- only the big pieces get wood grain
		for _, n in { "dial_teeth", "lid_arrow", "latch_knuckle_L", "latch_knuckle_R", "front_plate" } do
			rig[n].Material = Enum.Material.SmoothPlastic
		end
	end
	-- round emblem button (disc + Neon rim in the accent colour)
	addPart(model, rig, "Badge_Disc", BADGE, BADGE_S, th.badge, "SmoothPlastic", "jnt_lid")
	addPart(model, rig, "Badge_Rim", BADGE, BADGE_S, th.accent, "Neon", "jnt_lid")
	for _, def in th.parts do
		addPart(model, rig, table.unpack(def))
	end
	if th.name == "ChristmasCapsule" then
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 220, 140)
		light.Brightness = 0.8
		light.Range = 5
		light.Parent = rig.Xmas_Star
	end
	model:SetAttribute("CapsuleType", th.type)
	model:SetAttribute("CapsuleBiome", th.biome)
	model:SetAttribute("CapsuleVisualOnly", true)
	model:SetAttribute("CapsuleBuiltFrom", "BattleCapsule")
	model.Parent = folder
end

return "built " .. #folder:GetChildren() .. " capsules in " .. folder:GetFullName()
