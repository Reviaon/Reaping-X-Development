local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")

local Perch = require("./Spots/Perch")
local Rays = require("./Spots/Rays")
local Relay = require("./Relay")
local Types = require("../Types")

type Critter = Types.Critter
type Group = Types.Group
type Seat = Types.Seat

local Flight = EnvironmentLibrary.Flight

local Critter = {}

local lastId = 0

function Critter.Between(rng: Random, range: NumberRange): number
	return rng:NextNumber(range.Min, range.Max)
end

local between = Critter.Between

local function model(group: Group): string
	local def, rng = group.Kind.Def, group.Kind.Rng
	local total = 0
	local last = ""

	for _, weight in def.Models do
		total += weight
	end

	local roll = rng:NextNumber(0, total)

	for name, weight in def.Models do
		last = name
		roll -= weight

		if roll <= 0 then
			return name
		end
	end

	return last
end

function Critter.Wander(critter: Critter): Vector3
	local def, rng = critter.Kind.Def, critter.Kind.Rng
	local flight = def.Flight
	local home = critter.Group.Home
	local angle = rng:NextNumber(0, math.pi * 2)
	local away = math.sqrt(rng:NextNumber()) * flight.Wander
	local x, z = home.X + math.cos(angle) * away, home.Z + math.sin(angle) * away
	local ground = Rays.Ground(def, x, z, home.Y)
	local y = (ground or home.Y) + between(rng, flight.Height)

	return Vector3.new(x, math.clamp(y, home.Y - flight.Drop, home.Y + flight.Climb), z)
end

function Critter.new(group: Group, at: Vector3, now: number): Critter
	local kind = group.Kind
	local def, rng = kind.Def, kind.Rng
	local angle = rng:NextNumber(0, math.pi * 2)

	lastId += 1

	local critter: Critter = {
		Id = lastId,
		Kind = kind,
		Group = group,
		Body = Flight.new(at, Vector3.new(math.cos(angle), 0, math.sin(angle)), rng:NextNumber(0, 1000)),
		Model = model(group),
		ClipSpeed = between(rng, def.ClipSpeed),
		ThinkAt = now + rng:NextNumber(0, def.Think),
		State = "Fly",
		NextPerchAt = now + between(rng, def.Perch.Every),
		GiveUpAt = 0,
		LeaveAt = nil,
		GoneAt = nil,
		Frenzy = false,
		ShakenUntil = 0,
	}

	group.Critters[critter] = true
	Flight.FlyTo(critter.Body, if group.Swarm then at else Critter.Wander(critter), def.Flight.Speed)
	Relay.Added(critter)

	return critter
end

function Critter.Fly(critter: Critter, point: Vector3, speed: number)
	Flight.FlyTo(critter.Body, point, speed)
	Relay.Moved(critter)
end

function Critter.Chase(critter: Critter, seat: Seat, speed: number)
	Flight.Chase(critter.Body, seat, speed)
	Relay.Moved(critter)
end

function Critter.Sit(critter: Critter, seat: Seat, speed: number, now: number, frenzy: boolean)
	Flight.SitOn(critter.Body, seat, speed)
	critter.State = "Land"
	critter.Frenzy = frenzy
	critter.GiveUpAt = now + critter.Kind.Def.Perch.GiveUp
	Relay.Moved(critter)
end

function Critter.TakeOff(critter: Critter, point: Vector3, speed: number)
	Flight.TakeOff(critter.Body, critter.Kind.Def)
	Flight.FlyTo(critter.Body, point, speed)
	critter.State = "Fly"
	critter.Frenzy = false
	critter.LeaveAt = nil
	Relay.Moved(critter)
end

function Critter.Leave(critter: Critter, now: number, after: number)
	if critter.GoneAt then return end

	critter.GoneAt = now + after
end

local function rest(critter: Critter, now: number)
	critter.State = "Fly"
	critter.LeaveAt = nil
	critter.NextPerchAt = now + between(critter.Kind.Rng, critter.Kind.Def.Perch.Every)
end

local function wanderOff(critter: Critter, now: number)
	Critter.TakeOff(critter, Critter.Wander(critter), critter.Kind.Def.Flight.Speed)
	rest(critter, now)
end

function Critter.Think(critter: Critter, now: number)
	local def, rng, body = critter.Kind.Def, critter.Kind.Rng, critter.Body

	if critter.State == "Fly" then
		if now >= critter.NextPerchAt then
			local seat = Perch.Find(critter, rng)

			if seat then
				Critter.Sit(critter, seat, def.Flight.Speed, now, false)
			else
				rest(critter, now)
			end
		elseif not body.Goal or Flight.Arrived(body, def) then
			Critter.Fly(critter, Critter.Wander(critter), def.Flight.Speed)
		end
	elseif critter.State == "Land" then
		if not body.Seat then
			rest(critter, now)
		elseif body.Sitting then
			critter.State = "Sit"
			critter.LeaveAt = now + between(rng, def.Perch.Sit)
		elseif now >= critter.GiveUpAt then
			wanderOff(critter, now)
		end
	elseif critter.State == "Sit" then
		if not body.Seat or now >= (critter.LeaveAt or now) or Perch.Disturbed(critter) then
			wanderOff(critter, now)
		end
	end
end

return Critter
