--[[@
	**Wildfire**: burns whoever the front is over, and leaves the ground behind it black
	- **Bodies** (`FireService:Field`): the front is flames like any other, so they catch from the ground up, one part at a time, and water, rolls and dives put them out
	- **`Scars`**: each plant chars as the front reaches it and hides nobody from then on; the canopy over it blackens. A map used again gets its own colours back. What it will burn is listed over the first few frames, in the order it is reached
]]
local Jloader = require("@game/ReplicatedStorage/JLoader")
local Disaster = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Disaster")

local Config = require("@self/Config")
local Scars = require("@self/Scars")

local Wildfire = {
	Begin = Scars.Gather,
	Step = Scars.Step,
	End = Scars.Drop,
	Restore = Scars.Restore,
}

local rays = RaycastParams.new()
rays.FilterType = Enum.RaycastFilterType.Include
rays.RespectCanCollide = true

local function ground(): Instance?
	local found: Instance? = workspace

	for _, segment in Config.Ground do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

local function ablaze(point: Vector3): boolean
	local plan = Disaster.Plan()
	if not plan or plan.Kind ~= script.Name or not Disaster.Over(point) then return false end

	local map = ground()
	rays.FilterDescendantsInstances = if map then { workspace.Terrain, map } else { workspace.Terrain }

	return workspace:Raycast(point, Vector3.new(0, -Config.Reach, 0), rays) ~= nil
end

function Wildfire.Ready()
	Jloader.GetService("FireService"):Field(ablaze)
end

return Wildfire
