local Config = require("./Config")
local Types = require("./Types")

local Clearance = {}

local probe = Instance.new("Part")
probe.Anchored = true

local function find(path: { string }): Instance?
	local found: Instance? = workspace

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

local function solids(leaf: Types.Leaf): OverlapParams
	local ignored: { Instance } = {}

	for _, path in Config.Clearance.Ignored do
		local folder = find(path)

		if folder then
			table.insert(ignored, folder)
		end
	end

	table.insert(ignored, leaf.Model)

	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignored
	params.RespectCanCollide = true
	params.MaxParts = 1

	return params
end

local function room(leaf: Types.Leaf, side: number, params: OverlapParams): number
	local settings = Config.Clearance
	local most = leaf.Kind.Angle
	local clear = 0

	probe.Size = Vector3.new(settings.Thick, leaf.Height * settings.Height, leaf.Width * (settings.Outer - settings.Inner))

	while clear < most do
		local try = math.min(clear + settings.Step, most)

		probe.CFrame = leaf.Hinge
			* CFrame.Angles(0, math.rad(try * side), 0)
			* CFrame.new(0, 0, -leaf.Width * (settings.Outer + settings.Inner) / 2)

		if #workspace:GetPartsInPart(probe, params) > 0 then break end

		clear = try
	end

	return clear
end

function Clearance.Room(leaf: Types.Leaf, side: number): number
	return room(leaf, side, solids(leaf))
end

function Clearance.Bodies(parts: { BasePart }): boolean
	local bodies = find(Config.Bodies)
	if not bodies then return false end

	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { bodies }
	params.MaxParts = 1

	for _, part in parts do
		if #workspace:GetPartsInPart(part, params) > 0 then return true end
	end

	return false
end

return Clearance
