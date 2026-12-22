local Config = require("./Config")
local Field = require("./Field")
local Types = require("./Types")

local Grass = {}

local tufts = Field.new(Config.TrampleTag)

local bushes = Field.new(Config.BushTag, function(part: BasePart): boolean
	return part.Size.Y >= Config.Bush.Tall and math.max(part.Size.X, part.Size.Z) <= Config.Bush.Wide
end)

function Grass.Watch()
	tufts:Watch()
end

function Grass.Any(): boolean
	return tufts:Any()
end

function Grass.Each(point: Vector3, reach: number, visit: (Types.Plant) -> ())
	tufts:Each(point, reach, visit)
end

function Grass.Plants(point: Vector3, reach: number, visit: (Types.Plant) -> ())
	tufts:Watch()
	bushes:Watch()
	tufts:Each(point, reach, visit)
	bushes:Each(point, reach + Config.Bush.Wide / 2, visit)
end

function Grass.Covering(point: Vector3, share: number, height: number): number
	local count = 0

	Grass.Each(point, Config.GrassReach, function(tuft)
		local spot = (CFrame.new(tuft.Base) * tuft.Turn):PointToObjectSpace(point)

		if math.abs(spot.X) <= tuft.Size.X / 2 * share and math.abs(spot.Z) <= tuft.Size.Z / 2 * share and math.abs(spot.Y) <= height then
			count += 1
		end
	end)

	return count
end

return Grass
