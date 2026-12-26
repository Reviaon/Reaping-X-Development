local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require("../Config")
local Drop = require("./Drop")

local Aim = {}

local cameraHandler = nil

local function camera()
	if not cameraHandler then
		local ok, handler = pcall(function()
			return require(ReplicatedStorage:WaitForChild("JLoader")).GetHandler("CameraHandler")
		end)

		if ok then
			cameraHandler = handler
		end
	end

	return cameraHandler
end

function Aim.HoldFov(projectile, held: boolean)
	local handler = camera()
	if not handler or typeof(handler.HoldFov) ~= "function" then return end

	handler:HoldFov(Config.AimKey, if held and typeof(projectile.aim_fov) == "number" then projectile.aim_fov else nil)
end

function Aim.HoldLock(projectile, held: boolean)
	local handler = camera()

	if handler then
		handler:HoldLock(Config.AimKey, held and projectile.aim_lock == true)
	end
end

function Aim.HoldEquipped(projectile)
	local handler = camera()

	if handler then
		handler:HoldLock(Config.EquipKey, projectile ~= nil and projectile.equip_lock == true)
	end
end

function Aim.Release(projectile)
	Aim.HoldFov(projectile, false)

	local handler = camera()

	if handler and typeof(projectile.release_shake) == "string" then
		handler:Shake(projectile.release_shake)
	end
end

local function sight(projectile): (Ray, Vector2)
	local view = workspace.CurrentCamera
	local from = if projectile.aim_lock then view.ViewportSize / 2 else UserInputService:GetMouseLocation()

	return view:ViewportPointToRay(from.X, from.Y), from
end

function Aim.Point(controller, projectile): Vector3
	local ray = sight(projectile)
	local range = if typeof(projectile.max_range) == "number" then projectile.max_range else Config.FallbackRange

	local params = controller.ProjectileService.Params({ Shooter = controller.Character })
	local reach = ray.Direction * range
	local result = controller.ProjectileService.Ray(ray.Origin, reach, params)
	local point = if result then result.Position else ray.Origin + reach

	return controller.ProjectileService.Surface(ray.Origin, point) or point
end

local function pointFor(controller, state, projectile, muzzle: Vector3?): Vector3
	if projectile.drop_aim ~= true or not muzzle then return Aim.Point(controller, projectile) end

	local ray, from = sight(projectile)
	local curve = Drop.Curve(controller, projectile, muzzle, ray)

	state.drops = if typeof(projectile.drop_marks) == "table" then Drop.Marks(curve, projectile.drop_marks, from) else nil

	return Drop.Point(curve)
end

local function turnFor(root: BasePart, muzzle: Vector3?, axis: Vector3?, distance: number): number
	if not muzzle then return 0 end

	local tip = root.CFrame:PointToObjectSpace(muzzle)
	local along = if axis then root.CFrame:VectorToObjectSpace(axis) else Vector3.new(0, 0, -1)
	local direction = Vector2.new(along.X, along.Z)
	if direction.Magnitude < Config.Pitch.Epsilon then return 0 end

	local start = Vector2.new(tip.X, tip.Z)
	local unit = direction.Unit
	local reach = start:Dot(unit)
	local spread = reach * reach - start:Dot(start) + distance * distance
	if spread < 0 then return 0 end

	local through = start + unit * (math.sqrt(spread) - reach)
	return math.atan2(through.X, -through.Y)
end

function Aim.Face(controller, state, projectile, dt: number, muzzle: Vector3?, axis: Vector3?)
	local root = controller.HumanoidRootPart
	local Humanoid = controller.Humanoid
	if not root or not Humanoid then return end

	local point = pointFor(controller, state, projectile, muzzle)
	local origin = root.Position
	local offset = point - origin
	local flat = Vector3.new(offset.X, 0, offset.Z)

	state.aimPoint = point
	state.aimPitch = math.atan2(offset.Y, flat.Magnitude)

	if flat.Magnitude < Config.Facing.MinDistance then return end
	if controller.StatusService:CheckStatuses(controller.Character, Config.Facing.Yield) then return end

	Humanoid.AutoRotate = false

	local goal = CFrame.lookAt(origin, origin + flat) * CFrame.Angles(0, turnFor(root, muzzle, axis, flat.Magnitude), 0)
	local rate = projectile.face_rate

	if typeof(rate) == "number" then
		goal = root.CFrame.Rotation:Lerp(goal.Rotation, 1 - math.exp(-rate * dt)) + origin
	end

	root.CFrame = goal
end

function Aim.ShoulderPitch(Character: Model, point: Vector3?): number
	local torso = Character:FindFirstChild("Torso")
	if not torso or not point then return 0 end

	local offset = point - torso.CFrame * Vector3.new(0, Config.Pitch.ShoulderHeight, 0)

	return math.atan2(offset.Y, Vector3.new(offset.X, 0, offset.Z).Magnitude)
end

function Aim.ArrowPitch(Character: Model, view, point: Vector3?, muzzle: Vector3?, axis: Vector3?): number
	if not point or not muzzle or not axis or axis.Magnitude < Config.Pitch.Epsilon then
		return Aim.ShoulderPitch(Character, point)
	end

	local offset = point - muzzle
	local wanted = math.atan2(offset.Y, Vector3.new(offset.X, 0, offset.Z).Magnitude)
	local pointing = math.asin(math.clamp(axis.Unit.Y, -1, 1))

	return (view.armPitch or 0) + wanted - pointing
end

local function across(Character: Model, torso: BasePart, pivot: Vector3, angle: number): CFrame?
	local root = Character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then return nil end

	local axis = torso.CFrame:VectorToObjectSpace(root.CFrame.RightVector)

	return CFrame.new(pivot) * CFrame.fromAxisAngle(axis, angle) * CFrame.new(-pivot)
end

function Aim.PitchArms(Character: Model, view, settings, target: number, dt: number)
	local torso = Character:FindFirstChild("Torso")
	if not torso or typeof(settings) ~= "table" then return end

	local pitch = Config.Pitch
	local limit = math.rad(if typeof(settings.max) == "number" then settings.max else pitch.DefaultMax)
	local rate = if typeof(settings.rate) == "number" then settings.rate else pitch.DefaultRate
	local current = view.armPitch or 0

	target = math.clamp(target, -limit, limit)
	current += (target - current) * (1 - math.exp(-rate * dt))

	if target == 0 and math.abs(current) < pitch.Epsilon then
		current = 0
	end

	view.armPitch = current
	view.armSettings = settings
	view.baseC0 = view.baseC0 or setmetatable({}, { __mode = "k" })

	local joints: { Motor6D } = {}
	local pivot = Vector3.zero

	for _, name in settings.joints or {} do
		local joint = torso:FindFirstChild(name)
		if not joint or not joint:IsA("Motor6D") then continue end

		local base = view.baseC0[joint]

		if not base then
			if current == 0 then continue end

			base = joint.C0
			view.baseC0[joint] = base
		end

		table.insert(joints, joint)
		pivot += base.Position
	end

	if #joints == 0 then return end

	local turn = if settings.axis == pitch.AcrossAim then across(Character, torso, pivot / #joints, current) else nil

	for _, joint in joints do
		local base = view.baseC0[joint]

		joint.C0 = if turn then turn * base else CFrame.new(base.Position) * CFrame.Angles(current, 0, 0) * base.Rotation

		if current == 0 then
			view.baseC0[joint] = nil
		end
	end
end

function Aim.RestoreArms(view)
	for joint, base in view.baseC0 or {} do
		if joint.Parent then
			joint.C0 = base
		end
	end

	view.baseC0 = nil
	view.armPitch = 0
end

function Aim.SendPitch(controller, state)
	local relay = controller.RangedRelay
	if not relay then return end

	local pitch = Config.Pitch
	local degrees = math.floor(math.deg(state.armPitch or 0) * 2 + 0.5) / 2
	local sent = state.sentPitch or 0
	local now = os.clock()

	if degrees == sent then return end
	if degrees ~= 0 and math.abs(degrees - sent) < pitch.SendStep then return end
	if degrees ~= 0 and state.sentPitchAt and now - state.sentPitchAt < pitch.SendInterval then return end

	state.sentPitch = degrees
	state.sentPitchAt = now
	relay.AimPitch:Fire(degrees)
end

return Aim
