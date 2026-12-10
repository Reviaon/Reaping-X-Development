local Players = game:GetService("Players")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")
local EnvironmentTypes = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary/Types")

local Perception = require("../MobService/Senses/Perception")
local Cover = require("./Cover")
local Placement = require("./Placement")
local Population = require("./Population")

type Group = { Name: string, Anchor: Vector3, Zone: string, Mobs: { [any]: any }, LastKillAt: number? }
type Wanted = { [string]: EnvironmentTypes.Population }

local Arena = {}

local random = Random.new()
local groups: { [Group]: boolean } = {}
local spawnAt: { [string]: number } = {}
local current: string? = nil
local status: { [string]: string } = {}
local zoneUsed: { [string]: { [string]: number } } = {}

local CANDIDATES = 8

local function environment()
	return Jloader.GetService("EnvironmentService")
end

local function roots(): { Vector3 }
	local list = {}

	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")

		if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
			table.insert(list, root.Position)
		end
	end

	return list
end

local function clear(MobService)
	for group in groups do
		for mob in group.Mobs do
			MobService:Despawn(mob)
		end
	end

	groups = {}
	spawnAt = {}
	status = {}
	zoneUsed = {}
end

local function count(name: string, near: Vector3?, reach: number): number
	local total = 0

	for group in groups do
		if group.Name == name and (not near or (group.Anchor - near).Magnitude <= reach) then
			total += 1
		end
	end

	return total
end

local function zoneOf(point: Vector3): string
	return environment():ZoneOf(point) or ""
end

local function crowd(name: string, zone: string): number
	local total = 0

	for group in groups do
		if group.Name == name and group.Zone == zone then
			total += 1
		end
	end

	return total
end

local function spread(name: string, base: () -> Vector3?): Vector3?
	local used = zoneUsed[name] or {}
	local best, bestCrowd, bestUsed = nil, math.huge, math.huge

	for _ = 1, CANDIDATES do
		local spot = base()
		if not spot then continue end

		local zone = zoneOf(spot)
		local around, last = crowd(name, zone), used[zone] or 0

		if around < bestCrowd or (around == bestCrowd and last < bestUsed) then
			best, bestCrowd, bestUsed = spot, around, last
		end
	end

	return best
end

local function retire(MobService, group: Group, settings)
	for mob in group.Mobs do
		if mob.Dead then continue end
		if mob:GetTarget() or Perception.NearestPlayerDistance(mob.Root.Position) < settings.ArenaRetire then return end
	end

	for mob in group.Mobs do
		MobService:Despawn(mob)
	end

	groups[group] = nil
end

local function anywhere(population: EnvironmentTypes.Population, origin: Vector3, settings): Vector3?
	local angle = random:NextNumber(0, math.pi * 2)
	local distance = random:NextNumber(population.Range.Min, population.Range.Max)
	local spot = origin + Vector3.new(math.cos(angle) * distance, settings.ArenaRayHeight, math.sin(angle) * distance)

	return if environment():InHabitat(spot) then spot else nil
end

local function letGo(MobService, name: string, kind, population: EnvironmentTypes.Population, origin: Vector3, room: number, settings, body): (number, string)
	local spawning = kind.Config.spawn or {}
	local size = spawning.group or { 1, 1 }
	local least = size[1]
	local wanted = math.min(random:NextInteger(least, size[2] or least), room)
	if wanted < least then return 0, `waiting for room: needs {least}, {room} free` end

	local cover = population.Cover
	local hidden = cover ~= nil and random:NextNumber() < cover.Share

	local function base(): Vector3?
		return if hidden then Cover.Spot(population, origin, settings) else anywhere(population, origin, settings)
	end

	local function pick(): Vector3?
		return spread(name, base)
	end

	local group, why = Placement.Group(pick, settings.ArenaRayHeight + settings.GroundProbe, body, wanted, spawning.spread or 0, settings)
	if not group or #group.Points < least then return 0, `no spot ({why or `room for only {group and #group.Points or 0}`})` end

	local home = if hidden and cover then Cover.Home(group.Anchor, cover, settings) else group.Anchor
	local zone = zoneOf(group.Anchor)
	local made: Group = { Name = name, Anchor = home, Zone = zone, Mobs = {}, LastKillAt = nil }
	groups[made] = true
	zoneUsed[name] = zoneUsed[name] or {}
	zoneUsed[name][zone] = os.clock()

	for _, point in group.Points do
		local mob = MobService:Spawn(name, point, { Yaw = group.Yaw, Team = made, Home = home })
		Population.Track(made, mob)
	end

	return #group.Points, `let go {#group.Points}{if hidden then " in cover" else ""} in {zone}`
end

local function fill(MobService, wanted: Wanted, room: number, now: number, settings, bodyOf): number
	local spawned = 0
	local players = roots()

	for mobName, population in wanted do
		if spawned >= room or now < (spawnAt[mobName] or 0) then continue end

		local kind, problem = MobService:ResolveKind(mobName)

		if not kind then
			status[mobName] = problem or "no such mob"
			continue
		end

		if count(mobName, nil, 0) >= population.Most then
			status[mobName] = `{population.Most} groups out, the most`
			continue
		end

		for _, origin in players do
			if count(mobName, origin, population.Range.Max + population.Range.Min) >= population.Near then continue end

			local made, note = letGo(MobService, mobName, kind, population, origin, room - spawned, settings, bodyOf(kind))

			spawnAt[mobName] = now + (if made > 0 then population.Every else settings.RetryDelay)

			spawned += made
			status[mobName] = note
			break
		end
	end

	return spawned
end

function Arena.Pass(MobService, settings, room: number, now: number, bodyOf): number
	local name = environment():Arena()

	if name ~= current then
		clear(MobService)
		current = name
	end

	for group in groups do
		Population.Sweep(group, MobService, settings, now)

		if next(group.Mobs) == nil then
			groups[group] = nil
		end
	end

	local arena = EnvironmentLibrary.Arena(name)
	local wanted: Wanted = arena and EnvironmentLibrary.At(arena.Mobs, environment():Time()) or {}

	for group in groups do
		if not wanted[group.Name] then
			status[group.Name] = "out of hours, retiring when nobody is near"
			retire(MobService, group, settings)
		end
	end

	return fill(MobService, wanted, room, now, settings, bodyOf)
end

function Arena.Describe(): { string }
	local lines = {}

	for name, note in status do
		table.insert(lines, `arena {current or "none"} {name}: {count(name, nil, 0)} groups, {note}`)
	end

	return lines
end

return Arena
