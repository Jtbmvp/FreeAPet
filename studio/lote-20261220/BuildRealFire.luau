-- Run once in Studio (Edit, command bar / execute_luau). Replaces the neon block fire in
-- Map.Interiors.CabinInterior.Fireplace with a real fire (Fire + flame/ember ParticleEmitters + flickering PointLight).
local fp = workspace.Map.Interiors.CabinInterior.Fireplace
for _, n in { "Flame", "FlameCore" } do
	local p = fp:FindFirstChild(n)
	if p then p:Destroy() end
end
local function part(name, size, cf)
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = name, true, false, false, false
	p.Size, p.CFrame = size, cf
	p.Parent = fp
	return p
end
local l = fp.Log:Clone()
l.Size = Vector3.new(3.4, 0.8, 0.8)
l.CFrame = CFrame.new(1305.75, -396.05, 3658.8) * CFrame.Angles(0, math.rad(70), math.rad(8))
l.Parent = fp
for _, lg in fp:GetChildren() do
	if lg.Name == "Log" then lg.Material = Enum.Material.Wood end
end
local bed = part("EmberBed", Vector3.new(3.6, 0.15, 1.6), CFrame.new(1305.75, -397.2, 3658.8))
bed.Material, bed.Color = Enum.Material.Neon, Color3.fromRGB(200, 60, 10)
local src = part("FireSource", Vector3.new(2.6, 0.4, 1), CFrame.new(1305.75, -396.2, 3658.8))
src.Transparency = 1
local f = Instance.new("Fire")
f.Size, f.Heat, f.Color, f.SecondaryColor = 3.2, 5, Color3.fromRGB(255, 120, 30), Color3.fromRGB(255, 40, 0)
f.Parent = src
local a = Instance.new("Attachment", src)
a.Name = "FlameAtt"
local fl = Instance.new("ParticleEmitter")
fl.Name, fl.Texture = "Flames", "rbxasset://textures/particles/fire_main.dds"
fl.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 220, 120)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 120, 30)), ColorSequenceKeypoint.new(1, Color3.fromRGB(180, 40, 10)) })
fl.LightEmission, fl.LightInfluence, fl.Rate = 1, 0, 28
fl.Lifetime, fl.Speed = NumberRange.new(0.5, 0.9), NumberRange.new(2, 3.5)
fl.SpreadAngle, fl.EmissionDirection, fl.Acceleration = Vector2.new(12, 12), Enum.NormalId.Top, Vector3.new(0, 2, 0)
fl.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.1), NumberSequenceKeypoint.new(0.6, 0.8), NumberSequenceKeypoint.new(1, 0.1) })
fl.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.7, 0.5), NumberSequenceKeypoint.new(1, 1) })
fl.RotSpeed, fl.Rotation, fl.Shape = NumberRange.new(-40, 40), NumberRange.new(0, 360), Enum.ParticleEmitterShape.Box
fl.Parent = src
local em = Instance.new("ParticleEmitter")
em.Name, em.Texture = "Embers", "rbxasset://textures/particles/sparkles_main.dds"
em.Color, em.LightEmission, em.LightInfluence, em.Rate = ColorSequence.new(Color3.fromRGB(255, 150, 50)), 1, 0, 6
em.Lifetime, em.Speed, em.SpreadAngle = NumberRange.new(0.8, 1.4), NumberRange.new(1.5, 3), Vector2.new(25, 25)
em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 0) })
em.Acceleration, em.Drag = Vector3.new(0, 1, 0), 1
em.Parent = a
local pl = Instance.new("PointLight")
pl.Name, pl.Color, pl.Brightness, pl.Range, pl.Shadows = "FireLight", Color3.fromRGB(255, 140, 60), 2.2, 18, true
pl.Parent = src
local s = Instance.new("Script")
s.Name, s.RunContext = "FireFlicker", Enum.RunContext.Client
s.Source = [[-- Client-only warm flicker for the cabin fireplace light (2026-12-20).
local light = script.Parent:WaitForChild("FireLight")
local t = 0
while script.Parent do
	t += task.wait(0.08)
	light.Brightness = 2 + math.noise(t * 3, 0.3) * 1.2 + math.random() * 0.25
	light.Range = 17 + math.noise(t * 2, 1.7) * 2
end]]
s.Parent = src
-- Door prompt lift (ProximityPromptRenderer reads PromptStudsOffset):
for _, d in workspace.Map.Interiors:GetDescendants() do
	if d:IsA("ProximityPrompt") and d.Name == "InteriorPrompt" then
		d:SetAttribute("PromptStudsOffset", Vector3.new(0, math.max(d.Parent.Size.Y / 2 + 2, 6), 0))
	end
end
