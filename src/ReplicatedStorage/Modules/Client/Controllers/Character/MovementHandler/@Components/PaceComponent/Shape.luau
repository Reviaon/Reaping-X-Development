local Types = require("./Types")

type Rates = Types.Rates

local Shape = {}

local function toward(from: number, to: number, most: number): number
	return from + math.clamp(to - from, -most, most)
end

local function pull(rates: Rates, speed: number, goal: number): number
	return rates.Start * (1 + rates.Kick * math.clamp(1 - speed / math.max(goal, 1), 0, 1))
end

function Shape.Step(velocity: Vector3, target: Vector3, rates: Rates, dt: number): Vector3
	local speed, goal = velocity.Magnitude, target.Magnitude

	if speed < 1 then
		local offset = target - velocity
		local most = (if goal > speed then pull(rates, speed, goal) else rates.Brake) * dt

		return if offset.Magnitude <= most then target else velocity + offset.Unit * most
	end

	local heading = velocity / speed
	local along = target:Dot(heading)
	local side = target - heading * along
	local rate = if along > speed then pull(rates, speed, goal) elseif along < 0 then rates.Turn else rates.Brake
	local across = math.min(side.Magnitude, rates.Turn * dt)

	return heading * toward(speed, along, rate * dt) + (if across > 0 then side.Unit * across else Vector3.zero)
end

return Shape
