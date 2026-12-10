local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")

local Config = require("./Config")

type Shape = { Inverse: CFrame, Half: Vector3, Wedge: boolean, Height: number, Zone: string }
type Built = { Shapes: { Shape }, Centre: Vector3, Edges: { number } }

local Habitat = {}

local Attributes = EnvironmentLibrary.Attributes

local BINS = 72
local STEP = 4
local REACH = 2500

local built: Built? = nil
local builtFor: Instance? = nil

local function find(root: Instance?, path: { string }): Instance?
	local found = root

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

local function wedge(part: BasePart): boolean
	return part:IsA("WedgePart") or (part:IsA("Part") and part.Shape == Enum.PartType.Wedge)
end

local function within(shape: Shape, x: number, z: number): boolean
	local spot = shape.Inverse * Vector3.new(x, shape.Height, z)
	local half = shape.Half

	if math.abs(spot.X) > half.X or math.abs(spot.Y) > half.Y or math.abs(spot.Z) > half.Z then return false end
	if not shape.Wedge then return true end

	return (spot.Y + half.Y) / (2 * half.Y) <= (spot.Z + half.Z) / (2 * half.Z)
end

local function covered(list: { Shape }, x: number, z: number): boolean
	for _, shape in list do
		if within(shape, x, z) then return true end
	end

	return false
end

local function zoneOf(folder: Instance, part: Instance): string
	local zone = part

	while zone.Parent and zone.Parent ~= folder do
		zone = zone.Parent
	end

	return zone.Name
end

local function build(folder: Instance): Built
	local shapes = {}
	local sum, count = Vector3.zero, 0

	for _, part in folder:GetDescendants() do
		if part:IsA("BasePart") then
			table.insert(shapes, { Inverse = part.CFrame:Inverse(), Half = part.Size / 2, Wedge = wedge(part), Height = part.Position.Y, Zone = zoneOf(folder, part) })
			sum += part.Position
			count += 1
		end
	end

	local centre = if count > 0 then sum / count else Vector3.zero
	local edges = {}

	for bin = 1, BINS do
		local angle = (bin - 0.5) / BINS * math.pi * 2
		local dx, dz = math.cos(angle), math.sin(angle)
		local edge = 0

		for distance = 0, REACH, STEP do
			if covered(shapes, centre.X + dx * distance, centre.Z + dz * distance) then
				edge = distance
				break
			end
		end

		edges[bin] = edge
	end

	return { Shapes = shapes, Centre = centre, Edges = edges }
end

local function current(): (Built?, any?)
	local arena = EnvironmentLibrary.Arena(workspace:GetAttribute(Attributes.Arena))
	local habitat = arena and arena.Habitat
	if not arena or not habitat then return nil, nil end

	if not arena.Map or workspace:GetAttribute(Config.MapLoaded) ~= arena.Map then return nil, habitat end

	local folder = find(find(workspace, Config.MapRoot), { arena.Map, habitat.Zones })
	if not folder then return nil, habitat end

	if folder ~= builtFor then
		builtFor = folder
		built = build(folder)
	end

	return built, habitat
end

function Habitat.Warm()
	current()
end

function Habitat.Inside(point: Vector3): boolean
	local map, habitat = current()
	if not map then return habitat == nil end

	local list, margin = map.Shapes, habitat.Margin
	local x, z = point.X, point.Z

	return covered(list, x, z)
		and covered(list, x + margin, z)
		and covered(list, x - margin, z)
		and covered(list, x, z + margin)
		and covered(list, x, z - margin)
end

function Habitat.ZoneOf(point: Vector3): string?
	local map = current()
	if not map then return nil end

	for _, shape in map.Shapes do
		if within(shape, point.X, point.Z) then return shape.Zone end
	end

	return nil
end

function Habitat.StartArea(point: Vector3): boolean
	local map, habitat = current()
	if not map then return false end

	local offset = Vector3.new(point.X - map.Centre.X, 0, point.Z - map.Centre.Z)
	local angle = math.atan2(offset.Z, offset.X) % (math.pi * 2)
	local bin = math.floor(angle / (math.pi * 2) * BINS) % BINS + 1
	local edges = map.Edges
	local edge = math.max(edges[bin], edges[bin % BINS + 1], edges[(bin - 2) % BINS + 1])

	return edge > 0 and offset.Magnitude < edge + habitat.Keep
end

return Habitat
