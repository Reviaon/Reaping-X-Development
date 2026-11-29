local Config = require("./Config")
local Types = require("./Types")

local Stride = {}

local CORNERS = { Vector3.new(-0.5, -0.5, -0.5), Vector3.new(0.5, -0.5, -0.5), Vector3.new(-0.5, -0.5, 0.5), Vector3.new(0.5, -0.5, 0.5) }

function Stride.Foot(leg: BasePart): Types.Foot
	return { Leg = leg, Armed = false }
end

function Stride.Tip(leg: BasePart): Vector3
	return (leg.CFrame * CFrame.new(0, -leg.Size.Y / 2, 0)).Position
end

function Stride.Bottom(leg: BasePart): number
	local lowest = math.huge

	for _, corner in CORNERS do
		lowest = math.min(lowest, (leg.CFrame * (corner * leg.Size)).Y)
	end

	return lowest
end

function Stride.Reset(foot: Types.Foot)
	foot.Armed = false
end

function Stride.Planted(foot: Types.Foot, floor: number): boolean
	local height = Stride.Bottom(foot.Leg) - floor

	if not foot.Armed then
		foot.Armed = height >= Config.Lift
		return false
	end

	if height > Config.Contact then return false end

	foot.Armed = false
	return true
end

return Stride
