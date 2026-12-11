local Config = require("./Config")

local Room = {}

local DOWN = -Vector3.yAxis

local function params(character: Model): RaycastParams
	local ignore: { Instance } = { character }
	local world = workspace:FindFirstChild("World")

	for _, name in Config.Room.Ignore do
		local folder = world and world:FindFirstChild(name)

		if folder then
			table.insert(ignore, folder)
		end
	end

	local result = RaycastParams.new()
	result.FilterType = Enum.RaycastFilterType.Exclude
	result.FilterDescendantsInstances = ignore
	result.RespectCanCollide = true

	return result
end

function Room.Ahead(character: Model?, root: BasePart?, direction: Vector3): number
	local settings = Config.Room
	if not character or not root then return settings.Look end

	local query = params(character)
	local origin = root.Position
	local under = workspace:Raycast(origin, DOWN * (settings.Rise + settings.Look), query)
	if not under then return settings.Look end

	local floor = under.Position.Y
	local travelled = 0

	while travelled < settings.Look do
		local next = math.min(travelled + settings.Step, settings.Look)
		local top = origin.Y + settings.Rise
		local from = Vector3.new(origin.X, top, origin.Z) + direction * next
		local hit = workspace:Raycast(from, DOWN * (top - floor + settings.Drop), query)

		if not hit then return travelled end

		floor = hit.Position.Y
		travelled = next
	end

	return settings.Look
end

return Room
