local ProjectileService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/ProjectileService")

local Config = require("./Config")
local Types = require("./Types")

local Landing = {}

local function ignored(): { Instance }
	local list: { Instance } = {}

	for _, path in Config.Unstickable do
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

function Landing.Find(shot: Types.Shot): (RaycastResult?, number)
	local params = ProjectileService.Params(shot, ignored())
	local floor = workspace.FallenPartsDestroyHeight
	local t = 0

	while t < Config.MaxFlight and ProjectileService.PathAt(shot, t).Y > floor do
		local result, at = ProjectileService.Cast(shot, t, t + Config.Step, params)
		if result then return result, at end

		t += Config.Step
	end

	return nil, t
end

function Landing.Ground(position: Vector3): RaycastResult?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignored()
	params.RespectCanCollide = true

	return workspace:Raycast(position + Vector3.yAxis * Config.DropUp, Vector3.yAxis * -(Config.DropUp + Config.DropDepth), params)
end

return Landing
