local Border = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Border")
local RetrievalLibrary = require("@game/ReplicatedStorage/Libraries/CharacterLibrary/RetrievalLibrary")

local Config = require("./Config")

local Route = {}

local TAU = math.pi * 2

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

local function level(angle: number): Vector3
	return Vector3.new(math.cos(angle), 0, math.sin(angle))
end

local function heading(random: Random, hovering: Vector3, centre: Vector3?): Vector3
	local away = if centre then flat(hovering - centre) else Vector3.zero

	if away.Magnitude < Config.Route.Shell.Middle then
		return level(random:NextNumber(0, TAU))
	end

	local spread = math.rad(Config.Route.Shell.Spread)
	return level(math.atan2(away.Z, away.X) + random:NextNumber(-spread, spread))
end

local function shell(from: Vector3, toward: Vector3, centre: Vector3, radius: number): number?
	local offset = from - centre
	local along = offset:Dot(toward)
	local inside = offset:Dot(offset) - radius * radius
	if inside >= 0 then return nil end

	return -along + math.sqrt(along * along - inside)
end

local function edge(hovering: Vector3, outward: Vector3, centre: Vector3?, radius: number?): Vector3?
	if not centre or not radius then return nil end

	local settings = Config.Route.Shell
	local across = shell(hovering, outward, centre, radius)
	if not across then return nil end

	local height = math.clamp(across * settings.Rise, settings.Least, settings.Most)
	local toward = (outward * across + Vector3.yAxis * height).Unit
	local reach = shell(hovering, toward, centre, radius)

	return if reach then hovering + toward * (reach + settings.Beyond) else nil
end

local function seconds(from: Vector3, to: Vector3): number
	local route = Config.Route
	local length = flat(to - from).Magnitude + math.abs(to.Y - from.Y)
	local speed = math.max(route.Speed, length / route.Longest)

	return length / speed * route.Ease
end

function Route.Plan(id: number, body: Vector3, hover: number, start: number): RetrievalLibrary.Plan
	local route = Config.Route
	local random = Random.new(id * 7919 + math.floor(start))
	local hovering = Vector3.new(body.X, hover, body.Z)
	local centre, radius = Border.At(start)

	local inbound = heading(random, hovering, centre)
	local outbound = heading(random, hovering, centre)
	local spawn = edge(hovering, inbound, centre, radius) or hovering + inbound * route.Approach + Vector3.yAxis * route.Cruise
	local exit = edge(hovering, outbound, centre, radius) or hovering + outbound * route.Leave + Vector3.yAxis * route.Climb

	local flyIn = seconds(spawn, hovering)
	local flyOut = seconds(hovering, exit)
	local cable = hover - body.Y

	local arrive = start + flyIn
	local settled = arrive + route.Settle
	local lowered = settled + cable / route.LowerSpeed
	local grabbed = lowered + route.Grab
	local raised = grabbed + cable / route.RaiseSpeed
	local leave = raised + route.Stow

	return {
		Id = id,
		Seed = random:NextInteger(1, 100000),
		Spawn = spawn,
		Hover = hovering,
		Exit = exit,
		Ground = body,
		Start = start,
		Arrive = arrive,
		Settled = settled,
		Lowered = lowered,
		Grabbed = grabbed,
		Raised = raised,
		Leave = leave,
		Gone = leave + flyOut,
	}
end

return Route
