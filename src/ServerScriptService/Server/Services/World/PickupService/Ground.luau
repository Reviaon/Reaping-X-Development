local Config = require("./Config")

local Ground = {}

local random = Random.new()

local function ignored(): { Instance }
	local list: { Instance } = {}

	for _, path in Config.Ground.Ignored do
		local found: Instance? = workspace

		for _, segment in path do
			found = found and found:FindFirstChild(segment)
		end

		if found then
			table.insert(list, found)
		end
	end

	return list
end

function Ground.Near(position: Vector3, scatter: number?): CFrame?
	local settings = Config.Ground
	local angle = random:NextNumber(0, 2 * math.pi)
	local side = Vector3.new(math.cos(angle), 0, math.sin(angle))
	local from = position + side * random:NextNumber(0, scatter or 0)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignored()
	params.RespectCanCollide = true

	local result = workspace:Raycast(from + Vector3.yAxis * settings.Up, Vector3.yAxis * -(settings.Up + settings.Depth), params)
	if not result then return nil end

	local across = side:Cross(result.Normal)
	local look = if across.Magnitude > 1e-3 then across.Unit else Vector3.xAxis

	return CFrame.lookAlong(result.Position, look, result.Normal)
end

return Ground
