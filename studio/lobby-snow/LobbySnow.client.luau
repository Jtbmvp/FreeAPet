--!strict
-- LobbySnow (2026-12-05). LocalScript in StarterPlayer.StarterPlayerScripts (outside Client folder).
-- Light snowfall over the Lobby: while player attribute Zone == "Base" (ZoneService), an invisible
-- client-only emitter part follows the camera 30 studs above it. Same flake look as the ice
-- island snowfall (IceAmbience / SnowFall*), lower density for mobile.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local ZONE_ID = "Base"

local part = Instance.new("Part")
part.Name = "LobbySnowEmitter"
part.Size = Vector3.new(120, 1, 120)
part.Transparency = 1
part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
part.CastShadow = false

local e = Instance.new("ParticleEmitter")
e.Name = "Snow"
e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
e.Rate = 45
e.Lifetime = NumberRange.new(8, 11)
e.Speed = NumberRange.new(4, 6)
e.EmissionDirection = Enum.NormalId.Bottom
e.SpreadAngle = Vector2.new(15, 15)
e.Acceleration = Vector3.new(1.2, -1, 0.4)
e.Size = NumberSequence.new(0.55)
e.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.1, 0.1),
	NumberSequenceKeypoint.new(0.85, 0.2),
	NumberSequenceKeypoint.new(1, 1),
})
e.Rotation = NumberRange.new(0, 360)
e.RotSpeed = NumberRange.new(-40, 40)
e.LightEmission, e.LightInfluence = 0.2, 0.6
e.Color = ColorSequence.new(Color3.new(1, 1, 1))
e.Enabled = false
e.Parent = part
part.Parent = workspace

local active = false
local function refresh()
	local now = player:GetAttribute("Zone") == ZONE_ID
	if now == active then
		return
	end
	active = now
	e.Enabled = now
	if not now then
		e:Clear()
	end
end
player:GetAttributeChangedSignal("Zone"):Connect(refresh)
refresh()

RunService.RenderStepped:Connect(function()
	if active then
		local cam = workspace.CurrentCamera
		if cam then
			local p = cam.CFrame.Position
			part.CFrame = CFrame.new(p.X, p.Y + 30, p.Z)
		end
	end
end)
