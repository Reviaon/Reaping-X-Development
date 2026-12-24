--[[@
	**Lead**: sends a mob to look round a place it has reason to go to, without knowing who is there (`Blackboard.Search`, run by the `Search` state)
	- **Used by** a shot from far off (`Combat/Reactions/Shot`) and a distant noise (`Senses/Hearing`); `cause` is what `ai` says it is looking for
	- **Settings:** `time` seconds in all, looking round `radius` studs; `speed` on the way, dropping to a walk inside `ease` studs; at most `reach` studs of travel
	- **Off limits:** a place it may not go is shortened to the nearest share of the way it may
]]
local Bounds = require("../World/Bounds")

local Lead = {}

local SHARES = { 1, 0.66, 0.33 }

export type Settings = {
	time: number,
	radius: number,
	speed: string | number,
	ease: number?,
	reach: number?,
}

local function goalFor(mob, place: Vector3, reach: number): Vector3?
	local here = mob.Root.Position
	local way = Vector3.new(place.X - here.X, 0, place.Z - here.Z)
	if way.Magnitude < 1 then return nil end

	local distance = math.min(way.Magnitude, reach)

	for _, share in SHARES do
		local goal = here + way.Unit * distance * share

		if not Bounds.OffLimits(goal) then
			return goal
		end
	end

	return nil
end

function Lead.Follow(mob, place: Vector3, settings: Settings, cause: string): boolean
	local goal = goalFor(mob, place, settings.reach or math.huge)
	if not goal then return false end

	local blackboard = mob.Blackboard

	blackboard.Search = {
		Target = nil,
		Position = goal,
		Until = os.clock() + settings.time,
		Radius = settings.radius,
		Speed = settings.speed,
		Ease = settings.ease,
		Cause = cause,
	}
	blackboard.Returning = false
	blackboard.Retreating = false

	return true
end

return Lead
