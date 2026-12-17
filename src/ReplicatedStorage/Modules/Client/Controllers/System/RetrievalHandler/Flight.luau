local RetrievalLibrary = require("@game/ReplicatedStorage/Libraries/CharacterLibrary/RetrievalLibrary")

local Config = require("./Config")

local Flight = {}

type Plan = RetrievalLibrary.Plan

type Gust = { At: number, Push: Vector3 }

type Curve = {
	InOne: Vector3,
	InTwo: Vector3,
	OutOne: Vector3,
	OutTwo: Vector3,
	Heading: Vector3,
	Gusts: { Gust },
}

local curves: { [Plan]: Curve } = setmetatable({}, { __mode = "k" }) :: any
local peak: number? = nil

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

local function gustsOf(plan: Plan): { Gust }
	local hold = Config.Hold
	local random = Random.new(plan.Seed + 1)
	local gusts = {}
	local at = plan.Arrive - hold.Blend

	while at < plan.Leave do
		at += random:NextNumber(hold.Every.Min, hold.Every.Max)

		local angle = random:NextNumber(0, math.pi * 2)
		local rise = random:NextNumber(-1, 1) * hold.Vertical
		local push = Vector3.new(math.cos(angle), rise, math.sin(angle)) * random:NextNumber(hold.Push.Min, hold.Push.Max)

		table.insert(gusts, { At = at, Push = push })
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

	local inward = flat(plan.Hover - plan.Spawn)
	local inRight = unit(inward, Vector3.zAxis):Cross(Vector3.yAxis) * inward.Magnitude
	local inSide = side(shape.In)
	local drop = plan.Spawn.Y - plan.Hover.Y
	local inTwo = plan.Hover - inward * shape.Ease + inRight * inSide * 0.5 + Vector3.yAxis * drop * shape.Settle

	local outward = flat(plan.Exit - plan.Hover)
	local outRight = unit(outward, Vector3.zAxis):Cross(Vector3.yAxis) * outward.Magnitude
	local outSide = side(shape.Out)
	local climb = plan.Exit.Y - plan.Hover.Y

	made = {
		InOne = plan.Spawn + inward * 0.4 + inRight * inSide,
		InTwo = inTwo,
		OutOne = plan.Hover + Vector3.yAxis * climb * shape.Lift + outward * 0.04 + outRight * outSide * 0.08,
		OutTwo = plan.Exit - outward * 0.45 + outRight * outSide,
		Heading = unit(flat(plan.Hover - inTwo), unit(inward, Vector3.zAxis)),
		Gusts = gustsOf(plan),
	}
	curves[plan] = made

	return made
end

local function route(plan: Plan, now: number): Vector3
	local curve = curveOf(plan)

	if now <= plan.Arrive then
		local progress = math.clamp((now - plan.Start) / math.max(plan.Arrive - plan.Start, 1e-3), 0, 1)
		return bezier(plan.Spawn, curve.InOne, curve.InTwo, plan.Hover, ease(progress, Config.Path.Emerge, 0))
	end

	if now >= plan.Leave then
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

local function response(age: number): number
	local hold = Config.Hold
	local x = hold.Catch * age
	return x * x * x * math.exp(-x) * math.cos(hold.Overshoot * age)
end

local function peakOf(): number
	if peak then return peak end

	local most = 1e-3
	for index = 1, 400 do
		most = math.max(most, math.abs(response(index * 0.02)))
	end
	peak = most

	return most
end

local function holding(plan: Plan, now: number): number
	local blend = Config.Hold.Blend
	return smooth((now - plan.Arrive + blend) / blend) * (1 - smooth((now - plan.Leave) / blend))
end

local function corrections(plan: Plan, now: number): Vector3
	local share = holding(plan, now)
	if share <= 0 then return Vector3.zero end

	local life = Config.Hold.Life
	local scale = share / peakOf()
	local offset = Vector3.zero

	for _, gust in curveOf(plan).Gusts do
		local age = now - gust.At
		if age < 0 then break end
		if age < life then
			offset += gust.Push * (response(age) * scale)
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

function Flight.Pose(plan: Plan, now: number): (CFrame, Vector3)
	local tilt = Config.Tilt
	local step = tilt.Sample
	local here = Flight.Position(plan, now)
	local before = Flight.Position(plan, now - step)
	local after = Flight.Position(plan, now + step)
	local acceleration = (after - here * 2 + before) / (step * step)
	local velocity = flat(route(plan, now + step) - route(plan, now - step)) / (step * 2)

	local curve = curveOf(plan)
	local moving = smooth((velocity.Magnitude - tilt.Still) / math.max(tilt.Turn - tilt.Still, 1e-3))
	local facing = unit(curve.Heading * (1 - moving) + unit(velocity, curve.Heading) * moving, curve.Heading)
	local yaw = noise(plan, 4, now, Config.Wobble.Rate) * Config.Wobble.Yaw * (1 - moving * 0.6)
	local forward = CFrame.Angles(0, yaw, 0):VectorToWorldSpace(facing)
	local right = forward:Cross(Vector3.yAxis)

	local sway = Config.Sway
	local rocking = holding(plan, now)
	local pitch = math.clamp(-acceleration:Dot(forward) * tilt.Pitch + noise(plan, 8, now, sway.Rate) * sway.Pitch * rocking, -tilt.Max, tilt.Max)
	local roll = math.clamp(-acceleration:Dot(right) * tilt.Roll + noise(plan, 9, now, sway.Rate) * sway.Roll * rocking, -tilt.Max, tilt.Max)

	return CFrame.lookAt(here, here + forward) * CFrame.Angles(pitch, 0, roll), acceleration
end

return Flight
