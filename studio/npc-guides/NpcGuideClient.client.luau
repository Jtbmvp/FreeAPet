--!nonstrict
-- StarterPlayerScripts.NpcGuideClient (2026-12-18): a soft vertical light beam over each biome's outdoor story NPC,
-- so new players find them from afar: Fisherman (forest, green), Thirsty Man (desert, gold), Ice Fisherman (ice,
-- icy blue), Old Man (Forgotten Kingdom, purple). Shown only while that NPC is not met yet: the server-set player
-- attribute NpcMet_<key> (ServerScriptService.NpcMet, saved as data.npcMet). Hidden for good after the first talk.
-- Client-only and cheap: one invisible anchored part + 2 Beams per NPC, no lights; fades when you are close.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer

local GUIDES = {
	{ key = "Fisher", model = "Gui", color = Color3.fromRGB(110, 255, 140) },
	{ key = "Thirsty", model = "Thirsty Man", color = Color3.fromRGB(255, 200, 80) },
	{ key = "IceFisher", model = "FisherMan", color = Color3.fromRGB(130, 210, 255) },
	{ key = "OldMan", model = "OldMan", color = Color3.fromRGB(185, 110, 255) },
}
local HEIGHT = 80 -- beam length above the head
local START = 3 -- gap between the head and the beam's foot

local folder = Instance.new("Folder")
folder.Name = "NpcGuides"
folder.Parent = Workspace

type Guide = { part: BasePart, head: BasePart, outer: Beam, core: Beam, key: string, shown: boolean }
local guides: { Guide } = {}

local function seq(a: number, b: number, c: number): NumberSequence
	a, b = math.clamp(a, 0, 1), math.clamp(b, 0, 1)
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(0.25, b), NumberSequenceKeypoint.new(1, c) })
end

local function beam(part: BasePart, a0: Attachment, a1: Attachment, color: Color3, w0: number, w1: number): Beam
	local b = Instance.new("Beam")
	b.Attachment0, b.Attachment1 = a0, a1
	b.Color = ColorSequence.new(color)
	b.Width0, b.Width1 = w0, w1
	b.FaceCamera = true
	b.LightEmission = 0.6
	b.Brightness = 3
	b.LightInfluence = 0
	b.Segments = 1
	b.Enabled = false
	b.Parent = part
	return b
end

local function build(spec)
	local model = Workspace:WaitForChild(spec.model, 120)
	local head = model and model:WaitForChild("Head", 30)
	if not (head and head:IsA("BasePart")) then
		warn(`[NpcGuide] {spec.model} not found`)
		return
	end
	local part = Instance.new("Part")
	part.Name = "Guide_" .. spec.key
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.Transparency = 1
	part.Size = Vector3.new(0.2, 0.2, 0.2)
	part.CFrame = CFrame.new(head.Position + Vector3.new(0, START, 0))
	part.Parent = folder
	local a0 = Instance.new("Attachment")
	a0.Parent = part
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, HEIGHT, 0)
	a1.Parent = part
	local g: Guide = {
		part = part,
		head = head,
		key = spec.key,
		shown = false,
		outer = beam(part, a0, a1, spec.color, 4, 8),
		core = beam(part, a0, a1, spec.color:Lerp(Color3.new(1, 1, 1), 0.55), 1.2, 2.4),
	}
	local attr = "NpcMet_" .. spec.key
	local function refresh()
		g.shown = player:GetAttribute(attr) == false -- nil = not synced yet: stay hidden, no flash for veterans
		g.outer.Enabled, g.core.Enabled = g.shown, g.shown
	end
	player:GetAttributeChangedSignal(attr):Connect(refresh)
	refresh()
	table.insert(guides, g)
end

for _, spec in GUIDES do
	task.spawn(build, spec)
end

-- gentle pulse + fade near the NPC (so it never sits in the dialogue shot), ~15 Hz
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 1 / 15 then
		return
	end
	acc = 0
	local camPos = Workspace.CurrentCamera.CFrame.Position
	local pulse = 0.06 * math.sin(os.clock() * 2.2)
	for _, g in guides do
		if not g.shown or not g.head.Parent then
			continue
		end
		local foot = g.head.Position + Vector3.new(0, START, 0)
		if (g.part.Position - foot).Magnitude > 0.5 then
			g.part.CFrame = CFrame.new(foot)
		end
		local near = math.clamp(((camPos - foot).Magnitude - 12) / 25, 0, 1) -- 0 right next to him, 1 from 37 studs
		local fade = 1 - near
		g.outer.Transparency = seq(0.5 + pulse + 0.45 * fade, 0.62 + pulse + 0.35 * fade, 1)
		g.core.Transparency = seq(0.2 + pulse + 0.75 * fade, 0.45 + pulse + 0.5 * fade, 1)
	end
end)
