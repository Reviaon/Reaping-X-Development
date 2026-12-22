local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))

local Config = require("./Config")

local Rumble = {}

local knockedAt = -math.huge
local camera: any = nil

local function smooth(value: number): number
	local x = math.clamp(value, 0, 1)
	return x * x * (3 - 2 * x)
end

local function knock(shape: string, strength: number)
	camera = camera or Jloader.GetHandler("CameraHandler")

	if camera and camera.Shake then
		camera:Shake(shape, strength)
	end
end

function Rumble.Step(nearest: number, speed: number, now: number)
	local rumble = Config.Rumble
	local strength = 1 - smooth((nearest - rumble.Near) / math.max(rumble.Far - rumble.Near, 1e-3))

	if strength <= 0 or now - knockedAt < rumble.Interval then return end

	knockedAt = now
	local rush = 1 + rumble.Rush * math.clamp(speed / rumble.Speed, 0, 1)
	knock(rumble.Shape, strength * rush * (1 - rumble.Jitter * math.random()))
end

function Rumble.Shot(from: Vector3, to: Vector3)
	local shake = Config.Turret.Shake
	local view = workspace.CurrentCamera
	if not view then return end

	local line = to - from
	local eye = view.CFrame.Position
	local nearest = from + line * math.clamp((eye - from):Dot(line) / line:Dot(line), 0, 1)
	local strength = 1 - smooth(((eye - nearest).Magnitude - shake.Near) / math.max(shake.Far - shake.Near, 1e-3))

	if strength > 0 then
		knock(shake.Shape, strength)
	end
end

return Rumble
