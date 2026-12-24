-- BuildGroupSign (run once in Studio Edit). Two equal lobby boards: beside the south path, seen by whoever comes back from a trip or
-- walks to the PvP portal, and by the tree, seen by players as they appear at their bases.
-- The title is the game's own "Member" tag: PlayerTagService gives it to group members when they enter the game.
-- A like can't be checked by a game and may not be paid for, so the board only asks for it.
for _, old in workspace:GetChildren() do
	if old.Name == "GroupSign" then old:Destroy() end
end
local hex = Color3.fromHex
local function build(at: CFrame) -- its front (-Z) looks where the CFrame looks
local m = Instance.new("Model")
m.Name = "GroupSign"
local function part(name, size, offset, colour, studs, collide)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color = name, size, at * offset, hex(colour)
	p.Material = Enum.Material.Plastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if studs ~= false then p.MaterialVariant = "Studs" end
	p.Anchored, p.CanCollide, p.CanTouch, p.CastShadow = true, collide == true, false, true
	p.Parent = m
	return p
end
local W, H, Y = 13, 6, 6.6
for _, x in { -W / 2 - 0.15, W / 2 + 0.15 } do
	part("Post", Vector3.new(1.1, 10.2, 1.1), CFrame.new(x, 5.1, 0), "BE543C", true, true)
	part("Foot", Vector3.new(2, 0.9, 2), CFrame.new(x, 0.45, 0), "8C8CE0", true, true)
	part("Cap", Vector3.new(1.6, 0.5, 1.6), CFrame.new(x, 10.45, 0), "FFC63A")
end
local board = part("Board", Vector3.new(W - 0.6, H, 0.6), CFrame.new(0, Y, 0), "1D1A35", false, true)
for _, y in { Y - H / 2 - 0.1, Y + H / 2 + 0.1 } do
	part("Rail", Vector3.new(W - 0.6, 0.7, 0.95), CFrame.new(0, y, 0), "FFC63A")
end
-- the blue heart of the Member title, in studs, on top
local cell = 0.52
for row, runs in { { { -3, -2 }, { 2, 3 } }, { { -4, 4 } }, { { -4, 4 } }, { { -3, 3 } }, { { -2, 2 } }, { { -1, 1 } }, { { 0, 0 } } } do
	for _, r in runs do
		local wide = r[2] - r[1] + 1
		part("Heart", Vector3.new(wide * cell * 0.72, cell * 0.8, 0.9), CFrame.new((r[1] + r[2]) / 2 * cell * 0.72, Y + H / 2 + 0.5 + (7.5 - row) * cell * 0.8, 0), if row <= 2 then "7FC0FF" else "4A9BFF")
	end
end
local FONT = Font.fromName("Montserrat", Enum.FontWeight.Heavy)
local function face(side)
	local g = Instance.new("SurfaceGui")
	g.Name, g.Face, g.SizingMode, g.PixelsPerStud = "Text", side, Enum.SurfaceGuiSizingMode.PixelsPerStud, 50
	g.LightInfluence, g.MaxDistance = 0, 220
	g.Parent = board
	local back = Instance.new("Frame")
	back.Size, back.BorderSizePixel, back.BackgroundColor3 = UDim2.fromScale(1, 1), 0, Color3.new(1, 1, 1)
	back.Parent = g
	local grad = Instance.new("UIGradient")
	grad.Rotation, grad.Color = 90, ColorSequence.new(hex("3A3470"), hex("15122A"))
	grad.Parent = back
	local function text(t, y, h, colour, stroke)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency, l.Position, l.Size, l.AnchorPoint = 1, UDim2.fromScale(0.5, y), UDim2.fromScale(0.93, h), Vector2.new(0.5, 0)
		l.FontFace, l.TextScaled, l.Text, l.TextColor3, l.RichText = FONT, true, t, hex(colour), true
		l.Parent = back
		local s = Instance.new("UIStroke")
		s.Thickness, s.Color, s.LineJoinMode = stroke, hex("0B0918"), Enum.LineJoinMode.Round
		s.Parent = l
		return l
	end
	text("Having fun? Leave a LIKE!", 0.07, 0.19, "FFFFFF", 4)
	text("JOIN THE GROUP", 0.29, 0.33, "FFD23C", 7)
	text('and get the <font color="#5AA9FF">[💙 Member]</font> title', 0.68, 0.2, "FFFFFF", 4)
end
face(Enum.NormalId.Front)
face(Enum.NormalId.Back)
m.PrimaryPart = board
m.Parent = workspace
return m
end
build(CFrame.lookAt(Vector3.new(624.5, 0, 3644), Vector3.new(640, 0, 3668)))
build(CFrame.lookAt(Vector3.new(611, 0, 3514), Vector3.new(608, 0, 3480)))
