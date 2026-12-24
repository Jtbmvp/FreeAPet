--!nonstrict
-- CLIENT. The shop's own camera: glides between fixed views and never turns upside down or through a
-- wall. Nothing here is shared with the battle camera. Products never move; only the camera does.
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Camera = { BIND = "Phase18ShopCamera", CLEARANCE = 0.35, WIDEST = 1.45 }
Camera.__index = Camera

local function angles(look: Vector3): (number, number)
	return math.atan2(-look.X, -look.Z), math.asin(math.clamp(look.Y, -1, 1))
end

-- fov is for screens at least WIDEST wide (width / height); narrower screens open it up to keep the width.
local function fitted(fov: number): number
	local size = Workspace.CurrentCamera.ViewportSize
	local grow = math.max(1, Camera.WIDEST / (size.X / math.max(size.Y, 1)))
	return math.clamp(math.deg(2 * math.atan(math.tan(math.rad(fov) / 2) * grow)), 1, 100)
end

-- ignore(): what may stand in the way (Shop.Blockers, players, pets)
function Camera.new(from: CFrame, fov: number, ignore: () -> { Instance }): any
	local self = setmetatable({ cf = from, fov = fov, base = nil, ignore = ignore, move = nil, moving = false, cuts = 0 }, Camera) :: any
	-- The dialogue may still be moving the camera back: a new tween of the same properties ends that one.
	TweenService:Create(Workspace.CurrentCamera, TweenInfo.new(0), { CFrame = from, FieldOfView = fov }):Play()
	RunService:BindToRenderStep(Camera.BIND, Enum.RenderPriority.Camera.Value + 1, function(dt) self:step(dt) end)
	self:step(0)
	return self
end

function Camera.step(self: any, dt: number)
	local m, arrived = self.move, nil
	if m then
		m.t = math.min(1, m.t + dt / m.seconds)
		local a = TweenService:GetValue(m.t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		local p = m.from:Lerp(m.mid, a):Lerp(m.mid:Lerp(m.to, a), a)
		self.cf = CFrame.new(p) * CFrame.fromOrientation(m.pitch + m.dPitch * a, m.yaw + m.dYaw * a, 0)
		self.fov = m.fov + (m.toFov - m.fov) * a
		if m.t >= 1 then
			self.move, self.moving = nil, false
			arrived = m.done
		end
	elseif self.base then
		self.fov = fitted(self.base) -- the window may be resized while we stand still
	end
	local camera = Workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame, camera.FieldOfView = self.cf, self.fov
	if arrived then task.spawn(arrived) end -- last: it may give the camera back
end

local function clear(a: Vector3, b: Vector3, params: RaycastParams): boolean
	return (b - a).Magnitude < 0.05 or Workspace:Spherecast(a, Camera.CLEARANCE, b - a, params) == nil
end

-- A middle point that keeps the way free: straight on, else further back from the shelves. nil = no way.
function Camera.route(self: any, a: Vector3, b: Vector3, back: Vector3): Vector3?
	local params = RaycastParams.new()
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, self.ignore()
	for _, k in { 0, 1.5, 3, 5, 8 } do
		local mid = (a + b) / 2 + back * k + Vector3.new(0, k * 0.3, 0)
		if clear(a, mid, params) and clear(mid, b, params) then return mid end
	end
	return nil
end

-- exact: fov is used as it is (going back to the player's own view)
function Camera.go(self: any, to: CFrame, fov: number, seconds: number, done: (() -> ())?, exact: boolean?)
	self.base = if exact then nil else fov
	local target = if exact then fov else fitted(fov)
	local from, a, b = self.cf, self.cf.LookVector, to.LookVector
	local back = -Vector3.new(a.X + b.X, 0, a.Z + b.Z)
	local mid = if seconds > 0 then self:route(from.Position, to.Position, if back.Magnitude > 0.1 then back.Unit else Vector3.zero) else nil
	if not mid or GuiService.ReducedMotionEnabled then
		self.cuts += 1
		self.move, self.moving, self.cf, self.fov = nil, false, to, target
		self:step(0) -- on screen before anyone hears about it
		if done then task.spawn(done) end
		return
	end
	local yaw, pitch = angles(a)
	local toYaw, toPitch = angles(b)
	self.moving = true
	self.move = { t = 0, seconds = seconds, from = from.Position, mid = mid, to = to.Position, fov = self.fov, toFov = target, done = done,
		yaw = yaw, pitch = pitch, dYaw = (toYaw - yaw + math.pi) % (2 * math.pi) - math.pi, dPitch = toPitch - pitch }
end

-- True while nothing else has taken the camera since our last frame.
function Camera.owns(self: any): boolean
	local camera = Workspace.CurrentCamera
	return camera.CameraType == Enum.CameraType.Scriptable and (camera.CFrame.Position - self.cf.Position).Magnitude < 0.05
end

function Camera.stop(self: any)
	self.move, self.moving = nil, false
	RunService:UnbindFromRenderStep(Camera.BIND)
end

return Camera
