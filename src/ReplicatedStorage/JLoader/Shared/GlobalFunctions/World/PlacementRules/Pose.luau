local Types = require("./Types")

local Pose = {}

local footprints: { [Model]: Types.Footprint } = setmetatable({}, { __mode = "k" }) :: any

function Pose.Footprint(template: Model): Types.Footprint
	local known = footprints[template]
	if known then return known end

	local box, size = template:GetBoundingBox()
	local centre = template:GetPivot():ToObjectSpace(box)

	local made: Types.Footprint = {
		Size = size,
		Base = centre * CFrame.new(0, -size.Y / 2, 0),
	}

	footprints[template] = made

	return made
end

function Pose.Base(point: Vector3, up: Vector3, yaw: number): CFrame
	local heading = Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
	local forward = heading - up * heading:Dot(up)

	if forward.Magnitude < 1e-3 then
		forward = up:Cross(Vector3.xAxis)
	end

	forward = forward.Unit

	return CFrame.fromMatrix(point, forward:Cross(up), up, -forward)
end

function Pose.Pivot(base: CFrame, footprint: Types.Footprint): CFrame
	return base * footprint.Base:Inverse()
end

function Pose.BaseOf(pivot: CFrame, footprint: Types.Footprint): CFrame
	return pivot * footprint.Base
end

return Pose
