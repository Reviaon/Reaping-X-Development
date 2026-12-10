local Players = game:GetService("Players")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")

local Placement = require("./Placement")
local Population = require("./Population")

type Group = { Name: string, Anchor: Vector3, Mobs: { [any]: any }, LastKillAt: number? }

local Arena = {}

local random = Random.new()
local groups: { [Group]: boolean } = {}
local spawnAt: { [string]: number } = {}
local current: string? = nil
local status: { [string]: string } = {}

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

local function letGo(MobService, name: string, kind, population, origin: Vector3, room: number, settings, body): (number, string)
	local Environment = Jloader.GetService("EnvironmentService")
	local size = (kind.Config.spawn or {}).group or { 1, 1 }
	local least = size[1]
	local wanted = math.min(random:NextInteger(least, size[2] or least), room)
	if wanted < least then return 0, `waiting for room: needs {least}, {room} free` end

	local spread = (kind.Config.spawn or {}).spread or 0

	local function pick(): Vector3?
		local angle = random:NextNumber(0, math.pi * 2)
		local distance = random:NextNumber(population.Range.Min, population.Range.Max)
		local spot = origin + Vector3.new(math.cos(angle) * distance, settings.ArenaRayHeight, math.sin(angle) * distance)

		return if Environment:InHabitat(spot) then spot else nil
	end

	local group, why = Placement.Group(pick, settings.ArenaRayHeight + settings.GroundProbe, body, wanted, spread, settings)
	if not group or #group.Points < least then return 0, `no spot ({why or `room for only {group and #group.Points or 0}`})` end

	local made: Group = { Name = name, Anchor = group.Anchor, Mobs = {}, LastKillAt = nil }
	groups[made] = true

	for _, point in group.Points do
		local mob = MobService:Spawn(name, point, { Yaw = group.Yaw, Team = made, Home = group.Anchor })
		Population.Track(made, mob)
	end

	return #group.Points, `let go {#group.Points}`
end

function Arena.Pass(MobService, settings, room: number, now: number, bodyOf): number
	local name = Jloader.GetService("EnvironmentService"):Arena()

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
	if not arena or not arena.Mobs then return 0 end

	local spawned = 0
	local players = roots()

	for mobName, population in arena.Mobs do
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

			spawnAt[mobName] = now + population.Every

			local made, note = letGo(MobService, mobName, kind, population, origin, room - spawned, settings, bodyOf(kind))

			spawned += made
			status[mobName] = note
			break
		end
	end

	return spawned
end

function Arena.Describe(): { string }
	local lines = {}

	for name, note in status do
		table.insert(lines, `arena {current or "none"} {name}: {count(name, nil, 0)} groups, {note}`)
	end

	return lines
end

return Arena
