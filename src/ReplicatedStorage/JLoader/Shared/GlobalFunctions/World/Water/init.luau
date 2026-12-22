local CollectionService = game:GetService("CollectionService")

local StylizedWater = require("@game/ReplicatedStorage/Utilities/StylizedWater")

local StatusService = require("../Character/StatusService")

local Config = require("@self/Config")
local Types = require("@self/Types")

local Water = {}

local parts: { [BasePart]: boolean }? = nil

local function gather(): { [BasePart]: boolean }
	if parts then return parts end

	local found: { [BasePart]: boolean } = {}
	parts = found

	for _, tagged in CollectionService:GetTagged(Config.Tag) do
		if tagged:IsA("BasePart") then
			found[tagged] = true
		end
	end

	CollectionService:GetInstanceAddedSignal(Config.Tag):Connect(function(tagged)
		if tagged:IsA("BasePart") then
			found[tagged] = true
		end
	end)

	CollectionService:GetInstanceRemovedSignal(Config.Tag):Connect(function(tagged)
		found[tagged :: BasePart] = nil
	end)

	return found
end

function Water.Top(part: BasePart): Types.Top?
	local cframe = part.CFrame
	local size = part.Size
	local axes: { { any } } = {
		{ cframe.XVector, size.X, "X" },
		{ cframe.YVector, size.Y, "Y" },
		{ cframe.ZVector, size.Z, "Z" },
	}

	local best, bestUp = nil, 0

	for _, axis in axes do
		local up = math.abs((axis[1] :: Vector3).Y)

		if up > bestUp then
			best, bestUp = axis, up
		end
	end

	if not best or bestUp < 1 - Config.Tilt then return nil end

	local normal = best[1] :: Vector3

	if normal.Y < 0 then
		normal = -normal
	end

	return {
		Normal = normal,
		Centre = cframe.Position + normal * ((best[2] :: number) / 2),
		Axis = best[3] :: Types.Axis,
	}
end

local function round(part: BasePart, axis: Types.Axis): boolean
	return axis == "X" and part:IsA("Part") and part.Shape == Enum.PartType.Cylinder
end

local function inside(part: BasePart, point: Vector3, axis: Types.Axis, slack: number): boolean
	local size = part.Size
	local spot = part.CFrame:PointToObjectSpace(point)

	if round(part, axis) then
		local radius = math.min(size.Y, size.Z) / 2

		return math.abs(spot.X) <= size.X / 2 + slack and spot.Y * spot.Y + spot.Z * spot.Z <= radius * radius
	end

	local half = size / 2

	if axis == "X" then
		half += Vector3.new(slack, 0, 0)
	elseif axis == "Y" then
		half += Vector3.new(0, slack, 0)
	else
		half += Vector3.new(0, 0, slack)
	end

	return math.abs(spot.X) <= half.X and math.abs(spot.Y) <= half.Y and math.abs(spot.Z) <= half.Z
end

local function plane(top: Types.Top, point: Vector3): number
	local normal, centre = top.Normal, top.Centre

	return centre.Y - (normal.X * (point.X - centre.X) + normal.Z * (point.Z - centre.Z)) / normal.Y
end

local function waves(point: Vector3, flat: number): number
	local height = StylizedWater.SurfaceAt(Vector3.new(point.X, flat, point.Z))

	return height or flat
end

function Water.At(point: Vector3, slack: number?): (number?, BasePart?, number?)
	local give = slack or 0
	local rise = StylizedWater.Rise
	local bestSurface, bestPart, bestDepth = nil, nil, nil

	for part in gather() do
		if not part.Parent then continue end

		local top = Water.Top(part)

		if top and inside(part, point, top.Axis, give + rise) then
			local flat = plane(top, point)
			local surface = if rise > 0 then waves(point, flat) else flat

			if rise > 0 and not inside(part, point, top.Axis, give + math.max(surface - flat, 0)) then continue end

			local depth = surface - point.Y

			if not bestDepth or depth > bestDepth then
				bestSurface, bestPart, bestDepth = surface, part, depth
			end
		end
	end

	return bestSurface, bestPart, bestDepth
end

function Water.Submerged(point: Vector3): boolean
	return Water.At(point, 0) ~= nil
end

function Water.Dry(character: Instance?): boolean
	return character ~= nil and StatusService:CheckStatuses(character, Config.DryStatuses)
end

function Water.Is(instance: Instance): boolean
	return instance:IsA("BasePart") and CollectionService:HasTag(instance, Config.Tag)
end

function Water.Parts(): { BasePart }
	local list = {}

	for part in gather() do
		if part.Parent then
			table.insert(list, part)
		end
	end

	return list
end

return Water
