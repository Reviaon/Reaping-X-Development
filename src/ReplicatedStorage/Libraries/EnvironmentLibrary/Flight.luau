local Types = require("./Types")

type Body = Types.Body
type Seat = Types.Seat

local Flight = {}

local UP = Vector3.yAxis

local function approach(rate: number, delta: number): number
	return 1 - math.exp(-math.max(rate, 0) * delta)
end

local function turn(heading: Vector3, towards: Vector3, share: number): Vector3
	local mixed = heading:Lerp(towards, share)

	if mixed.Magnitude < 1e-3 then
		mixed = heading:Cross(UP)
	end

	return mixed.Unit
end

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

function Flight.new(position: Vector3, heading: Vector3, seed: number): Body
	return {
		Position = position,
		Velocity = Vector3.zero,
		Heading = heading,
		Goal = nil,
		GoalSpeed = 0,
		Follow = nil,
		Seat = nil,
		SeatLast = nil,
		Sitting = false,
		Time = 0,
		Seed = seed,
	}
end

function Flight.FlyTo(body: Body, point: Vector3, speed: number)
	body.Goal = point
	body.GoalSpeed = speed
	body.Follow = nil
end

function Flight.Chase(body: Body, seat: Seat, speed: number)
	body.Follow = seat
	body.GoalSpeed = speed
	body.Seat = nil
	body.Sitting = false
end

function Flight.Arrived(body: Body, def: any): boolean
	return body.Goal ~= nil and (body.Goal - body.Position).Magnitude <= def.Flight.Arrive
end

function Flight.SitOn(body: Body, seat: Seat, speed: number)
	body.Seat = seat
	body.SeatLast = nil
	body.Sitting = false
	body.Goal = nil
	body.Follow = nil
	body.GoalSpeed = speed
end

function Flight.TakeOff(body: Body, def: any)
	body.Seat = nil
	body.SeatLast = nil
	body.Sitting = false
	body.Follow = nil
	body.Velocity = UP * def.Flight.Speed * 0.5
end

function Flight.SeatAt(seat: Seat?): CFrame?
	if not seat or not seat.Part.Parent then return nil end

	return seat.Part.CFrame * seat.Offset
end

local function land(body: Body, def: any, seat: CFrame, turned: CFrame, delta: number): CFrame
	if body.SeatLast then
		body.Position += seat.Position - body.SeatLast
	end

	body.SeatLast = seat.Position

	local away = seat.Position - body.Position
	local distance = away.Magnitude

	if distance <= 0.2 then
		body.Sitting = true
		body.Velocity = Vector3.zero
		body.Position = seat.Position

		return seat * turned
	end

	local speed = math.min(def.Perch.LandSpeed + distance, math.max(body.GoalSpeed, def.Flight.Speed))

	body.Position += away.Unit * math.min(speed * delta, distance)
	body.Velocity = away.Unit * speed

	local level = flat(away)

	if level.Magnitude > 1e-3 then
		body.Heading = turn(body.Heading, level.Unit, approach(def.Flight.Turn, delta))
	end

	local settle = math.clamp(1 - distance / 3, 0, 1)
	local facing = CFrame.lookAt(body.Position, body.Position + body.Heading)

	return facing:Lerp(CFrame.new(body.Position) * seat.Rotation, settle) * turned
end

function Flight.Step(body: Body, def: any, delta: number): CFrame?
	body.Time += delta

	local flight = def.Flight
	local turned = CFrame.Angles(0, math.rad(def.FacingTurn), 0)

	if body.Seat then
		local seat = Flight.SeatAt(body.Seat)

		if not seat then
			Flight.TakeOff(body, def)
			return nil
		end

		if body.Sitting then
			body.Position = seat.Position
			return seat * turned
		end

		return land(body, def, seat, turned, delta)
	end

	if body.Follow then
		local chased = Flight.SeatAt(body.Follow)

		if chased then
			body.Goal = chased.Position
		else
			body.Follow = nil
		end
	end

	local goal = body.Goal or body.Position
	local away = goal - body.Position
	local distance = away.Magnitude
	local wanted = if distance > 1e-3 then away.Unit * math.min(body.GoalSpeed, distance * 2) else Vector3.zero

	body.Velocity = body.Velocity:Lerp(wanted, approach(flight.Turn, delta))
	body.Position += body.Velocity * delta

	local level = flat(body.Velocity)

	if level.Magnitude > 0.05 then
		body.Heading = turn(body.Heading, level.Unit, approach(flight.Turn, delta))
	end

	local side = body.Heading:Cross(UP)
	local bob = math.sin((body.Time * flight.BobRate + body.Seed) * math.pi * 2) * flight.Bob
	local weave = math.noise(body.Time * 0.7, body.Seed) * flight.Weave * 2
	local shown = body.Position + UP * bob + side * weave

	return CFrame.lookAt(shown, shown + body.Heading) * turned
end

return Flight
