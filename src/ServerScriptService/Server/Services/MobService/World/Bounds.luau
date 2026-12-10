local Jloader = require("@game/ReplicatedStorage/JLoader")

local Bounds = {}

function Bounds.OffLimits(point: Vector3): boolean
	return Jloader.GetService("EnvironmentService"):InStartArea(point)
end

return Bounds
