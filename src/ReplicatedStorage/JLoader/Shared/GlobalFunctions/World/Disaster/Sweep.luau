--[[@
	**Sweep**: a disaster that crosses its sector from the outside in, as the time it reaches each point
	- **`Arrives`** is all of it: the server burns with it, clients draw with it and mobs run from it, so nothing about where it is needs sending
	- Ragged by noise over the ground, and later towards the sector's sides, so it comes on as a tongue and not a wall
]]
local Config = require("./Config")
local Types = require("./Types")

local Sweep = {}

local FLAT = Vector3.new(1, 0, 1)

local function wrap(angle: number): number
	return (angle + math.pi) % (math.pi * 2) - math.pi
end

function Sweep.Polar(centre: Vector3, bearing: number, x: number, z: number): (number, number)
	local dx, dz = x - centre.X, z - centre.Z
	return math.sqrt(dx * dx + dz * dz), wrap(math.atan2(dz, dx) - bearing)
end

function Sweep.Seconds(definition: Types.Definition, length: number): number
	return (length + definition.Bow + definition.Ragged) / definition.Speed
end

function Sweep.Arrives(plan: Types.Plan, definition: Types.Definition, x: number, z: number): number?
	local radius, angle = Sweep.Polar(plan.Centre, plan.Bearing, x, z)
	if radius > plan.From or radius < plan.To then return nil end

	local grain = definition.Grain
	local aside = math.abs(angle) / plan.Half + math.noise(radius / grain, plan.Seed, math.sign(angle)) * Config.Fray
	if aside > 1 then return nil end

	local bow = math.max(aside, 0)
	local rough = math.clamp(0.5 + math.noise(x / grain, z / grain, plan.Seed), 0, 1)
	local at = plan.Start + (plan.From - radius + definition.Bow * bow * bow + definition.Ragged * rough) / definition.Speed

	return if at <= plan.Until then at else nil
end

function Sweep.Away(plan: Types.Plan, definition: Types.Definition, point: Vector3): Vector3
	local radius, angle = Sweep.Polar(plan.Centre, plan.Bearing, point.X, point.Z)
	local outward = (point - plan.Centre) * FLAT
	local inward = if outward.Magnitude > 1e-3 then -outward.Unit else Vector3.xAxis
	local side = Vector3.new(inward.Z, 0, -inward.X) * (if angle >= 0 then 1 else -1)
	local escape = math.max(plan.Half - math.abs(angle), 0) * radius
	local across = math.max(1 - escape / definition.Flee.Across, 0.1)
	local along = math.clamp((radius - plan.To) / definition.Flee.Across, 0, 1)

	return (side * across + inward * along * (1 - across * 0.7)).Unit
end

return Sweep
