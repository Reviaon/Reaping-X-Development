local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")

local Config = require("./Config")

type Shape = { Inverse: CFrame, Half: Vector3, Wedge: boolean, Height: number }

local Habitat = {}

local Attributes = EnvironmentLibrary.Attributes

local shapes: { Shape }? = nil
local builtFor: Instance? = nil
local margin = 0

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

local function build(folder: Instance): { Shape }
	local list = {}

	for _, part in folder:GetDescendants() do
		if part:IsA("BasePart") then
			table.insert(list, { Inverse = part.CFrame:Inverse(), Half = part.Size / 2, Wedge = wedge(part), Height = part.Position.Y })
		end
	end

	return list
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

local function current(): ({ Shape }?, boolean)
	local arena = EnvironmentLibrary.Arena(workspace:GetAttribute(Attributes.Arena))
	local habitat = arena and arena.Habitat
	if not arena or not habitat then return nil, true end

	local built = workspace:GetAttribute(Config.MapLoaded)
	if not arena.Map or built ~= arena.Map then return nil, false end

	local folder = find(find(workspace, Config.MapRoot), { arena.Map, habitat.Zones })
	if not folder then return nil, false end

	if folder ~= builtFor then
		builtFor = folder
		shapes = build(folder)
	end

	margin = habitat.Margin

	return shapes, true
end

function Habitat.Inside(point: Vector3): boolean
	local list, open = current()
	if not list then return open end

	local x, z = point.X, point.Z

	return covered(list, x, z)
		and covered(list, x + margin, z)
		and covered(list, x - margin, z)
		and covered(list, x, z + margin)
		and covered(list, x, z - margin)
end

return Habitat
