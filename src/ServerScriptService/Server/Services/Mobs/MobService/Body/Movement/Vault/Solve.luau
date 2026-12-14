local Config = require("./Config")

local Solve = {}

local function rise(plan, vault, s: number): number
	local at = math.clamp(s, Config.Edge, 1 - Config.Edge)
	local floor = plan.Feet + (plan.Landing.Y - plan.Feet) * at
	local need = plan.Top + vault.clearance - floor

	return need / (4 * at * (1 - at))
end

function Solve.Arc(plan, body, vault, speed: number): (number, number)
	local distance = plan.Distance
	local legs = body.HalfLength * vault.length_clear
	local first = (plan.Face - legs) / distance
	local last = (plan.Far + legs) / distance
	local height = math.max(rise(plan, vault, first), rise(plan, vault, last), 0)
	local airtime = math.max(math.sqrt(8 * height / vault.gravity), distance / math.max(speed, vault.min_speed), Config.MinAirtime)

	return math.max(height, vault.gravity * airtime * airtime / 8), airtime
end

return Solve
