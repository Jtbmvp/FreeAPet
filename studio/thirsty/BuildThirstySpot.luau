-- Run once in Studio (Edit, command bar / MCP), 2026-12-15: seats the Thirsty Man (Workspace["Thirsty Man"])
-- on the desert sand where the user placed him, adds the sandstone rock he leans on and his canteen
-- (Workspace.ThirstyManSpot), and creates the remotes for him and for the shared Traveler's Shop.
-- His pose itself is client-side (ThirstyManClient). Original pivot kept in the attribute OriginalPivot.
local RS = game:GetService("ReplicatedStorage")
local m = workspace["Thirsty Man"]
local hrp = m.HumanoidRootPart
local GROUND = -14.666 -- Desert ConnectedSandCourse top under him
if m:GetAttribute("OriginalPivot") == nil then
	m:SetAttribute("OriginalPivot", m:GetPivot())
end
local p = hrp.Position
local rootCF = CFrame.lookAt(Vector3.new(p.X, GROUND + 1.45, p.Z), Vector3.new(p.X, GROUND + 1.45, p.Z - 1))
m:PivotTo(m:GetPivot() * hrp.CFrame:Inverse() * rootCF)
hrp.Anchored = true
for _, d in m:GetDescendants() do
	if d:IsA("BasePart") then
		d.CanCollide = false
	end
end
m.Humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- no NPC name
m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- client needs the joints

local old = workspace:FindFirstChild("ThirstyManSpot")
if old then
	old:Destroy()
end
local spotModel = Instance.new("Model")
spotModel.Name = "ThirstyManSpot"
spotModel.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, shape: Enum.PartType?, collide: boolean?): Part
	local x = Instance.new("Part")
	x.Name, x.Size, x.CFrame, x.Color = name, size, cf, color
	x.Shape = shape or Enum.PartType.Block
	x.Material = Enum.Material.Plastic
	x.TopSurface, x.BottomSurface = Enum.SurfaceType.Studs, Enum.SurfaceType.Inlet
	x.Anchored, x.CanCollide = true, collide == true
	x.Parent = parent
	return x
end
local feet = -1.45
local rock = Instance.new("Model")
rock.Name = "Rock"
part(rock, "Base", Vector3.new(5, 2.4, 2.6), rootCF * CFrame.new(0.2, feet + 1.2, 2.4) * CFrame.Angles(0, 0.08, 0), Color3.fromRGB(204, 142, 70), nil, true)
part(rock, "Mid", Vector3.new(3.8, 1.6, 2.2), rootCF * CFrame.new(-0.3, feet + 3.2, 2.6) * CFrame.Angles(0, -0.1, 0), Color3.fromRGB(226, 180, 110), nil, true)
part(rock, "Top", Vector3.new(2.2, 1, 1.6), rootCF * CFrame.new(0.4, feet + 4.5, 2.7) * CFrame.Angles(0, 0.15, 0), Color3.fromRGB(240, 210, 150), nil, true)
rock.Parent = spotModel

local canteen = Instance.new("Model")
canteen.Name = "Canteen"
local groundCF = rootCF * CFrame.new(-1.9, feet + 0.2, -0.5) * CFrame.Angles(0, 0.6, math.pi / 2)
local body = part(canteen, "Body", Vector3.new(0.4, 1.1, 1.1), groundCF, Color3.fromRGB(120, 140, 150), Enum.PartType.Cylinder)
body.Material = Enum.Material.Metal
part(canteen, "Band", Vector3.new(0.46, 1.12, 1.12), groundCF * CFrame.new(0, 0, 0) , Color3.fromRGB(110, 76, 44), Enum.PartType.Cylinder).Size = Vector3.new(0.18, 1.14, 1.14)
part(canteen, "Neck", Vector3.new(0.25, 0.3, 0.25), groundCF * CFrame.new(0, 0.62, 0), Color3.fromRGB(150, 165, 172))
part(canteen, "Cap", Vector3.new(0.3, 0.14, 0.3), groundCF * CFrame.new(0, 0.82, 0), Color3.fromRGB(60, 60, 60))
canteen.PrimaryPart = body
canteen.Parent = spotModel
spotModel.Parent = workspace

local function folder(parent: Instance, name: string): Instance
	local f = parent:FindFirstChild(name) or Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end
local function remotes(parent: Instance, list: { [string]: string })
	local r = folder(parent, "Remotes")
	for name, cls in list do
		if not r:FindFirstChild(name) then
			local x = Instance.new(cls)
			x.Name = name
			x.Parent = r
		end
	end
end
remotes(folder(RS, "ThirstyMan"), { Dialog = "RemoteEvent", Action = "RemoteEvent" })
remotes(folder(RS, "TravelerShop"), { Open = "RemoteEvent", Close = "RemoteEvent", Buy = "RemoteFunction" })
local oldBuy = RS.Fisherman.Remotes:FindFirstChild("Buy") -- the Fisherman's own shop moved to TravelerShop
if oldBuy then
	oldBuy:Destroy()
end
