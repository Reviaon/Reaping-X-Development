local Jloader = require("@game/ReplicatedStorage/JLoader")
local Carrier = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Carrier")

local Config = require("./Config")
local Muzzle = require("./Muzzle")
local Rounds = require("./Rounds")
local Rumble = require("./Rumble")
local Types = require("./Types")

local Turret = {}

local function near(from: number, to: number, most: number): number
	local gap = (to - from + math.pi) % (math.pi * 2) - math.pi
	return from + math.clamp(gap, -most, most)
end

function Turret.Make(rig: Types.Rig): Types.Guns
	return { Target = nil, Yaw = 0, Pitch = 0, Kick = 0, Next = 0, Flashes = Muzzle.Make(rig.Muzzles) }
end

function Turret.Step(guns: Types.Guns, rig: Types.Rig, pose: CFrame, dt: number)
	local turret = Config.Turret
	local target = guns.Target
	local body = target and target:FindFirstChild("HumanoidRootPart")
	local yaw, pitch = 0, 0

	if body and body:IsA("BasePart") then
		local toward = pose:VectorToObjectSpace(body.Position - Carrier.Guns(pose))

		yaw = math.atan2(-toward.X, -toward.Z)
		pitch = math.clamp(math.atan2(toward.Y, math.sqrt(toward.X * toward.X + toward.Z * toward.Z)), math.rad(turret.Low), math.rad(turret.High))
	end

	local most = math.rad(turret.Turn) * dt

	guns.Yaw = near(guns.Yaw, yaw, most)
	guns.Pitch = near(guns.Pitch, pitch, most)
	guns.Kick *= math.exp(-18 * dt)

	if rig.Traverse then
		rig.Traverse.Motor.Transform = CFrame.Angles(0, guns.Yaw, 0)
	end

	if rig.Elevation then
		rig.Elevation.Motor.Transform = CFrame.Angles(guns.Pitch + guns.Kick, 0, 0)
	end
end

local function heard(flash: Types.Flash)
	local SoundService = Jloader.GlobalFunctions.SoundService

	if flash.Heard then
		SoundService:Stop(flash.Heard, Config.Turret.Tail)
	end

	flash.Heard = SoundService:TryPlay(Config.Turret.Heard, { Parent = flash.At })
end

function Turret.Round(guns: Types.Guns, number: number, point: Vector3, normal: Vector3?, wet: boolean, into: Instance)
	local count = #guns.Flashes
	if count == 0 then return end

	guns.Next = guns.Next % count + 1
	guns.Kick += math.rad(Config.Turret.Kick)

	local flash = guns.Flashes[guns.Next]
	local from = flash.Muzzle.WorldPosition

	Muzzle.Flash(flash, point - from)
	heard(flash)
	Rumble.Shot(from, point)
	Rounds.Fire(number, from, point, normal, wet, guns.Target, into)
end

return Turret
