--[[@
	**Round**: the way toward a place that doesn't walk a mob into something
	- **`Point`** is the place itself while the way there is open; else a point off to the opener side, bent as little as will do. For short moves asked for again every moment: circling, backing off, fleeing
	- **`Open`** is as far along that way as is open, for picking somewhere to stroll to
	- **A long body** needs room past its nose when it goes forward, not when it sidesteps
	- **Not in the way:** slopes, and whatever it can hop (`Vault`)
]]
local Config = require("./Config")
local Geometry = require("./Geometry")
local Navigator = require("./Navigator")
local Obstacles = require("../World/Obstacles")
local Vault = require("../Body/Movement/Vault")

local Round = {}

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

local function reachOf(mob, direction: Vector3): number
	local body = mob.Body
	local look = flat(mob.Root.CFrame.LookVector)
	local along = if look.Magnitude > 1e-3 then math.max(look.Unit:Dot(direction), 0) else 0

	return math.max(body.Nose * along, body.Radius)
end

local function room(mob, direction: Vector3, length: number): number
	local radius = mob.Body.Radius * Config.Girth
	local hit = workspace:Spherecast(mob.Root.Position, radius, direction * length, Obstacles.Params())

	if not hit or hit.Normal.Y >= Config.Walkable then return length end
	if Vault.Plan(mob, direction, length) then return length end

	return hit.Distance + radius
end

function Round.Open(mob, goal: Vector3): (Vector3, number)
	local position = mob.Root.Position
	local offset = flat(goal - position)
	local distance = offset.Magnitude
	if distance < 1e-3 then return goal, 0 end

	local direction = offset.Unit
	local spare = mob.Body.Nose + Config.Spare
	local open = math.min(room(mob, direction, distance + spare) - spare, distance)

	if open >= distance then return goal, distance end

	return position + direction * math.max(open, 0), math.max(open, 0)
end

function Round.Point(mob, goal: Vector3): Vector3
	if mob.Config.flight or not mob.Config.path or not mob.Root then return goal end

	local position = mob.Root.Position
	local offset = flat(goal - position)
	local distance = offset.Magnitude
	if distance < Config.Near then return goal end

	local nav = Navigator.Of(mob)
	local straight = offset.Unit
	local length = math.min(distance, reachOf(mob, straight) + Config.Look + mob.Speed * Config.Early)

	if room(mob, straight, length) >= length then
		nav.Side = nil
		return goal
	end

	local first = nav.Side or 1
	local best, most, side = straight, -1, first

	for _, degrees in Config.Fan do
		for _, turn in { first, -first } do
			local direction = CFrame.Angles(0, math.rad(degrees * turn), 0):VectorToWorldSpace(straight)
			local open = room(mob, direction, length)

			if open > most then
				best, most, side = direction, open, turn
			end
		end

		if most >= length then break end
	end

	nav.Side = side

	return position + best * math.min(most, length) + Vector3.yAxis * (goal.Y - position.Y)
end

function Round.Clear(mob, to: Vector3): boolean
	local offset = flat(to - mob.Root.Position)
	local distance = Geometry.Planar(to, mob.Root.Position)

	return distance < 1e-3 or room(mob, offset.Unit, distance) >= distance
end

return Round
