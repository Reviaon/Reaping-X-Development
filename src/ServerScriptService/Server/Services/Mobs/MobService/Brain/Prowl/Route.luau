--[[@
	**Route**: where a pack goes next, and the way there
	- **A leg** ends somewhere on dry ground inside the arena's habitat, `leg` studs off, bent at most `turn` from the last one, or toward a scent
	- **Only places it can walk to:** each try is pathfound first, and the leader follows that path; a pack that ran straight at a far point ended up stranded on a hillside
]]
local PathfindingService = game:GetService("PathfindingService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local MobTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/MobTypes")

local Bounds = require("../../World/Bounds")
local Obstacles = require("../../World/Obstacles")
local Types = require("./Types")

local Route = {}

local TRIES = 14
local PATHS = 6
local ROOMY = 3
local ABOVE = 60
local BELOW = 160
local WIDEN = 0.25

local random = Random.new()

local function flat(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

function Route.Allowed(point: Vector3): boolean
	return not Bounds.OffLimits(point) and Jloader.GetService("EnvironmentService"):InHabitat(point)
end

local function ground(point: Vector3): Vector3?
	local hit = workspace:Raycast(point + Vector3.new(0, ABOVE, 0), Vector3.new(0, -BELOW, 0), Obstacles.Params())
	if not hit or hit.Material == Enum.Material.Water then return nil end
	if Jloader.GlobalFunctions.Water.Submerged(hit.Position - Vector3.yAxis * 0.5) then return nil end

	return hit.Position
end

local function walk(path: Path, from: Vector3, to: Vector3): { Vector3 }?
	local ok = pcall(path.ComputeAsync, path, from, to)
	if not ok or path.Status ~= Enum.PathStatus.Success then return nil end

	local way = {}

	for _, waypoint in path:GetWaypoints() do
		if not Route.Allowed(waypoint.Position) then return nil end

		table.insert(way, waypoint.Position)
	end

	return way
end

function Route.Leg(mob, plan: Types.Plan, settings: MobTypes.Prowl, toward: Vector3?): { Vector3 }?
	local from = mob.Root.Position
	local bend = math.rad(if toward then settings.scent.drift else settings.turn)
	local most = settings.leg[2]
	local heading = plan.Heading

	if toward then
		heading = math.atan2(toward.Z - from.Z, toward.X - from.X)
		most = math.clamp(flat(toward, from), settings.leg[1], most)
	end

	local found = mob.Config.path or {}
	local function pathOf(clearance: number): Path
		return PathfindingService:CreatePath({
			AgentRadius = mob.Body.Radius + clearance,
			AgentHeight = found.agent_height or 6,
			AgentCanJump = false,
		})
	end

	local path = pathOf(found.clearance or 0)
	local paths = 0

	for try = 1, TRIES do
		local angle = heading + random:NextNumber(-bend, bend) * (1 + (try - 1) * WIDEN)
		local point = from + Vector3.new(math.cos(angle), 0, math.sin(angle)) * random:NextNumber(settings.leg[1], most)

		if flat(point, plan.Den) > settings.range or not Route.Allowed(point) then continue end

		local spot = ground(point)
		if not spot then continue end

		local way = walk(path, from, spot)

		if way then
			plan.Heading = angle
			return way
		end

		paths += 1
		if paths >= PATHS or mob.Dead then break end

		if paths == ROOMY then
			path = pathOf(0)
		end
	end

	return nil
end

return Route
