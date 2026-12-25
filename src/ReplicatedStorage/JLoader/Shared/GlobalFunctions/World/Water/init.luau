local CollectionService = game:GetService("CollectionService")

local StylizedWater = require("@game/ReplicatedStorage/Utilities/StylizedWater")

local StatusService = require("../Character/StatusService")

local Config = require("@self/Config")
local Types = require("@self/Types")

local Water = {}

local parts: { [BasePart]: boolean }? = nil
local solid: RaycastParams? = nil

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
		Tall = best[2] :: number,
	}
end

local function round(part: BasePart, axis: Types.Axis): boolean
	return axis == "X" and part:IsA("Part") and part.Shape == Enum.PartType.Cylinder
end

local function across(part: BasePart, point: Vector3, axis: Types.Axis): boolean
	local half = part.Size / 2
	local spot = part.CFrame:PointToObjectSpace(point)

	if round(part, axis) then
		local radius = math.min(half.Y, half.Z)

		return spot.Y * spot.Y + spot.Z * spot.Z <= radius * radius
	end

	return (axis == "X" or math.abs(spot.X) <= half.X)
		and (axis == "Y" or math.abs(spot.Y) <= half.Y)
		and (axis == "Z" or math.abs(spot.Z) <= half.Z)
end

local function solids(): RaycastParams
	if solid then return solid end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.RespectCanCollide = true
	params.FilterDescendantsInstances = { workspace.Terrain, workspace:WaitForChild("World"):WaitForChild("Map") }
	solid = params

	return params
end

--@ The first solid thing of the map straight down from a point.
function Water.Bed(point: Vector3, reach: number): RaycastResult?
	return workspace:Raycast(point, Vector3.yAxis * -reach, solids())
end

--@ The water under a part that stops short of its bed. `under` is how far below the part the point is.
local function bedded(point: Vector3, under: number): boolean
	local settings = Config.Bed
	if under > settings.Reach then return false end

	local bed = Water.Bed(point + Vector3.yAxis * under, under)

	return bed == nil or under - bed.Distance <= settings.Slack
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
		if not top or not across(part, point, top.Axis) then continue end

		local over = (point - top.Centre):Dot(top.Normal)
		if over > give + rise then continue end

		local flat = plane(top, point)
		local surface = if rise > 0 then waves(point, flat) else flat
		if over > give + math.max(surface - flat, 0) then continue end

		local under = -over - top.Tall
		if under > give and not bedded(point, under) then continue end

		local depth = surface - point.Y

		if not bestDepth or depth > bestDepth then
			bestSurface, bestPart, bestDepth = surface, part, depth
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
