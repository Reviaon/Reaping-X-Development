local Config = require("./Config")
local Types = require("./Types")

local Placement = {}

local function find(root: Instance, path: { string }): Instance?
	local found: Instance? = root

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

function Placement.Anchor(map: Instance): PVInstance?
	local anchor = find(map, Config.Anchor)
	return if anchor and anchor:IsA("PVInstance") then anchor else nil
end

function Placement.Offset(map: Instance, slot: Instance?): Vector3
	local from = Placement.Anchor(map)
	local to = slot and Placement.Anchor(slot)
	if not from or not to then return Vector3.zero end

	local shift = to:GetPivot().Position - from:GetPivot().Position

	return Vector3.new(shift.X, 0, shift.Z)
end

local function solids(platform: PVInstance): { BasePart }
	local parts: { BasePart } = {}

	for _, part in platform:GetDescendants() do
		if part:IsA("BasePart") and part.CanCollide then
			table.insert(parts, part)
		end
	end

	if platform:IsA("BasePart") and platform.CanCollide then
		table.insert(parts, platform)
	end

	return parts
end

local function halfHeight(part: BasePart): number
	local cf, size = part.CFrame, part.Size

	return (math.abs(cf.RightVector.Y) * size.X + math.abs(cf.UpVector.Y) * size.Y + math.abs(cf.LookVector.Y) * size.Z) / 2
end

function Placement.Top(platform: PVInstance, at: Vector3): Vector3
	local parts = solids(platform)
	if #parts == 0 then return at end

	local high, low = -math.huge, math.huge

	for _, part in parts do
		local half = halfHeight(part)

		high = math.max(high, part.Position.Y + half)
		low = math.min(low, part.Position.Y - half)
	end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = parts
	params.RespectCanCollide = true

	local hit = workspace:Raycast(Vector3.new(at.X, high + 1, at.Z), Vector3.new(0, low - high - 2, 0), params)

	return if hit then hit.Position else Vector3.new(at.X, high, at.Z)
end

local function standOn(platform: PVInstance, marker: BasePart?): Types.Stand
	local from = if marker then marker.CFrame else platform:GetPivot()
	local look = Vector3.new(from.LookVector.X, 0, from.LookVector.Z)
	local order = platform:GetAttribute(Config.OrderAttribute)

	return {
		Index = 0,
		Platform = platform,
		Marker = marker,
		Position = Placement.Top(platform, from.Position),
		Facing = if look.Magnitude > 1e-3 then CFrame.lookAlong(Vector3.zero, look) else CFrame.identity,
		Order = if typeof(order) == "number" then order else nil,
	}
end

function Placement.Platforms(root: Instance): { PVInstance }
	local platforms: { PVInstance } = {}

	local function walk(folder: Instance)
		for _, unit in folder:GetChildren() do
			if unit:IsA("Folder") then
				walk(unit)
			elseif unit:IsA("PVInstance") then
				table.insert(platforms, unit)
			end
		end
	end

	local folder = find(root, Config.First)

	if folder then
		walk(folder)
	end

	return platforms
end

function Placement.Stands(root: Instance): { Types.Stand }
	local stands: { Types.Stand } = {}

	for _, platform in Placement.Platforms(root) do
		local before = #stands

		for _, marker in platform:GetDescendants() do
			if marker.Name == Config.Stand and marker:IsA("BasePart") then
				table.insert(stands, standOn(platform, marker))
			end
		end

		if #stands == before then
			table.insert(stands, standOn(platform, nil))
		end
	end

	table.sort(stands, function(a, b)
		local left, right = a.Order or math.huge, b.Order or math.huge

		if left ~= right then return left < right end
		if a.Position.X ~= b.Position.X then return a.Position.X < b.Position.X end

		return a.Position.Z < b.Position.Z
	end)

	for index, stand in stands do
		stand.Index = index
	end

	return stands
end

function Placement.Move(clone: Instance, offset: Vector3)
	if offset == Vector3.zero or not clone:IsA("PVInstance") then return end

	clone:PivotTo(clone:GetPivot() + offset)
end

return Placement
