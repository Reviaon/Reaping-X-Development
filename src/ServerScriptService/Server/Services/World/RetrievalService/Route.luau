local RetrievalLibrary = require("@game/ReplicatedStorage/Libraries/CharacterLibrary/RetrievalLibrary")

local Config = require("./Config")

local Route = {}

function Route.Plan(id: number, body: Vector3, hover: number, start: number): RetrievalLibrary.Plan
	local route = Config.Route
	local random = Random.new(id * 7919 + math.floor(start))
	local angle = random:NextNumber(0, math.pi * 2)
	local heading = Vector3.new(math.cos(angle), 0, math.sin(angle))
	local hovering = Vector3.new(body.X, hover, body.Z)
	local spawn = hovering - heading * route.Approach + Vector3.yAxis * route.Cruise
	local exit = hovering + heading * route.Leave + Vector3.yAxis * route.Climb

	local flyIn = (route.Approach + route.Cruise) / route.Speed * route.Ease
	local flyOut = (route.Leave + route.Climb) / route.Speed * route.Ease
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
