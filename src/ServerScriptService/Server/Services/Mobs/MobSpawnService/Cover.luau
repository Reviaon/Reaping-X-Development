local Jloader = require("@game/ReplicatedStorage/JLoader")
local EnvironmentTypes = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary/Types")

local Anchors = require("../../World/EnvironmentService/Wildlife/Spots/Anchors")
local EnvironmentConfig = require("../../World/EnvironmentService/Config")
local Placement = require("./Placement")

local Cover = {}

local CELL = 32
local TRIES = 8
local FACING = math.rad(45)

local random = Random.new()
local Water = Jloader.GlobalFunctions.Water

local function tags(cover: EnvironmentTypes.Cover)
	return { Anchors = cover.Tags, AnchorCell = CELL }
end

local function habitat(point: Vector3): boolean
	return Jloader.GetService("EnvironmentService"):InHabitat(point)
end

local function edge(part: BasePart, top: any, direction: Vector3): number
	local cframe, size = part.CFrame, part.Size

	if top.Axis == "X" and part:IsA("Part") and part.Shape == Enum.PartType.Cylinder then
		return math.min(size.Y, size.Z) / 2
	end

	local reach = math.huge

	for _, axis in { { cframe.XVector, size.X, "X" }, { cframe.YVector, size.Y, "Y" }, { cframe.ZVector, size.Z, "Z" } } do
		local along = math.abs(direction:Dot(axis[1]))

		if axis[3] ~= top.Axis and along > 1e-3 then
			reach = math.min(reach, axis[2] / 2 / along)
		end
	end

	return reach
end

local function facing(part: BasePart, origin: Vector3): (any, Vector3, number)
	local top = Water.Top(part)
	if not top then return nil, Vector3.zero, math.huge end

	local offset = Vector3.new(origin.X - top.Centre.X, 0, origin.Z - top.Centre.Z)
	local direction = if offset.Magnitude > 1e-3 then offset.Unit else Vector3.xAxis

	return top, direction, offset.Magnitude - edge(part, top, direction)
end

local function lakes(origin: Vector3, reach: number): { BasePart }
	local list = {}

	for _, part in Water.Parts() do
		local top, _, gap = facing(part, origin)

		if top and gap <= reach then
			table.insert(list, part)
		end
	end

	return list
end

local function shore(part: BasePart, origin: Vector3, out: number): Vector3?
	local top, toward = facing(part, origin)
	if not top then return nil end

	local direction = CFrame.Angles(0, random:NextNumber(-FACING, FACING), 0):VectorToWorldSpace(toward)
	local spot = Vector3.new(top.Centre.X, top.Centre.Y - 1, top.Centre.Z) + direction * (edge(part, top, direction) + out)

	return if Water.Submerged(spot) then nil else spot
end

local function around(part: BasePart, spread: number): Vector3
	local angle = random:NextNumber(0, math.pi * 2)
	local away = random:NextNumber(0, spread)

	return part.Position + Vector3.new(math.cos(angle) * away, 0, math.sin(angle) * away)
end

local function choose(cover: EnvironmentTypes.Cover, hasWater: boolean): string?
	local total, chosen = 0, nil

	for tag, weight in cover.Tags do
		if tag ~= EnvironmentConfig.WaterTag or hasWater then
			total += weight
		end
	end

	local roll = random:NextNumber(0, total)

	for tag, weight in cover.Tags do
		if tag == EnvironmentConfig.WaterTag and not hasWater then continue end

		chosen = tag
		roll -= weight

		if roll <= 0 then break end
	end

	return chosen
end

function Cover.Spot(population: EnvironmentTypes.Population, origin: Vector3, settings): Vector3?
	local cover = population.Cover :: EnvironmentTypes.Cover
	local reach = population.Range.Max
	local water = if cover.Tags[EnvironmentConfig.WaterTag] then lakes(origin, reach) else {}
	local tag = choose(cover, #water > 0)
	local spot: Vector3? = nil

	if tag == EnvironmentConfig.WaterTag then
		spot = shore(water[random:NextInteger(1, #water)], origin, random:NextNumber(1, cover.Spread))
	elseif tag then
		local part = Anchors.Pick({ Anchors = { [tag] = 1 }, AnchorCell = CELL }, random, origin, reach)
		spot = part and around(part, cover.Spread)
	end

	if not spot then return nil end

	local distance = Vector3.new(spot.X - origin.X, 0, spot.Z - origin.Z).Magnitude

	if distance < population.Range.Min or distance > population.Range.Max or not habitat(spot) then return nil end

	return Vector3.new(spot.X, origin.Y + settings.ArenaRayHeight, spot.Z)
end

function Cover.Home(anchor: Vector3, cover: EnvironmentTypes.Cover, settings, allowed: (Vector3) -> boolean): Vector3
	local out, open = cover.Out, cover.Open
	if not out or not open then return anchor end

	local list = tags(cover)

	for _ = 1, TRIES do
		local angle = random:NextNumber(0, math.pi * 2)
		local distance = random:NextNumber(out.Min, out.Max)
		local spot = anchor + Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance)

		if habitat(spot) and allowed(spot) and not Anchors.Any(list, spot, open) then
			local ground = Placement.Ground(spot + Vector3.new(0, settings.ArenaRayHeight / 4, 0), settings.ArenaRayHeight, settings)

			if ground then return ground end
		end
	end

	return anchor
end

return Cover
