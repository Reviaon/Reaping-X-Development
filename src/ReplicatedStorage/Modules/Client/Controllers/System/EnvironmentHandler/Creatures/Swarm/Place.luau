local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))

local Pool = require("./Pool")
local Types = require("../../Types")

local Place = {}

local rays = RaycastParams.new()
rays.FilterType = Enum.RaycastFilterType.Exclude
rays.RespectCanCollide = true

local room = OverlapParams.new()
room.FilterType = Enum.RaycastFilterType.Exclude
room.RespectCanCollide = true
room.MaxParts = 1

local function between(rng: Random, range: NumberRange): number
	return rng:NextNumber(range.Min, range.Max)
end

Place.Between = between

function Place.Ignore(list: { Instance })
	rays.FilterDescendantsInstances = list
	room.FilterDescendantsInstances = list
end

function Place.Ground(def: any, at: Vector3): number?
	local hit = workspace:Raycast(Vector3.new(at.X, at.Y + def.GroundHeight, at.Z), Vector3.new(0, -(def.GroundHeight + def.GroundDepth), 0), rays)
	if not hit then return nil end

	local surface, _, depth = Jloader.GlobalFunctions.Water.At(hit.Position, 0)

	return if surface and depth and depth >= 0 then surface else hit.Position.Y
end

function Place.Clear(def: any, at: Vector3, radius: number?): boolean
	return not Jloader.GlobalFunctions.Water.Submerged(at)
		and #workspace:GetPartBoundsInRadius(at, math.max(radius or def.ClearRadius, 0.05), room) == 0
end

function Place.Bunch(flock: Types.Flock, origin: Vector3): Types.Bunch?
	local def, rng = flock.Def, flock.Rng
	local near, far = def.SpawnNear, math.max(def.SpawnFar, def.SpawnNear + 1)
	local bearing = rng:NextNumber(0, math.pi * 2)
	local distance = math.sqrt(rng:NextNumber((near * near) / (far * far), 1)) * far
	local spot = Vector3.new(origin.X + math.cos(bearing) * distance, origin.Y, origin.Z + math.sin(bearing) * distance)
	local ground = Place.Ground(def, spot)
	if not ground then return nil end

	local centre = Vector3.new(spot.X, ground, spot.Z)
	local bunch: Types.Bunch = { Center = centre, Alpha = 0, Leaving = false, Flies = {} }
	local count = math.max(math.floor(between(rng, def.BunchSize)), 1)
	local radius = def.ClearRadius + def.FloatRadius

	for _ = 1, count do
		local anchor: Vector3? = nil

		for _ = 1, math.max(def.ClearTries, 1) do
			local spread = rng:NextNumber(0, math.pi * 2)
			local out = math.sqrt(rng:NextNumber()) * def.BunchRadius
			local candidate = centre + Vector3.new(math.cos(spread) * out, between(rng, def.BunchHeight), math.sin(spread) * out)

			if Place.Clear(def, candidate, radius) then
				anchor = candidate
				break
			end
		end

		if not anchor then continue end

		local part = Pool.Take(flock)
		part.CFrame = CFrame.new(anchor)

		table.insert(bunch.Flies, {
			Part = part,
			Anchor = anchor,
			Push = Vector3.zero,
			Seed = rng:NextNumber(0, 500),
			EmitIn = between(rng, def.EmitInterval),
			Glow = nil,
		})
	end

	if #bunch.Flies == 0 then return nil end

	table.insert(flock.Bunches, bunch)

	return bunch
end

function Place.Traveller(flock: Types.Flock, origin: Vector3): Types.Traveller?
	local def, rng = flock.Def, flock.Rng
	local angle = rng:NextNumber() * math.pi * 2
	local away = def.TravelNear + rng:NextNumber() * math.max(def.TravelFar - def.TravelNear, 0)
	local from = Vector3.new(origin.X + math.cos(angle) * away, origin.Y, origin.Z + math.sin(angle) * away)
	local ground = Place.Ground(def, from)
	if not ground then return nil end

	local at = Vector3.new(from.X, ground + between(rng, def.TravelHeight), from.Z)
	if not Place.Clear(def, at) then return nil end

	local toward = Vector3.new(origin.X - from.X, 0, origin.Z - from.Z)
	local heading = if toward.Magnitude > 1e-3 then toward.Unit else Vector3.xAxis
	local side = Vector3.new(-heading.Z, 0, heading.X)
	local offset = between(rng, def.TravelOffset) * (if rng:NextNumber() < 0.5 then -1 else 1)
	local part = Pool.Take(flock)
	part.CFrame = CFrame.new(at)

	local traveller: Types.Traveller = {
		Part = part,
		Anchor = at,
		At = at,
		Heading = (heading + side * (offset / math.max(away, 1))).Unit,
		Speed = between(rng, def.TravelSpeed),
		Life = between(rng, def.TravelLife),
		Age = 0,
		Alpha = 0,
		Seed = rng:NextNumber() * 1000,
		Push = Vector3.zero,
		EmitIn = rng:NextNumber() * between(rng, def.EmitInterval),
		Glow = nil,
		CheckIn = 0,
	}

	table.insert(flock.Travellers, traveller)

	return traveller
end

return Place
