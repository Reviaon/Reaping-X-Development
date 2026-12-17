local ProjectileService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/ProjectileService")

local Config = require("./Config")
local Types = require("./Types")

local Flight = {}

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

function Flight.Find(shot: Types.Shot): (RaycastResult?, number, Vector3?)
	local params = ProjectileService.Params(shot, ignored())
	local floor = workspace.FallenPartsDestroyHeight
	local t = 0

	while t < Config.MaxFlight and ProjectileService.PathAt(shot, t).Y > floor do
		local crossing, crossed = ProjectileService.Border(shot, t, t + Config.Step)
		local result, at = ProjectileService.Cast(shot, t, crossed, params)

		if crossing and not result then return nil, crossed end

		local entry, entered = ProjectileService.Entry(shot, t, at)

		if entry then return nil, entered, entry.Position end
		if result then return result, at end

		t += Config.Step
	end

	return nil, t
end

return Flight
