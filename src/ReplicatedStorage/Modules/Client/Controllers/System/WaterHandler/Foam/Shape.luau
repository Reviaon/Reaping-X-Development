local Config = require("../Config")
local Types = require("../Types")

local Shape = {}

Shape.Spent = 0

local CORNERS = {
	Vector3.new(-1, -1, -1),
	Vector3.new(1, -1, -1),
	Vector3.new(1, -1, 1),
	Vector3.new(-1, -1, 1),
	Vector3.new(-1, 1, -1),
	Vector3.new(1, 1, -1),
	Vector3.new(1, 1, 1),
	Vector3.new(-1, 1, 1),
}

local EDGES = {
	{ 1, 2 }, { 2, 3 }, { 3, 4 }, { 4, 1 },
	{ 5, 6 }, { 6, 7 }, { 7, 8 }, { 8, 5 },
	{ 1, 5 }, { 2, 6 }, { 3, 7 }, { 4, 8 },
}

local rays = RaycastParams.new()
rays.FilterType = Enum.RaycastFilterType.Include

function Shape.Surface(part: Instance): Types.Surface?
	if not part:IsA("BasePart") then return nil end

	local settings = Config.Foam
	local cframe = part.CFrame
	local size = part.Size
	local axes = {
		{ Vector3.xAxis, cframe.RightVector.Y, size.X },
		{ Vector3.yAxis, cframe.UpVector.Y, size.Y },
		{ Vector3.zAxis, -cframe.LookVector.Y, size.Z },
	}

	local top = nil
	local across = {}

	for _, axis in axes do
		if math.abs(axis[2]) >= settings.Level then
			top = axis
		else
			table.insert(across, axis[3])
		end
	end

	if not top or #across ~= 2 or math.min(across[1], across[2]) < settings.MinSurface then return nil end

	local round = part:IsA("Part") and part.Shape == Enum.PartType.Cylinder
	if round and top[1] ~= Vector3.xAxis then return nil end

	local normal = top[1] * math.sign(top[2])

	return {
		Part = part,
		Origin = cframe * (normal * (top[3] / 2)),
		Normal = cframe:VectorToWorldSpace(normal),
		Half = size / 2,
		Flat = Vector3.one - Vector3.new(math.abs(normal.X), math.abs(normal.Y), math.abs(normal.Z)),
		Round = round,
	}
end

function Shape.At(surface: Types.Surface, x: number, z: number): (number, boolean)
	local origin = surface.Origin
	local normal = surface.Normal
	local y = origin.Y - (normal.X * (x - origin.X) + normal.Z * (z - origin.Z)) / normal.Y
	local point = surface.Part.CFrame:PointToObjectSpace(Vector3.new(x, y, z))
	local half = surface.Half

	if surface.Round then
		local radius = math.min(half.Y, half.Z)

		return y, point.Y * point.Y + point.Z * point.Z <= radius * radius
	end

	local flat = surface.Flat
	local inside = math.abs(point.X) * flat.X <= half.X
		and math.abs(point.Y) * flat.Y <= half.Y
		and math.abs(point.Z) * flat.Z <= half.Z

	return y, inside
end

function Shape.Footprint(cframe: CFrame, size: Vector3): (number, number)
	local half = size / 2
	local right = cframe.RightVector
	local up = cframe.UpVector
	local look = cframe.LookVector

	local x = math.abs(right.X) * half.X + math.abs(up.X) * half.Y + math.abs(look.X) * half.Z
	local z = math.abs(right.Z) * half.X + math.abs(up.Z) * half.Y + math.abs(look.Z) * half.Z

	return x, z
end

function Shape.Distance(cframe: CFrame, size: Vector3, point: Vector3): number
	local at = cframe:PointToObjectSpace(point)
	local half = size / 2
	local x = math.max(math.abs(at.X) - half.X, 0)
	local y = math.max(math.abs(at.Y) - half.Y, 0)
	local z = math.max(math.abs(at.Z) - half.Z, 0)

	return x * x + y * y + z * z
end

function Shape.Side(from: Vector3, to: Vector3): Vector3?
	local along = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	if along.Magnitude < 1e-3 then return nil end

	along = along.Unit

	return Vector3.new(along.Z, 0, -along.X)
end

function Shape.Block(part: BasePart, y: number): ({ Vector3 }?, Vector3?)
	local cframe = part.CFrame
	local half = part.Size / 2
	local corners = table.create(8)

	for index, corner in CORNERS do
		corners[index] = cframe * (corner * half)
	end

	local points = {}

	for _, edge in EDGES do
		local a = corners[edge[1]]
		local b = corners[edge[2]]

		if (a.Y - y) * (b.Y - y) < 0 then
			table.insert(points, a:Lerp(b, (y - a.Y) / (b.Y - a.Y)))
		end
	end

	if #points < 3 then return nil, nil end

	local centre = Vector3.zero

	for _, point in points do
		centre += point
	end

	centre /= #points

	table.sort(points, function(a, b)
		return math.atan2(a.Z - centre.Z, a.X - centre.X) < math.atan2(b.Z - centre.Z, b.X - centre.X)
	end)

	local cut = {}
	local length = math.max(Config.Foam.EdgeLength, 0.5)

	for index, point in points do
		local after = points[index % #points + 1]
		local pieces = math.max(math.ceil((after - point).Magnitude / length), 1)

		for piece = 0, pieces - 1 do
			table.insert(cut, point:Lerp(after, piece / pieces))
		end
	end

	return cut, centre
end

function Shape.Rays(target: BasePart, y: number): ({ Vector3 | false }?, Vector3?)
	local settings = Config.Foam
	local cframe = target.CFrame
	local halfX, halfZ = Shape.Footprint(cframe, target.Size)
	local radius = math.sqrt(halfX * halfX + halfZ * halfZ) + 0.5
	local centre = Vector3.new(cframe.X, y, cframe.Z)
	local around = math.pi * (halfX + halfZ)
	local count = math.clamp(math.ceil(around / math.max(settings.SegmentLength, 0.1)), settings.MinSegments, settings.MaxSegments)

	rays.FilterDescendantsInstances = { target }
	Shape.Spent += count

	local points: { Vector3 | false } = table.create(count)
	local hits = 0

	for index = 1, count do
		local angle = (index - 1) / count * math.pi * 2
		local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local result = workspace:Raycast(centre + direction * radius, -direction * radius, rays)

		if result then
			points[index] = result.Position
			hits += 1
		else
			points[index] = false
		end
	end

	if hits < 3 then return nil, nil end

	return points, centre
end

return Shape
