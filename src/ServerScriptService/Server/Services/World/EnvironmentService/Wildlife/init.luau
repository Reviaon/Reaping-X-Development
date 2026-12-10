local RunService = game:GetService("RunService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")

local Config = require("./Config")
local Types = require("./Types")
local Critter = require("@self/Critter")
local Flock = require("@self/Groups/Flock")
local Rays = require("@self/Spots/Rays")
local Relay = require("@self/Relay")
local Swarm = require("@self/Groups/Swarm")

type Kind = Types.Kind
type Walker = Flock.Walker

local Wildlife = {}

local Attributes = EnvironmentLibrary.Attributes
local At = EnvironmentLibrary.At
local Flight = EnvironmentLibrary.Flight
local between = Critter.Between

local kinds: { [string]: Kind } = {}

local function find(path: { string }): Instance?
	local found: Instance? = workspace

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

local function stepKind(kind: Kind, everyone: { Walker }, now: number, delta: number)
	local def = kind.Def

	for group in kind.Groups do
		if group.Swarm then
			if not kind.Running or not Swarm.Step(group, now) then
				Swarm.Disperse(group, now)
			end
		elseif not group.Leaving then
			Flock.Recall(kind, group, everyone, now)
		end
	end

	if kind.Running and now >= kind.SpawnAt then
		kind.SpawnAt = now + def.SpawnEvery
		Flock.LetGo(kind, everyone, now)
	end

	if kind.Running and def.Swarm and now >= kind.SwarmAt then
		kind.SwarmAt = now + between(kind.Rng, def.Swarm.Every)

		if kind.Rng:NextNumber() < def.Swarm.Chance then
			Wildlife.Swarm(kind.Name)
		end
	end

	for group in kind.Groups do
		for critter in group.Critters do
			if critter.GoneAt and now >= critter.GoneAt then
				Flock.Remove(critter)
				continue
			end

			if now >= critter.ThinkAt then
				critter.ThinkAt = now + def.Think

				if group.Swarm then
					Swarm.Think(critter, now)
				elseif not critter.GoneAt then
					Critter.Think(critter, now)
				end
			end

			Flight.Step(critter.Body, def, delta)
		end
	end
end

local function wanted(): { [string]: boolean }
	local keep: { [string]: boolean } = {}
	local arena = EnvironmentLibrary.Arena(workspace:GetAttribute(Attributes.Arena))
	local time = workspace:GetAttribute(Attributes.Time)
	local weather = EnvironmentLibrary.Weather(workspace:GetAttribute(Attributes.Weather)) ~= nil

	if not arena or type(time) ~= "string" then return keep end

	for _, name in At(arena.Wildlife, time) or {} do
		local def = EnvironmentLibrary.Wildlife(name)

		if def and not (def.ClearOnly and weather) then
			keep[name] = true
		end
	end

	return keep
end

local function refresh(now: number)
	local ignore = {}

	for _, path in Config.WildlifeIgnore do
		local folder = find(path)

		if folder then
			table.insert(ignore, folder)
		end
	end

	Rays.Ignore(ignore)

	local keep = wanted()

	for name in keep do
		local kind = kinds[name]

		if kind then
			kind.Running = true
			continue
		end

		local def = EnvironmentLibrary.Wildlife(name) :: any
		local rng = Random.new()

		kinds[name] = {
			Name = name,
			Def = def,
			Running = true,
			Groups = {},
			SpawnAt = 0,
			SwarmAt = now + (if def.Swarm then between(rng, def.Swarm.Every) else 0),
			Rng = rng,
		}
	end

	for name, kind in kinds do
		if not keep[name] then
			kind.Running = false
		end
	end
end

function Wildlife.Swarm(name: string?, player: Player?): boolean
	for kindName, kind in kinds do
		local swarm = kind.Def.Swarm
		if (name and kindName ~= name) or not kind.Running or not swarm then continue end

		local now = os.clock()
		local target, home = Swarm.Pick(kind, player)
		local state = if target then Swarm.New(kind, target, now) else nil

		if state and home then
			Flock.Group(kind, home, kind.Rng:NextInteger(swarm.Size.Min, swarm.Size.Max), now, state)
			return true
		end
	end

	return false
end

function Wildlife.Active(): { string }
	local list = {}

	for name, kind in kinds do
		if kind.Running then
			table.insert(list, name)
		end
	end

	table.sort(list)

	return list
end

function Wildlife.Count(): number
	return Flock.Total()
end

function Wildlife.Run(remote: any)
	Relay.Bind(remote)

	remote:Connect(function(player: Player)
		Relay.Roster(player, Flock.Critters)
	end)

	Jloader.GetService("CombatService").Swung:Connect(function(attacker: Model)
		for _, kind in kinds do
			Swarm.Swat(kind, attacker, os.clock())
		end
	end)

	local pollAt = 0

	RunService.Heartbeat:Connect(function(delta: number)
		local now = os.clock()

		if now >= pollAt then
			pollAt = now + Config.WildlifePoll
			refresh(now)
		end

		if next(kinds) == nil then return end

		debug.profilebegin("Wildlife")

		local everyone = Flock.Walkers()

		for name, kind in kinds do
			stepKind(kind, everyone, now, delta)

			if not kind.Running and next(kind.Groups) == nil then
				kinds[name] = nil
			end
		end

		Relay.Flush()
		debug.profileend()
	end)
end

return Wildlife
