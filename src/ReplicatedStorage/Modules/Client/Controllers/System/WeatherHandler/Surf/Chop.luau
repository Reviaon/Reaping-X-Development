local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))

local Shore = require("./Shore")
local Types = require("../Types")

local Chop = {}

local credit = 0

local function pick(range: NumberRange): number
	return range.Min + math.random() * (range.Max - range.Min)
end

function Chop.Step(deltaTime: number, strength: number, focus: Vector3, wind: Vector3, speed: number, settings: Types.SurfSettings)
	local chop = settings.Chop

	if strength <= 0 then
		credit = 0
		return
	end

	credit = math.min(credit + chop.Rate * strength * deltaTime, chop.Burst)

	while credit >= 1 do
		credit -= 1

		local angle = math.random() * math.pi * 2
		local distance = chop.Radius * math.sqrt(math.random())
		local spot = focus + Vector3.new(math.cos(angle), 0, math.sin(angle)) * distance
		local cell = Shore.Cell(Shore.Key(spot, settings))

		if not cell or cell.Kind ~= "Open" then continue end

		local heading = CFrame.Angles(0, math.rad((math.random() * 2 - 1) * chop.Spread), 0):VectorToWorldSpace(wind)

		Jloader.GlobalFunctions.Ripples.Emit(chop.Kind, Vector3.new(spot.X, cell.Surface, spot.Z), heading, {
			Scale = pick(chop.Scale),
			Duration = pick(chop.Duration),
			Transparency = chop.Transparency,
			Drift = heading * speed * chop.Drift,
		})
	end
end

function Chop.Reset()
	credit = 0
end

return Chop
