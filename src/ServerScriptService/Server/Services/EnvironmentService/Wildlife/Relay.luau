local Types = require("../Types")

type Critter = Types.Critter

local Relay = {}

local queue: { { any } } = {}
local remote: any = nil

local function added(critter: Critter): { any }
	local body = critter.Body

	return { "A", critter.Id, critter.Kind.Name, critter.Model, critter.ClipSpeed, body.Position, body.Heading, body.Seed }
end

local function state(critter: Critter): { any }
	local body = critter.Body

	if body.Seat then
		return { "S", critter.Id, body.Position, body.Seat.Part, body.Seat.Offset, body.GoalSpeed, critter.Frenzy, body.Sitting }
	elseif body.Follow then
		return { "C", critter.Id, body.Position, body.Velocity, body.Follow.Part, body.Follow.Offset, body.GoalSpeed }
	end

	return { "F", critter.Id, body.Position, body.Velocity, body.Goal or body.Position, body.GoalSpeed }
end

function Relay.Bind(signal: any)
	remote = signal
end

function Relay.Added(critter: Critter)
	table.insert(queue, added(critter))
	table.insert(queue, state(critter))
end

function Relay.Moved(critter: Critter)
	table.insert(queue, state(critter))
end

function Relay.Gone(critter: Critter)
	table.insert(queue, { "L", critter.Id })
end

function Relay.Flush()
	if #queue == 0 or not remote then return end

	local ops = queue
	queue = {}

	remote:FireAll(ops)
end

function Relay.Roster(player: Player, critters: { [number]: Critter })
	if not remote then return end

	local ops = {}

	for _, critter in critters do
		table.insert(ops, added(critter))
		table.insert(ops, state(critter))
	end

	remote:Fire(player, ops)
end

return Relay
