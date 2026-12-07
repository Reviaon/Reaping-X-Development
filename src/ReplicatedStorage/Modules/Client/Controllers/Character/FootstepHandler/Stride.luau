local Config = require("./Config")
local Types = require("./Types")

local Stride = {}

local CORNERS = { Vector3.new(-0.5, -0.5, -0.5), Vector3.new(0.5, -0.5, -0.5), Vector3.new(-0.5, -0.5, 0.5), Vector3.new(0.5, -0.5, 0.5) }

function Stride.Foot(leg: BasePart): Types.Foot
	return { Leg = leg, Armed = false, Peak = 0, Settling = false }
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
	foot.Settling = false
end

local function swinging(height: number, other: number): boolean
	if height >= Config.Lift then return true end

	local swing = Config.Swing
	return height - other >= swing.Gap and height >= -swing.Sink
end

function Stride.Planted(foot: Types.Foot, height: number, other: number): boolean
	if foot.Settling then
		if height > other and height < Config.Lift then return false end
		foot.Settling = false
	end

	if not foot.Armed then
		if swinging(height, other) then
			foot.Armed = true
			foot.Peak = height
		end

		return false
	end

	foot.Peak = math.max(foot.Peak, height)
	if height > math.min(Config.Contact, foot.Peak - Config.Swing.Drop) then return false end

	foot.Armed = false
	foot.Settling = true
	return true
end

return Stride
