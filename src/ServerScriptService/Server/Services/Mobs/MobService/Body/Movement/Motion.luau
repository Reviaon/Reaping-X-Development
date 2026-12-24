local MathService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Utility/MathService")

local Arc = require("./Arc")
local Snout = require("./Snout")
local Travel = require("./Travel")
local Vault = require("./Vault")

local Motion = {}

Motion.Settings = {
	StopSpeed = 0.25,
	SpeedEpsilon = 0.05,
	TurnSlowdown = 0.2,
	MinTurnFactor = 0.05,
	FaceDistance = 2,
	ArriveDistance = 1.5,
	HeadingTolerance = 0.99995,
	CoastEase = 2,
}

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

local function approach(current: number, target: number, rise: number, fall: number, dt: number): number
	if target > current then
		return math.min(target, current + rise * dt)
	end

	return math.max(target, current - fall * dt)
end

local function turnFactor(look: Vector3, direction: Vector3): number
	local settings = Motion.Settings

	if look.Magnitude <= 0 or direction.Magnitude <= 0 then return 1 end

	local alignment = look.Unit:Dot(direction.Unit)

	return math.clamp((alignment + settings.TurnSlowdown) / (1 + settings.TurnSlowdown), settings.MinTurnFactor, 1)
end

local function arrivalCap(mob): number
	local deceleration = mob.Config.deceleration
	if not deceleration or not mob.Moving or mob.Stopping or not mob.Destination then return math.huge end
	if mob.FreeUntil and os.clock() < mob.FreeUntil then return math.huge end

	local remaining = flat(mob.Destination - mob.Root.Position).Magnitude - Motion.Settings.ArriveDistance

	return math.sqrt(2 * deceleration * math.max(remaining, 0))
end

local function surge(mob): number?
	local surging = mob.Surging
	if not surging then return nil end

	local progress = (os.clock() - surging.At) / surging.Duration

	if progress >= 1 then
		mob.Surging = nil
		mob.Coasting = nil
		return nil
	end

	return surging.Peak * MathService.Surge(progress, surging.Rise, surging.Ease)
end

local function updateSpeed(mob, heading: Vector3?, dt: number, pace: number?)
	local settings = Motion.Settings
	local config = mob.Config
	local humanoid = mob.Humanoid
	local surging = surge(mob)

	if surging then
		mob.Speed = surging

		if math.abs(humanoid.WalkSpeed - surging) > settings.SpeedEpsilon then
			humanoid.WalkSpeed = surging
		end

		return
	end

	local desired = if pace then mob.DesiredSpeed * pace else math.min(mob.DesiredSpeed, arrivalCap(mob))

	if desired > 0 and heading then
		desired *= turnFactor(flat(mob.Root.CFrame.LookVector), heading)
	end

	mob.Speed = approach(mob.Speed, desired, config.acceleration or math.huge, config.deceleration or math.huge, dt)

	if math.abs(humanoid.WalkSpeed - mob.Speed) > settings.SpeedEpsilon then
		humanoid.WalkSpeed = mob.Speed
	end

	if mob.Stopping and mob.Speed <= settings.StopSpeed then
		mob.Stopping = false
		mob.Moving = false
		humanoid:MoveTo(mob.Root.Position)
	end
end

local function headingOf(mob): Vector3?
	local settings = Motion.Settings
	local origin = mob.Root.Position

	if mob.FacePoint then
		local heading = flat(mob.FacePoint - origin)
		return if heading.Magnitude > settings.FaceDistance then heading.Unit else nil
	end

	if not mob.Moving or mob.Stopping or mob.Nudging or not mob.Destination then return nil end

	local heading = flat(mob.Destination - origin)

	return if heading.Magnitude > settings.ArriveDistance then heading.Unit else nil
end

local function updateHeading(mob, heading: Vector3?)
	local facing = mob.Facing
	if not facing or not heading then return end

	local written = mob.WrittenHeading

	if written and written:Dot(heading) >= Motion.Settings.HeadingTolerance and facing.Enabled then return end

	mob.WrittenHeading = heading
	facing.CFrame = CFrame.lookAt(Vector3.zero, heading)

	if not facing.Enabled then
		facing.Enabled = true
	end
end

function Motion.Coast(mob): boolean
	local distance = mob.Overrun
	if not distance or not mob.Moving or not mob.Destination or mob.Speed <= Motion.Settings.StopSpeed then return false end

	local root = mob.Root
	local offset = flat(mob.Destination - root.Position)
	local look = flat(root.CFrame.LookVector)
	local heading = if offset.Magnitude > 1e-3 then offset.Unit elseif look.Magnitude > 1e-3 then look.Unit else nil

	local settle = mob.Settle or 0

	mob.Overrun = nil
	mob.Settle = nil
	if not heading then return false end

	local ease = Motion.Settings.CoastEase
	local duration = math.max(distance * (ease + 1) / mob.Speed, settle)
	local point = root.Position + heading * (mob.Speed * duration / (ease + 1) + Motion.Settings.ArriveDistance)

	mob.Destination = point
	mob.DesiredSpeed = 0
	mob.Stopping = true
	mob.Coasting = true
	mob.Humanoid:MoveTo(point)
	mob:Surge(mob.Speed, duration, ease)

	return true
end

local function coast(mob, dt: number)
	if not mob.Overrun or mob.Stopping or not mob.Destination then return end

	local offset = flat(mob.Destination - mob.Root.Position)

	if offset.Magnitude <= math.max(mob.Speed * dt * 2, Motion.Settings.ArriveDistance) then
		Motion.Coast(mob)
	end
end

local function back(mob, speed: number)
	local look = flat(mob.Root.CFrame.LookVector)
	if look.Magnitude < 1e-3 then return end

	mob.Speed = 0
	mob.Humanoid.WalkSpeed = speed
	mob.Humanoid:Move(-look.Unit)
	mob.BackedOff = true
end

local function resume(mob)
	if not mob.BackedOff then return end

	mob.BackedOff = nil
	mob.Humanoid.WalkSpeed = mob.Speed
	mob.Humanoid:MoveTo(if mob.Moving and mob.Destination then mob.Destination else mob.Root.Position)
end

function Motion.Step(mob, dt: number)
	Vault.Step(mob)

	if Arc.Step(mob, dt) then return end
	if mob.Halted then return end

	coast(mob, dt)

	local turning = Travel.On(mob)
	local feel = Snout.Feel(mob)
	local backing = Snout.Back(mob, feel)

	if backing then
		back(mob, backing)
	else
		resume(mob)
	end

	if turning then
		local pace = Travel.Step(mob, turning, dt, feel, backing ~= nil)

		if not backing then
			updateSpeed(mob, nil, dt, pace)
		end

		return
	end

	Travel.Drop(mob)

	local heading = headingOf(mob)

	if not backing then
		updateSpeed(mob, heading, dt)
	end

	updateHeading(mob, heading)
end

return Motion
