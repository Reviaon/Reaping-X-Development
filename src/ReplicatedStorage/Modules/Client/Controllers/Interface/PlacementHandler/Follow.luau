local Config = require("./Config")
local Types = require("./Types")

local Follow = {}

function Follow.New(): Types.Motion
	return {
		Ready = false,
		Position = Vector3.zero,
		Velocity = Vector3.zero,
		Rotation = CFrame.identity,
		Lean = Vector3.zero,
		LeanVelocity = Vector3.zero,
	}
end

local function snap(motion: Types.Motion, target: CFrame)
	motion.Ready = true
	motion.Position = target.Position
	motion.Velocity = Vector3.zero
	motion.Rotation = target.Rotation
	motion.Lean = Vector3.zero
	motion.LeanVelocity = Vector3.zero
end

local function wanted(acceleration: Vector3, up: Vector3): Vector3
	local flat = acceleration - up * acceleration:Dot(up)
	local lean = flat * Config.Lean.PerAccel

	if lean.Magnitude > Config.Lean.MaxAngle then
		lean = lean.Unit * Config.Lean.MaxAngle
	end

	return lean
end

local function tilt(lean: Vector3, up: Vector3): CFrame
	local angle = lean.Magnitude
	if angle < 1e-4 then return CFrame.identity end

	local axis = lean:Cross(up)
	if axis.Magnitude < 1e-4 then return CFrame.identity end

	return CFrame.fromAxisAngle(axis.Unit, angle)
end

function Follow.Step(motion: Types.Motion, target: CFrame, dt: number): CFrame
	if not motion.Ready or (target.Position - motion.Position).Magnitude > Config.Follow.Snap then
		snap(motion, target)
	end

	local follow = Config.Follow
	local lean = Config.Lean
	local up = target.UpVector
	local elapsed = math.min(dt, follow.MaxStep)
	local steps = math.max(math.ceil(elapsed / follow.SubStep), 1)
	local step = elapsed / steps

	for _ = 1, steps do
		local pull = (target.Position - motion.Position) * follow.Stiffness - motion.Velocity * follow.Damping
		motion.Velocity += pull * step
		motion.Position += motion.Velocity * step

		local sway = (wanted(pull, up) - motion.Lean) * lean.Stiffness - motion.LeanVelocity * lean.Damping
		motion.LeanVelocity += sway * step
		motion.Lean += motion.LeanVelocity * step
	end

	motion.Rotation = motion.Rotation:Lerp(target.Rotation, 1 - math.exp(-follow.Turn * elapsed))

	return CFrame.new(motion.Position) * tilt(motion.Lean, up) * motion.Rotation
end

return Follow
