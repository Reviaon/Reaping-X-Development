--[[@
	**Hearing**: what a mob does about the noises in the arena (`NoiseService`), for any mob with `hearing`
	- **Asked for by the tree:** the `Hearing` branch (`Actions/Listen`) runs it every think, and the tree carries on with what it changed
	- **Close** (inside the kind's `aggro`): it is provoked by whoever made the noise, and packmates within `pack` with it. Sneaking and grass don't help
	- **Further** (inside `hunt`): it and those packmates search toward the place (`Lead`), shown by the `confuse` mark; the place is a guess, further off the further away it was
	- **The clearest first:** of several noises, the one deepest inside its own reach
	- **Nobody's** (a pane, a landed arrow): it only ever goes to look
	- **Renewed** while the noise goes on: on its target, its memory of where they are; on a search, the time left, or a new place once the noise has moved `MOVED` studs
	- **Ignored** when busy with someone else, retreating from a hunt that went too far, made in the start area, or by someone it has given up on (`Interest.Lost`)
]]
local Jloader = require("@game/ReplicatedStorage/JLoader")
local MobTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/MobTypes")

local Bounds = require("../World/Bounds")
local Interest = require("../Combat/Interest")
local Lead = require("./Lead")
local Notice = require("./Notice")
local Perception = require("./Perception")
local Prowl = require("../Brain/Prowl")
local Sight = require("./Sight")

local Hearing = {}

local MOVED = 12
local DETOUR = 1.5

local random = Random.new()

local function settingsOf(mob): MobTypes.Hearing?
	return mob.Config.hearing or nil
end

local function heardBy(mob): { [any]: number }
	local heard = mob.Blackboard.Heard

	if not heard then
		heard = setmetatable({}, { __mode = "k" })
		mob.Blackboard.Heard = heard
	end

	return heard
end

local function pack(mob, reach: number, source: Model?): { any }
	local near = { mob }

	if mob.Team then
		for other in mob.Team.Members do
			if other == mob or other.Dead or not other.Root or other.Target or not settingsOf(other) or Interest.Lost(other, source) then continue end

			if (other.Root.Position - mob.Root.Position).Magnitude <= reach then
				table.insert(near, other)
			end
		end
	end

	return near
end

local function placed(mob, noise, blur: number): Vector3
	local distance = (noise.Position - mob.Root.Position).Magnitude
	local angle = random:NextNumber(0, math.pi * 2)

	return noise.Position + Vector3.new(math.cos(angle), 0, math.sin(angle)) * distance * blur * random:NextNumber()
end

local function attack(mob, noise, settings: MobTypes.Hearing): boolean
	local source = noise.Source
	if not Perception.IsValidTarget(source) then return false end

	if mob.Target == source and mob:Provoker() == source then
		Sight.Placed(mob, source, noise.Position)
		return true
	end

	for _, member in pack(mob, settings.pack, source) do
		Sight.Placed(member, source, noise.Position)
		member:Provoke(source)
	end

	return true
end

local function look(mob, noise, settings: MobTypes.Hearing)
	local search = mob.Blackboard.Search
	local now = os.clock()

	if search and search.Noise == (noise.Source or noise) and (search.From - noise.Position).Magnitude < MOVED then
		search.Until = math.max(search.Until, now + settings.time)
		return
	end

	local place = placed(mob, noise, settings.blur)
	local key = noise.Source or noise

	for index, member in pack(mob, settings.pack, noise.Source) do
		local own = settingsOf(member) :: MobTypes.Hearing
		local side = if index == 1 then Vector3.zero else Vector3.new(random:NextNumber(-1, 1), 0, random:NextNumber(-1, 1)) * own.radius

		local lead = table.clone(own) :: any

		lead.time += member:DistanceTo(place) / member:Setting(own.speed) * DETOUR

		if not Lead.Follow(member, place + side, lead, `the {string.lower(noise.Kind)} it heard`) then continue end

		member.Blackboard.Search.Noise = key
		member.Blackboard.Search.From = noise.Position
		heardBy(member)[key] = now
		Notice.Puzzle(member)
	end

	Prowl.Stir(mob)
end

function Hearing.Carries(mob, noise): (string?, number)
	local settings = settingsOf(mob)
	local carry = settings and settings.kinds[noise.Kind]
	if not settings or not carry or noise.Source == mob.Model or not mob.Root then return nil, math.huge end

	local loud = math.lerp(carry.quiet or settings.quiet, 1, noise.Loudness)
	local distance = (noise.Position - mob.Root.Position).Magnitude

	local reach = if distance <= carry.aggro * loud then "aggro" elseif distance <= carry.hunt * loud then "hunt" else nil

	return reach, distance / math.max(carry.hunt * loud, 1)
end

function Hearing.Listen(mob)
	local settings = settingsOf(mob)
	if not settings or not mob.Root or mob.Blackboard.Retreating then return end

	local noises = Jloader.GetService("NoiseService"):All()
	if #noises == 0 then return end

	local now = os.clock()
	local heard = heardBy(mob)
	local best, bestReach, bestShare = nil, nil, math.huge

	for _, noise in noises do
		if mob.Target and noise.Source ~= mob.Target then continue end
		if now - (heard[noise.Source or noise] or -math.huge) < settings.refresh or Interest.Lost(mob, noise.Source) then continue end

		local reach, share = Hearing.Carries(mob, noise)
		if not reach or Bounds.OffLimits(noise.Position) then continue end

		if share < bestShare then
			best, bestReach, bestShare = noise, reach, share
		end
	end

	if not best then return end

	heard[best.Source or best] = now

	if bestReach == "aggro" and attack(mob, best, settings) then return end

	if mob.Target then
		Sight.Placed(mob, mob.Target, best.Position)
	else
		look(mob, best, settings)
	end
end

return Hearing
