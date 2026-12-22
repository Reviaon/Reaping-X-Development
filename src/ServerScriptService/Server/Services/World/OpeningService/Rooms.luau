local Opening = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Opening")

local Config = require("./Config")
local Types = require("./Types")

local Rooms = {}

local function top(platform: BasePart): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { platform }

	local reach = platform.Size.Magnitude
	local hit = workspace:Raycast(platform.Position + Vector3.yAxis * reach, Vector3.yAxis * -reach * 2, params)

	return if hit then hit.Position.Y else platform.Position.Y + platform.Size.Y / 2
end

local function standOn(platform: BasePart, doorEnd: BasePart, example: Instance?): CFrame
	local marker = example and example:FindFirstChild("HumanoidRootPart")
	local at = platform.Position
	local look = doorEnd.Position - at

	if marker and marker:IsA("BasePart") then
		at, look = marker.Position, marker.CFrame.LookVector
	end

	return CFrame.lookAlong(Vector3.new(at.X, top(platform), at.Z), look * Vector3.new(1, 0, 1))
end

local function measure(room: Model): Opening.Rest?
	local paths = Opening.Config.Paths
	local parts: { [string]: BasePart } = {}

	for _, name in { "Door", "DoorEnd", "Piston", "Platform", "PlatformEnd" } do
		local path = (paths :: any)[name]
		local part = Opening.Part(room, path)

		if not part then
			warn(`[OpeningService] {room:GetFullName()} has no {table.concat(path, ".")}; it's left out`)
			return nil
		end

		parts[name] = part
	end

	local example = Opening.Find(room, paths.Example)
	local rest: Opening.Rest = {
		DoorFrom = parts.Door.CFrame,
		DoorTo = parts.DoorEnd.CFrame,
		PlatformFrom = parts.Platform.CFrame,
		PlatformTo = parts.PlatformEnd.CFrame,
		PistonFrom = parts.Piston.CFrame,
		PistonSize = parts.Piston.Size,
		Stand = standOn(parts.Platform, parts.DoorEnd, example),
	}

	parts.DoorEnd.Transparency = 1
	parts.DoorEnd.CanCollide = false
	parts.DoorEnd.CanQuery = false
	parts.DoorEnd.CanTouch = false
	parts.PlatformEnd.Transparency = 1

	if example then
		example:Destroy()
	end

	return rest
end

function Rooms.Prepare(room: Model): Opening.Rest?
	local rest = Opening.ReadRest(room)

	if not rest then
		rest = measure(room)

		if rest then
			Opening.WriteRest(room, rest)
			room:AddTag(Opening.Config.Tag)
		end
	end

	return rest
end

function Rooms.List(root: Instance): { Model }
	local rooms: { Model } = {}

	for _, found in (root :: any):QueryDescendants(`#{Opening.Config.Room}`) do
		if found:IsA("Model") then
			table.insert(rooms, found)
		end
	end

	local function order(room: Model): number
		local given = room:GetAttribute(Config.OrderAttribute)
		return if typeof(given) == "number" then given else math.huge
	end

	table.sort(rooms, function(a, b)
		local left, right = order(a), order(b)
		if left ~= right then return left < right end

		local from, to = a:GetPivot().Position, b:GetPivot().Position
		if from.X ~= to.X then return from.X < to.X end

		return from.Z < to.Z
	end)

	return rooms
end

function Rooms.Spaces(root: Instance): { Types.Space }
	local spaces: { Types.Space } = {}

	for _, room in Rooms.List(root) do
		local rest = Rooms.Prepare(room)

		if rest then
			table.insert(spaces, { Room = room, Rest = rest, Raised = Opening.ReadPlan(room) ~= nil })
		end
	end

	return spaces
end

function Rooms.Has(spaces: { Types.Space }, room: Model): boolean
	for _, space in spaces do
		if space.Room == room then return true end
	end

	return false
end

local function cap(room: Model, solid: boolean)
	local cover = Opening.Part(room, Opening.Config.Paths.PlatformEnd)

	if cover then
		cover.CanCollide = solid
		cover.CanQuery = solid
	end
end

function Rooms.Lower(room: Model, rest: Opening.Rest)
	Opening.WritePlan(room, nil)
	Opening.Apply(room, rest, nil, 0)
	cap(room, true)
end

function Rooms.Finish(room: Model, rest: Opening.Rest)
	Opening.Apply(room, rest, Opening.ReadPlan(room), math.huge)
	cap(room, false)
end

function Rooms.Raise(room: Model, rest: Opening.Rest)
	local times = Opening.Config.Times

	Opening.WritePlan(room, { Start = 0, Close = times.Close, Seal = times.Seal, Rise = times.Rise })
	Rooms.Finish(room, rest)
end

return Rooms
