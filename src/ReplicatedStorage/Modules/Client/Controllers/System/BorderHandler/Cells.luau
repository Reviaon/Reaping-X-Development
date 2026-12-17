local Config = require("./Config")
local Types = require("./Types")

local Cells = {}

local holder: Part? = nil
local spare: { Types.Cell } = {}

local function folder(): Instance
	local at: Instance? = workspace

	for _, segment in Config.Folder do
		at = at and at:FindFirstChild(segment)
	end

	return at or workspace
end

function Cells.Host(): Part
	if holder and holder.Parent then return holder end

	local part = Instance.new("Part")
	part.Name = "BorderShell"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.CFrame = CFrame.identity
	part.Parent = folder()

	holder = part

	return part
end

local function quad(texture: string, a: Attachment, b: Attachment, parent: Part): Beam
	local beam = Instance.new("Beam")
	beam.Attachment0 = a
	beam.Attachment1 = b
	beam.FaceCamera = false
	beam.Segments = 1
	beam.Texture = texture
	beam.TextureMode = Enum.TextureMode.Stretch
	beam.TextureLength = 1
	beam.TextureSpeed = 0
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Brightness = Config.Line.Brightness
	beam.Color = ColorSequence.new(Config.Line.Color)
	beam.Transparency = NumberSequence.new(1)
	beam.Enabled = false
	beam.Parent = parent

	return beam
end

local function make(): Types.Cell
	local parent = Cells.Host()
	local top = Instance.new("Attachment")
	local bottom = Instance.new("Attachment")

	top.Parent = parent
	bottom.Parent = parent

	return {
		Key = -1,
		Ends = { top, bottom },
		Fill = quad(Config.Textures.Fill, top, bottom, parent),
		Edge = quad(Config.Textures.Edge, top, bottom, parent),
		Shown = Vector3.new(-1, -1, -1),
		Placed = false,
	}
end

function Cells.Take(key: number): Types.Cell
	local cell = table.remove(spare) or make()
	cell.Key = key
	cell.Shown = Vector3.new(-1, -1, -1)
	cell.Placed = false

	return cell
end

function Cells.Release(cell: Types.Cell)
	cell.Edge.Enabled = false
	cell.Fill.Enabled = false
	cell.Key = -1
	table.insert(spare, cell)
end

function Cells.Place(cell: Types.Cell, shape: Types.Quad)
	local art = Config.Art
	local length = shape.Height / art.Height
	local width = shape.Width / art.Width
	local reach = shape.North * (length / 2)
	local top, bottom = cell.Ends[1], cell.Ends[2]

	top.WorldCFrame = CFrame.fromMatrix(shape.Middle + reach, shape.North, shape.East)
	bottom.WorldCFrame = CFrame.fromMatrix(shape.Middle - reach, shape.North, shape.East)

	for _, beam in { cell.Edge, cell.Fill } do
		beam.Width0 = width
		beam.Width1 = width
	end

	cell.Placed = true
end

function Cells.Paint(cell: Types.Cell, edge: number, fill: number, heat: number)
	local look = Vector3.new(math.clamp(edge, 0, 1), math.clamp(fill, 0, 1), math.clamp(heat, 0, 1))
	local quantum = Config.Quantum
	local change = look - cell.Shown

	if math.max(math.abs(change.X), math.abs(change.Y), math.abs(change.Z)) < quantum then return end

	cell.Shown = look

	local line = Config.Line
	local colour = ColorSequence.new(line.Color:Lerp(line.Hot, look.Z))

	cell.Edge.Enabled = look.X > quantum
	cell.Fill.Enabled = look.Y > quantum

	if cell.Edge.Enabled then
		cell.Edge.Transparency = NumberSequence.new(1 - look.X)
		cell.Edge.Color = colour
	end

	if cell.Fill.Enabled then
		cell.Fill.Transparency = NumberSequence.new(1 - look.Y)
		cell.Fill.Color = colour
	end
end

function Cells.Clear(active: { [number]: Types.Cell })
	for key, cell in active do
		Cells.Release(cell)
		active[key] = nil
	end
end

return Cells
