local Players = game:GetService("Players")

local Anchors = require("../Spots/Anchors")
local Habitat = require("../../Habitat")
local Critter = require("../Critter")
local Rays = require("../Spots/Rays")
local Relay = require("../Relay")
local Types = require("../../Types")

type Kind = Types.Kind
type Group = Types.Group
type Critter = Types.Critter
type Swarming = Types.Swarming

export type Walker = { Player: Player, Root: BasePart }

local Flock = {}

Flock.Critters = {} :: { [number]: Critter }

function Flock.Walkers(): { Walker }
	local list = {}

	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")

		if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
			table.insert(list, { Player = player, Root = root })
		end
	end

	return list
end

function Flock.Total(): number
	local count = 0

	for _ in Flock.Critters do
		count += 1
	end

	return count
end

function Flock.Group(kind: Kind, home: Vector3, size: number, now: number, swarm: Swarming?): Group
	local made: Group = { Kind = kind, Home = home, Critters = {}, Swarm = swarm, Loose = false, Leaving = false }
	local rng = kind.Rng
	local spread = if swarm then 4 else 2

	kind.Groups[made] = true

	for _ = 1, size do
		local offset = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.5, 0.5), rng:NextNumber(-1, 1)) * spread
		local critter = Critter.new(made, home + offset, now)

		Flock.Critters[critter.Id] = critter
	end

	return made
end

function Flock.Remove(critter: Critter)
	local owner = critter.Group

	Flock.Critters[critter.Id] = nil
	owner.Critters[critter] = nil
	Relay.Gone(critter)

	if next(owner.Critters) == nil then
		owner.Kind.Groups[owner] = nil
	end
end

local function clearOf(at: Vector3, near: number, everyone: { Walker }): boolean
	for _, walker in everyone do
		local offset = walker.Root.Position - at

		if Vector3.new(offset.X, 0, offset.Z).Magnitude < near then return false end
	end

	return true
end

local function spot(kind: Kind, origin: Vector3, free: boolean, everyone: { Walker }): (Vector3?, boolean)
	local def, rng = kind.Def, kind.Rng
	local loose = free and rng:NextNumber() < def.Anywhere
	local point: Vector3? = nil
	local angle = rng:NextNumber(0, math.pi * 2)

	if loose then
		local distance = rng:NextNumber(def.SpawnNear, def.SpawnFar)
		point = origin + Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance)
	else
		local anchor = Anchors.Pick(def, rng, origin, def.SpawnFar)
		local spread = rng:NextNumber(0, def.AnchorSpread)
		point = anchor and anchor.Position + Vector3.new(math.cos(angle) * spread, 0, math.sin(angle) * spread)
	end

	if not point or not clearOf(point, def.SpawnNear, everyone) or not Habitat.Inside(point) then return nil, loose end
	if Vector3.new(point.X - origin.X, 0, point.Z - origin.Z).Magnitude > def.SpawnFar then return nil, loose end

	local ground = Rays.Ground(def, point.X, point.Z, math.max(point.Y, origin.Y))
	if not ground or ground - origin.Y > def.Flight.Climb or origin.Y - ground > def.Flight.Drop then return nil, loose end

	return Vector3.new(point.X, ground + rng:NextNumber(def.Flight.Height.Min, def.Flight.Height.Max), point.Z), loose
end

local function settled(group: Group): boolean
	return not group.Swarm and not group.Leaving
end

function Flock.LetGo(kind: Kind, everyone: { Walker }, now: number)
	local def, rng = kind.Def, kind.Rng
	local room = def.Cap - Flock.Total()
	if room <= 0 then return end

	local loose, groups = 0, 0

	for each in kind.Groups do
		if settled(each) then
			groups += 1
			loose += if each.Loose then 1 else 0
		end
	end

	for _, walker in everyone do
		local near = 0

		for each in kind.Groups do
			if settled(each) and (each.Home - walker.Root.Position).Magnitude <= def.SpawnFar + def.Flight.Wander then
				near += 1
			end
		end

		if near >= def.Groups then continue end

		local free = loose < math.ceil((groups + 1) * def.Anywhere)

		for _ = 1, def.SpawnTries do
			local at, wasLoose = spot(kind, walker.Root.Position, free, everyone)

			if at then
				local size = math.min(rng:NextInteger(def.Group.Min, def.Group.Max), room)
				Flock.Group(kind, at, size, now, nil).Loose = wasLoose
				return
			end
		end

		return
	end
end

function Flock.Recall(kind: Kind, group: Group, everyone: { Walker }, now: number)
	local wanted = false

	if kind.Running then
		for _, walker in everyone do
			if (walker.Root.Position - group.Home).Magnitude <= kind.Def.Recall then
				wanted = true
				break
			end
		end
	end

	if wanted then return end

	group.Leaving = true

	for critter in group.Critters do
		Critter.Leave(critter, now, kind.Rng:NextNumber(0, 1.5))
	end
end

return Flock
