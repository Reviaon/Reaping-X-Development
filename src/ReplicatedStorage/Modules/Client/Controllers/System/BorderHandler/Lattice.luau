local Config = require("./Config")
local Types = require("./Types")

local Lattice = {}

local SQRT3 = math.sqrt(3)
local TAU = math.pi * 2

local function direction(azimuth: number, elevation: number): Vector3
	local level = math.cos(elevation)
	return Vector3.new(level * math.sin(azimuth), math.sin(elevation), level * math.cos(azimuth))
end

function Lattice.Frame(centre: Vector3, radius: number, reference: number): Types.Frame
	local r = Config.Cell
	local columns = math.max(6, math.floor(TAU * reference / (1.5 * r) / 2 + 0.5) * 2)

	return {
		Centre = centre,
		Radius = radius,
		Columns = columns,
		Step = TAU / columns,
		Rise = SQRT3 * r / reference,
		Limit = math.rad(Config.Pole),
	}
end

function Lattice.Key(frame: Types.Frame, column: number, row: number): number
	return (column % frame.Columns) * 65536 + (row + 32768)
end

local function middle(frame: Types.Frame, column: number, row: number): (number, number)
	return column * frame.Step, (row + 0.5 * (column % 2)) * frame.Rise
end

function Lattice.Middle(frame: Types.Frame, column: number, row: number): Vector3
	local azimuth, elevation = middle(frame, column, row)
	return frame.Centre + direction(azimuth, elevation) * frame.Radius
end

function Lattice.Quad(frame: Types.Frame, column: number, row: number): Types.Quad
	local azimuth, elevation = middle(frame, column, row)
	local outward = direction(azimuth, elevation)
	local east = Vector3.new(math.cos(azimuth), 0, -math.sin(azimuth))

	return {
		Middle = frame.Centre + outward * frame.Radius,
		East = east,
		North = outward:Cross(east),
		Width = 2 * (frame.Step / 1.5) * frame.Radius * math.cos(elevation),
		Height = frame.Rise * frame.Radius,
	}
end

function Lattice.Near(frame: Types.Frame, towards: Vector3, reach: number, visit: (column: number, row: number, middle: Vector3) -> ())
	local azimuth = math.atan2(towards.X, towards.Z)
	local elevation = math.asin(math.clamp(towards.Y, -1, 1))
	local centreColumn = math.floor(azimuth / frame.Step + 0.5)
	local level = math.max(math.cos(elevation), 0.2)
	local spanColumns = math.ceil(reach / (frame.Step * frame.Radius * level)) + 1
	local spanRows = math.ceil(reach / (frame.Rise * frame.Radius)) + 1
	local focus = frame.Centre + towards * frame.Radius

	for column = centreColumn - spanColumns, centreColumn + spanColumns do
		local shift = 0.5 * (column % 2)
		local centreRow = math.floor(elevation / frame.Rise - shift + 0.5)

		for row = centreRow - spanRows, centreRow + spanRows do
			local _, cellElevation = middle(frame, column, row)

			if math.abs(cellElevation) <= frame.Limit then
				local point = Lattice.Middle(frame, column, row)

				if (point - focus).Magnitude <= reach then
					visit(column, row, point)
				end
			end
		end
	end
end

return Lattice
