--[[@
	**Scout**: looks for another way to someone a mob can't path to
	- **Each `Next`** picks ground round the target, level with them for choice, on a side not tried yet, and paths to it
	- **`Spot`** is as near as that path gets, set once it is found; the mob goes there to see. With no path data at all it is the ground picked
	- **Packmates** start on different sides (`from`)
]]
local Jloader = require("@game/ReplicatedStorage/JLoader")

local Bounds = require("../World/Bounds")
local Obstacles = require("../World/Obstacles")
local Queue = require("./Queue")

local Scout = {}

export type Scout = {
	Nav: any,
	Spot: Vector3?,
	Tried: { Vector3 },
	NextAt: number,
}

local LOOKS = 9
local ABOVE = 14
local BELOW = 90
local COST = { Height = 1.6, Out = 0.35, Far = 0.12, Tried = 40, Side = 0.12 }
local NEAR = 14
local KEPT = 8
local PAUSE = 1

local random = Random.new()

local function flat(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function note(scout: Scout, spot: Vector3)
	table.insert(scout.Tried, spot)

	if #scout.Tried > KEPT then
		table.remove(scout.Tried, 1)
	end
end

local function tried(scout: Scout, spot: Vector3): boolean
	for _, other in scout.Tried do
		if (other - spot).Magnitude < NEAR then return true end
	end

	return false
end

function Scout.new(): Scout
	return { Nav = {}, Spot = nil, Tried = {}, NextAt = 0 }
end

function Scout.Ground(target: Vector3, angle: number, out: number): Vector3?
	local point = target + Vector3.new(math.cos(angle), 0, math.sin(angle)) * out
	local hit = workspace:Raycast(point + Vector3.yAxis * ABOVE, Vector3.yAxis * -(ABOVE + BELOW), Obstacles.Params())
	if not hit or hit.Material == Enum.Material.Water or Bounds.OffLimits(hit.Position) then return nil end
	if Jloader.GlobalFunctions.Water.Submerged(hit.Position - Vector3.yAxis * 0.5) then return nil end

	return hit.Position
end

function Scout.Busy(scout: Scout): boolean
	return Queue.Busy(scout.Nav)
end

function Scout.Next(mob, scout: Scout, target: Vector3, ring: { number }, from: number)
	local now = os.clock()
	if Queue.Busy(scout.Nav) or now < scout.NextAt then return end

	scout.Spot = nil
	scout.NextAt = now + PAUSE

	local here = mob.Root.Position
	local best, least = nil, math.huge

	for look = 1, LOOKS do
		local turn = (look - 1) / LOOKS * math.pi * 2 + random:NextNumber(-0.3, 0.3)
		local out = random:NextNumber(ring[1], ring[2])
		local spot = Scout.Ground(target, from + turn, out)
		if not spot then continue end

		local cost = math.abs(target.Y - spot.Y) * COST.Height
			+ out * COST.Out
			+ flat(spot, here) * COST.Far
			+ math.min(turn, math.pi * 2 - turn) * out * COST.Side
			+ (if tried(scout, spot) then COST.Tried else 0)

		if cost < least then
			best, least = spot, cost
		end
	end

	if not best then return end

	note(scout, best)

	Queue.Request(scout.Nav, mob, here, best, mob.Config.path, function(_, waypoints: { PathWaypoint }?)
		if mob.Dead then return end

		local ends = if waypoints and #waypoints > 0 then waypoints[#waypoints].Position else best

		note(scout, ends)
		scout.Spot = ends
	end)
end

return Scout
