--!nonstrict
-- BuildIglooDoorDark (2026-12-05, v2). Run once in Studio Edit (command bar / MCP execute_luau).
-- The igloo doorway is simply a flat, fully black wall (black Neon: unlit, no sky tint).
-- Removes the old DoorFlap and the previous DarkTunnel (snow-to-black fade).
-- Purely visual (no collision/query/touch): IglooEntrance prompt and enter cutscene unchanged.
-- Idempotent: replaces SealedEntrance.BlackWall.
local se = workspace.Map.Collision.NewMap_V6.Ice.Igloo_Mesh.SealedEntrance
for _, n in { "DoorFlap", "DarkTunnel", "BlackWall" } do
	local o = se:FindFirstChild(n)
	if o then o:Destroy() end
end
local p = Instance.new("Part")
p.Name = "BlackWall"
p.Size = Vector3.new(8.4, 10, 0.2)
p.CFrame = CFrame.new(630, 49.6, 4526.7)
p.Color, p.Material, p.Reflectance, p.CastShadow = Color3.new(0, 0, 0), Enum.Material.Neon, 0, false
p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
p.Parent = se
