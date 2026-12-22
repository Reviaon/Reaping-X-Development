local RetrievalLibrary = require("@game/ReplicatedStorage/Libraries/CharacterLibrary/RetrievalLibrary")

local Approach = require("./Approach")
local Config = require("./Config")

local Flight = {}

type Plan = RetrievalLibrary.Plan

type Gust = { At: number, Push: Vector3, Side: number, Lift: number, Twist: number }

type Caught = { Catch: number, Overshoot: number }

type Curve = {
	OutOne: Vector3,
	OutTwo: Vector3,
	Heading: Vector3,
	Gusts: { Gust },
}

local curves: { [Plan]: Curve } = setmetatable({}, { __mode = "k" }) :: any
local peaks: { [Caught]: number } = {}

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

local function unit(vector: Vector3, fallback: Vector3): Vector3
	return if vector.Magnitude > 1e-3 then vector.Unit else fallback
end

local function bezier(a: Vector3, b: Vector3, c: Vector3, d: Vector3, s: number): Vector3
	local u = 1 - s
	return a * (u * u * u) + b * (3 * u * u * s) + c * (3 * u * s * s) + d * (s * s * s)
end

local function smooth(value: number): number
	local x = math.clamp(value, 0, 1)
	return x * x * (3 - 2 * x)
end

local function ease(progress: number, start: number, finish: number): number
	local p = math.clamp(progress, 0, 1)
	return (start + finish - 2) * p * p * p + (3 - 2 * start - finish) * p * p + start * p
end

local function gustsOf(plan: Plan, heading: Vector3): { Gust }
	local hold = Config.Hold
	local approach = Config.Approach
	local random = Random.new(plan.Seed + 1)
	local gusts: { Gust } = {
		{ At = plan.Arrive - approach.Late, Push = heading * approach.Carry - Vector3.yAxis * approach.Drop, Side = 1, Lift = 0, Twist = 0 },
	}
	local at = plan.Arrive - approach.Late

	while at < plan.Leave do
		at += random:NextNumber(hold.Every.Min, hold.Every.Max)

		local angle = random:NextNumber(0, math.pi * 2)
		local rise = random:NextNumber(-1, 1) * hold.Vertical
		local push = Vector3.new(math.cos(angle), rise, math.sin(angle)) * random:NextNumber(hold.Push.Min, hold.Push.Max)

		local wing = hold.Wing
		local function either(range: NumberRange): number
			return random:NextNumber(range.Min, range.Max) * (if random:NextNumber() < 0.5 then -1 else 1)
		end

		table.insert(gusts, {
			At = at,
			Push = push,
			Side = if random:NextNumber() < 0.5 then -1 else 1,
			Lift = either(wing.Lift),
			Twist = either(wing.Twist),
		})
	end

	return gusts
end

local function curveOf(plan: Plan): Curve
	local made = curves[plan]
	if made then return made end

	local shape = Config.Path
	local random = Random.new(plan.Seed)
	local function side(range: NumberRange): number
		return random:NextNumber(range.Min, range.Max) * (if random:NextNumber() < 0.5 then -1 else 1)
	end

	local heading = Approach.Heading(plan)
	local outward = flat(plan.Exit - plan.Hover)
	local outRight = unit(outward, Vector3.zAxis):Cross(Vector3.yAxis) * outward.Magnitude
	local outSide = side(shape.Out)
	local climb = plan.Exit.Y - plan.Hover.Y

	made = {
		OutOne = plan.Hover + Vector3.yAxis * climb * shape.Lift + outward * 0.04 + outRight * outSide * 0.08,
		OutTwo = plan.Exit - outward * 0.45 + outRight * outSide,
		Heading = heading,
		Gusts = gustsOf(plan, heading),
	}
	curves[plan] = made

	return made
end

local function route(plan: Plan, now: number): Vector3
	if now < plan.Arrive then return Approach.Position(plan, now) end

	if now >= plan.Leave then
		local curve = curveOf(plan)
		local progress = math.clamp((now - plan.Leave) / math.max(plan.Gone - plan.Leave, 1e-3), 0, 1)
		return bezier(plan.Hover, curve.OutOne, curve.OutTwo, plan.Exit, ease(progress, 0, Config.Path.Vanish))
	end

	return plan.Hover
end

local function strength(plan: Plan, now: number): number
	local wobble = Config.Wobble

	if now < plan.Arrive then
		return wobble.Flight + (wobble.Arrive - wobble.Flight) * smooth(1 - (plan.Arrive - now) / wobble.Blend)
	elseif now < plan.Settled then
		local settling = (now - plan.Arrive) / math.max(plan.Settled - plan.Arrive, 1e-3)
		return wobble.Arrive + (wobble.Steady - wobble.Arrive) * smooth(settling)
	elseif now < plan.Grabbed then
		return wobble.Steady
	elseif now < plan.Leave then
		local loading = (now - plan.Grabbed) / math.max(plan.Leave - plan.Grabbed, 1e-3)
		return wobble.Steady + (wobble.Loaded - wobble.Steady) * smooth(loading)
	end

	return wobble.Loaded + (wobble.Flight - wobble.Loaded) * smooth((now - plan.Leave) / wobble.Blend)
end

local function noise(plan: Plan, lane: number, now: number, rate: number): number
	return math.noise(plan.Seed * 0.013 + lane * 17.3, now * rate, lane * 3.1) * 2
end

local function drift(plan: Plan, now: number): Vector3
	local wobble = Config.Wobble
	local amount = strength(plan, now)
	local slow = Vector3.new(noise(plan, 1, now, wobble.Rate), noise(plan, 2, now, wobble.Rate) * wobble.Vertical, noise(plan, 3, now, wobble.Rate)) * amount
	local bumps = Vector3.new(noise(plan, 5, now, wobble.BumpRate), noise(plan, 6, now, wobble.BumpRate), noise(plan, 7, now, wobble.BumpRate)) * wobble.Bumps

	return slow + bumps
end

local function response(age: number, caught: Caught): number
	local x = caught.Catch * age
	return x * x * x * math.exp(-x) * math.cos(caught.Overshoot * age)
end

local function peakOf(caught: Caught): number
	local made = peaks[caught]
	if made then return made end

	local most = 1e-3
	for index = 1, 400 do
		most = math.max(most, math.abs(response(index * 0.02, caught)))
	end
	peaks[caught] = most

	return most
end

local function holding(plan: Plan, now: number): number
	local blend = Config.Hold.Blend
	return smooth((now - plan.Arrive + blend) / blend) * (1 - smooth((now - plan.Leave) / blend))
end

local function corrections(plan: Plan, now: number): Vector3
	local share = holding(plan, now)
	if share <= 0 then return Vector3.zero end

	local hold = Config.Hold
	local life = hold.Life
	local scale = share / peakOf(hold)
	local offset = Vector3.zero

	for _, gust in curveOf(plan).Gusts do
		local age = now - gust.At
		if age < 0 then break end
		if age < life then
			offset += gust.Push * (response(age, hold) * scale)
		end
	end

	return offset
end

function Flight.Position(plan: Plan, now: number): Vector3
	return route(plan, now) + drift(plan, now) + corrections(plan, now)
end

function Flight.Still(plan: Plan): CFrame
	return CFrame.lookAt(plan.Hover, plan.Hover + curveOf(plan).Heading)
end

local function pull(plan: Plan, now: number, step: number): Vector3
	local at = math.clamp(now, plan.Start + step, plan.Gone - step)
	return (Flight.Position(plan, at + step) - Flight.Position(plan, at) * 2 + Flight.Position(plan, at - step)) / (step * step)
end

local function speed(plan: Plan, now: number, step: number): Vector3
	local at = math.clamp(now, plan.Start + step, plan.Gone - step)
	return (route(plan, at + step) - route(plan, at - step)) / (step * 2)
end

local function thrown(plan: Plan, now: number): (Vector2, Vector2)
	local hold = Config.Hold
	local share = holding(plan, now)
	local left, right = Vector2.zero, Vector2.zero
	if share <= 0 then return left, right end

	local scale = share / peakOf(hold.Wing)

	for _, gust in curveOf(plan).Gusts do
		local age = now - gust.At
		if age < 0 then break end
		if age >= hold.Life then continue end

		local off = Vector2.new(gust.Twist, gust.Lift) * (response(age, hold.Wing) * scale)
		local other = off * -hold.Wing.Other

		left += if gust.Side < 0 then off else other
		right += if gust.Side < 0 then other else off
	end

	return left, right
end

local function ride(plan: Plan, now: number): (number, number, number)
	local rotors = Config.Rotors
	local amount = rotors.Ride * (rotors.Flying + (1 - rotors.Flying) * holding(plan, now))
	local left, right = thrown(plan, now)
	local port, starboard = left.Y + noise(plan, 8, now, rotors.Rate) * amount, right.Y + noise(plan, 9, now, rotors.Rate) * amount
	local across = rotors.Out * Config.Scale * 2

	return (port + starboard) / 2, math.atan2(starboard - port, across), math.atan2(right.X - left.X, across)
end

local function lean(plan: Plan, now: number, forward: Vector3, right: Vector3): (number, number)
	local tilt = Config.Tilt
	local ahead = now + tilt.Lead
	local acceleration = pull(plan, ahead, tilt.Smooth)
	local velocity = speed(plan, ahead, tilt.Smooth)
	local flying = math.clamp(velocity:Dot(forward) / tilt.Speed, -1, 1)
	local climbing = math.clamp(velocity.Y / tilt.Speed, -1, 1) * math.abs(flying) * tilt.Climb

	local level = flat(velocity)
	local moving = smooth((level.Magnitude - tilt.Still) / math.max(tilt.Turn - tilt.Still, 1e-3))
	local along = unit(forward * (1 - moving) + unit(level, forward) * moving, forward)
	local across = unit(right * (1 - moving) + unit(level:Cross(Vector3.yAxis), right) * moving, right)

	return climbing - flying * tilt.Cruise - acceleration:Dot(along) * tilt.Pitch, -acceleration:Dot(across) * tilt.Roll
end

local function soft(angle: number, most: number): number
	local turn = math.pi / 2
	return most / turn * math.atan(turn * angle / most)
end

local function nose(plan: Plan, now: number): Vector3
	local step = Config.Tilt.Sample
	if now >= plan.Arrive then return flat(speed(plan, now, step)) end

	return flat(speed(plan, math.min(now + Config.Approach.Nose, plan.Arrive), step))
end

function Flight.Velocity(plan: Plan, now: number): Vector3
	return speed(plan, now, Config.Tilt.Sample)
end

function Flight.Floor(plan: Plan, now: number): number
	return if now < plan.Arrive then Approach.Floor(plan, now) else plan.Ground.Y
end

function Flight.Pose(plan: Plan, now: number): (CFrame, Vector3)
	local tilt = Config.Tilt
	local velocity = nose(plan, now)

	local curve = curveOf(plan)
	local moving = smooth((velocity.Magnitude - tilt.Still) / math.max(tilt.Turn - tilt.Still, 1e-3))
	local facing = unit(curve.Heading * (1 - moving) + unit(velocity, curve.Heading) * moving, curve.Heading)
	local rise, rock, twist = ride(plan, now)
	local yaw = noise(plan, 4, now, Config.Wobble.Rate) * Config.Wobble.Yaw * (1 - moving * 0.6) + twist
	local forward = CFrame.Angles(0, yaw, 0):VectorToWorldSpace(facing)

	local pitch, roll = lean(plan, now, forward, forward:Cross(Vector3.yAxis))
	local turn = CFrame.Angles(soft(pitch, tilt.Max), 0, soft(roll + rock, tilt.Max))

	local here = Flight.Position(plan, now)
	local hung = Vector3.yAxis * (Config.Rotors.Up * Config.Scale)

	return CFrame.lookAt(here, here + forward) * CFrame.new(hung + Vector3.yAxis * rise) * turn * CFrame.new(-hung), pull(plan, now, tilt.Sample)
end

return Flight
