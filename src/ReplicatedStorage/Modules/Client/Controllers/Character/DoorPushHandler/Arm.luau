local Bearing = require("./Bearing")
local Config = require("./Config")
local Smooth = require("./Smooth")

local Arm = {}

local function mirrored(vector: Vector3, sign: number): Vector3
	return Vector3.new(vector.X * sign, vector.Y, vector.Z)
end

local function within(toward: Vector3, sign: number, last: number): Vector3
	local flat = math.sqrt(toward.X * toward.X + toward.Z * toward.Z)
	local bearing = math.rad(math.clamp(Bearing.Near(Bearing.Of(toward, sign), last), -Config.Across, Config.Behind))

	return Vector3.new(math.sin(bearing) * flat * sign, toward.Y, -math.cos(bearing) * flat)
end

local function unit(vector: Vector3): Vector3
	return if vector.Magnitude > 1e-3 then vector.Unit else -Vector3.zAxis
end

function Arm.Pose(joint: Motor6D, sign: number, torso: CFrame, target: Vector3, bearing: number, age: number, drawn: number): (CFrame, number)
	local times, pull = Config.Times, Config.Pull
	local shoulder = joint.C0.Position
	local middle = Vector3.new(-joint.C1.Position.X, 0, 0)
	local toward = within(torso:PointToObjectSpace(target) - shoulder - middle, sign, bearing)
	local distance = toward.Magnitude

	local reached = Smooth((age - times.Out) / (times.Touch - times.Out))

	local rest = -Vector3.yAxis
	local swung = rest:Lerp(mirrored(Config.Out, sign).Unit, Smooth(age / times.Out))
	local reach = unit(toward)
	local along = unit(swung:Lerp(reach:Lerp(mirrored(pull.Way, sign), drawn), reached))

	local stretch = math.clamp(distance - Config.Length - Config.Short, 0, Config.Stretch) * reached
	local off = (reach * stretch):Lerp(mirrored(pull.Off, sign), drawn)
	local frame = CFrame.new(shoulder + off) * CFrame.fromRotationBetweenVectors(rest, along) * CFrame.new(-joint.C1.Position)

	return joint.C0:Inverse() * frame * joint.C1, distance - Config.Length - Config.Stretch
end

return Arm
