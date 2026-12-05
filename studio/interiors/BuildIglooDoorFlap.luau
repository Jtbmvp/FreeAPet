--!nonstrict
-- BuildIglooDoorFlap (2026-12-05). Run once in Studio Edit (command bar / MCP execute_luau).
-- Hide-curtain door that fills the igloo tunnel opening (7.8 wide, straight to y 52, chamfered to 54).
-- Replaces the look of the flat black Neon slab + floating blue shade strips. Purely visual:
-- no collision/query, so the IglooEntrance prompt and the entry cutscene are unchanged.
-- Idempotent: replaces SealedEntrance.DoorFlap.
local se = workspace.Map.Collision.NewMap_V6.Ice.Igloo_Mesh.SealedEntrance
local old = se:FindFirstChild("DoorFlap")
if old then old:Destroy() end
local HIDE, HIDE2 = Color3.new(0.690196, 0.517647, 0.376471), Color3.new(0.839216, 0.698039, 0.54902) -- same as the interior ExitFlap
local V = Vector3.new
local m = Instance.new("Model")
m.Name = "DoorFlap"
local function P(name, size, cf, color, mat, shape)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color = name, size, cf, color
	p.Material = mat or Enum.Material.Fabric
	if shape then p.Shape = shape end
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = m
	return p
end
local Z = 4527.1 -- 0.9 behind the tunnel's front face; the corners tuck into the chamfered snow blocks
P("Hide", V(7.95, 9.1, 0.25), CFrame.new(630, 49.55, Z), HIDE)
for _, x in { -1.3, 1.3 } do
	P("HidePanel", V(2.4, 6.2, 0.1), CFrame.new(630 + x, 48.4, Z - 0.17), HIDE2)
end
P("Slit", V(0.12, 6.4, 0.1), CFrame.new(630, 48.4, Z - 0.16), Color3.fromRGB(70, 45, 28))
P("Pole", V(8.1, 0.38, 0.38), CFrame.new(630, 52.1, Z - 0.3), Color3.fromRGB(110, 72, 42), Enum.Material.Wood, Enum.PartType.Cylinder)
for _, x in { -2.6, 2.6 } do
	P("Tie", V(0.3, 0.8, 0.12), CFrame.new(630 + x, 51.75, Z - 0.5), Color3.fromRGB(80, 52, 30), Enum.Material.Leather)
end
P("Sill", V(7.8, 0.12, 0.6), CFrame.new(630, 45.06, Z - 0.1), Color3.fromRGB(170, 190, 215), Enum.Material.SmoothPlastic)
m.Parent = se
