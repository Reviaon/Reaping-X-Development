local Config = require("../Config")
local Types = require("../Types")
local Anchor = require("../Build/Anchor")

local Platforms = {}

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

function Platforms.Top(platform: PVInstance, at: Vector3): Vector3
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
		Position = Platforms.Top(platform, from.Position),
		Facing = if look.Magnitude > 1e-3 then CFrame.lookAlong(Vector3.zero, look) else CFrame.identity,
		Order = if typeof(order) == "number" then order else nil,
	}
end

function Platforms.List(root: Instance): { PVInstance }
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

	local folder = Anchor.Find(root, Config.First)

	if folder then
		walk(folder)
	end

	return platforms
end

function Platforms.Stands(root: Instance): { Types.Stand }
	local stands: { Types.Stand } = {}

	for _, platform in Platforms.List(root) do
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

	local kept: { Types.Stand } = {}

	for _, stand in stands do
		local clash = false

		for _, other in kept do
			local gap = stand.Position - other.Position

			if Vector3.new(gap.X, 0, gap.Z).Magnitude < Config.Apart then
				clash = true
				warn(`[MapService] {stand.Platform:GetFullName()} stands on the same spot as {other.Platform:GetFullName()}; it's left out of the lineup (a duplicated platform?)`)
				break
			end
		end

		if not clash then
			table.insert(kept, stand)
		end
	end

	stands = kept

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

return Platforms
