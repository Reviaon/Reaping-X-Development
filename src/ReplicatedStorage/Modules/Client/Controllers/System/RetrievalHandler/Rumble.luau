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

function Rumble.Step(nearest: number, now: number)
	local rumble = Config.Rumble
	local strength = 1 - smooth((nearest - rumble.Near) / math.max(rumble.Far - rumble.Near, 1e-3))

	if strength <= 0 or now - knockedAt < rumble.Interval then return end

	knockedAt = now
	camera = camera or Jloader.GetHandler("CameraHandler")

	if camera and camera.Shake then
		camera:Shake(rumble.Shape, strength * (1 - rumble.Jitter * math.random()))
	end
end

return Rumble
