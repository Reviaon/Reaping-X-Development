local Ground = {}

local params: RaycastParams? = nil

function Ground.Params(): RaycastParams
	if params then return params end

	local world = workspace:WaitForChild("World")
	local made = RaycastParams.new()

	made.FilterType = Enum.RaycastFilterType.Exclude
	made.IgnoreWater = true
	made.RespectCanCollide = true
	made.FilterDescendantsInstances = { world:WaitForChild("Live"), world:WaitForChild("Visuals") }
	params = made

	return made
end

return Ground
