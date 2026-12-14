local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))

local Config = require("../Config")
local Types = require("../Types")

local Shore = {}

local cells: { [Vector3]: Types.SurfCell } = {}
local complete: { [Vector3]: boolean } = {}
local probe: Part? = nil
local overlap: OverlapParams? = nil

local function find(root: Instance, path: { string }): Instance?
	local found: Instance? = root

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

local function params(): OverlapParams
	if overlap then return overlap end

	local list: { Instance } = {}

	for _, path in { Config.Live, Config.Folder } do
		local found = find(workspace, path)

		if found then
			table.insert(list, found)
		end
	end

	for _, water in CollectionService:GetTagged(Config.WaterTag) do
		table.insert(list, water)
	end

	local made = OverlapParams.new()
	made.FilterType = Enum.RaycastFilterType.Exclude
	made.FilterDescendantsInstances = list
	made.RespectCanCollide = true
	overlap = made

	return made
end

local function probeOf(): Part
	if probe then return probe end

	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	probe = part

	return part
end

local function surfaceAt(x: number, z: number): number?
	local Water = Jloader.GlobalFunctions.Water

	for _, part in Water.Parts() do
		local top = Water.Top(part)
		if not top then continue end

		local normal, centre = top.Normal, top.Centre
		local level = centre.Y - (normal.X * (x - centre.X) + normal.Z * (z - centre.Z)) / normal.Y
		local surface = Water.At(Vector3.new(x, level - 0.25, z), 0)

		if surface then return surface end
	end

	return nil
end

function Shore.Key(position: Vector3, settings: Types.SurfSettings): Vector3
	return Vector3.new(math.floor(position.X / settings.Cell), 0, math.floor(position.Z / settings.Cell))
end

function Shore.Cell(key: Vector3): Types.SurfCell?
	return cells[key]
end

local function waterline(key: Vector3, settings: Types.SurfSettings): Types.SurfBreak?
	local cell = cells[key]
	if not cell or cell.Kind ~= "Open" then return nil end

	local touching = false

	for _, step in settings.Neighbours do
		local beside = cells[key + step]

		if beside and beside.Kind == "Solid" then
			touching = true
			break
		end
	end

	if not touching then return nil end

	local reach = settings.Smooth
	local normal = Vector3.zero

	for dx = -reach, reach do
		for dz = -reach, reach do
			local offset = Vector3.new(dx, 0, dz)
			local other = cells[key + offset]

			if other and other.Kind == "Solid" then
				normal -= offset / offset:Dot(offset)
			end
		end
	end

	if normal.Magnitude < 1e-3 then return nil end

	local size = settings.Cell
	local unit = normal.Unit
	local centre = Vector3.new((key.X + 0.5) * size, cell.Surface, (key.Z + 0.5) * size)

	return { Position = centre - unit * (size / 2), Normal = unit }
end

local function sort(key: Vector3, settings: Types.SurfSettings)
	local size = settings.Cell
	local x, z = (key.X + 0.5) * size, (key.Z + 0.5) * size
	local surface = surfaceAt(x, z)

	if not surface then
		cells[key] = { Kind = "Dry", Surface = 0 }
	else
		local part = probeOf()
		part.Size = Vector3.new(size, settings.Band * 2, size)
		part.CFrame = CFrame.new(x, surface, z)

		local solid = #workspace:GetPartsInPart(part, params()) > 0
		cells[key] = { Kind = if solid then "Solid" else "Open", Surface = surface }
	end

end

function Shore.Scan(focus: Vector3, settings: Types.SurfSettings)
	local centre = Shore.Key(focus, settings)
	if complete[centre] then return end

	local reach = math.ceil(settings.Range / settings.Cell)
	local budget = settings.Budget

	for ring = 0, reach do
		for dx = -ring, ring do
			for dz = -ring, ring do
				if math.max(math.abs(dx), math.abs(dz)) ~= ring then continue end

				local key = centre + Vector3.new(dx, 0, dz)

				if not cells[key] then
					sort(key, settings)
					budget -= 1

					if budget <= 0 then return end
				end
			end
		end
	end

	complete[centre] = true
end

local function grow(seed: Vector3, pending: { [Vector3]: Types.SurfBreak }, settings: Types.SurfSettings): { Types.SurfBreak }
	local spray = settings.Spray
	local first = pending[seed]
	local limit = math.cos(math.rad(spray.Turn))
	local tangent = Vector3.new(-first.Normal.Z, 0, first.Normal.X)
	local members = { first }
	local queue = { seed }
	local low, high = 0, 0

	pending[seed] = nil

	while #queue > 0 do
		local at = table.remove(queue) :: Vector3

		for dx = -1, 1 do
			for dz = -1, 1 do
				local key = at + Vector3.new(dx, 0, dz)
				local point = pending[key]
				if not point or point.Normal:Dot(first.Normal) < limit then continue end

				local along = (point.Position - first.Position):Dot(tangent)
				local lower, upper = math.min(low, along), math.max(high, along)
				if upper - lower + settings.Cell > spray.MaxLength then continue end

				low, high = lower, upper
				pending[key] = nil
				table.insert(members, point)
				table.insert(queue, key)
			end
		end
	end

	return members
end

local function line(members: { Types.SurfBreak }, settings: Types.SurfSettings): Types.SurfSegment
	local sum, facing = Vector3.zero, Vector3.zero

	for _, point in members do
		sum += point.Position
		facing += point.Normal
	end

	local middle = sum / #members
	local normal = if facing.Magnitude > 1e-3 then facing.Unit else members[1].Normal
	local tangent = Vector3.new(-normal.Z, 0, normal.X)
	local low, high = math.huge, -math.huge

	for _, point in members do
		local along = (point.Position - middle):Dot(tangent)
		low, high = math.min(low, along), math.max(high, along)
	end

	return {
		Centre = middle + tangent * ((low + high) / 2),
		Tangent = tangent,
		Normal = normal,
		Length = math.max(high - low + settings.Cell, settings.Spray.MinLength),
	}
end

function Shore.Segments(focus: Vector3, range: number, settings: Types.SurfSettings): { Types.SurfSegment }
	local centre = Shore.Key(focus, settings)
	local reach = math.ceil(range / settings.Cell)
	local pending: { [Vector3]: Types.SurfBreak } = {}
	local order = {}

	for dx = -reach, reach do
		for dz = -reach, reach do
			local key = centre + Vector3.new(dx, 0, dz)
			local found = waterline(key, settings)

			if found then
				pending[key] = found
				table.insert(order, key)
			end
		end
	end

	local segments = {}

	for _, key in order do
		if pending[key] then
			table.insert(segments, line(grow(key, pending, settings), settings))
		end
	end

	return segments
end

function Shore.Reset()
	table.clear(cells)
	table.clear(complete)
	overlap = nil
end

return Shore
