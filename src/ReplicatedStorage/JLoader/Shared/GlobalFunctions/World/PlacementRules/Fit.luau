local Water = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Water")

local Config = require("./Config")
local Types = require("./Types")

local Fit = {}

local CORNERS = { Vector2.new(1, 1), Vector2.new(1, -1), Vector2.new(-1, 1), Vector2.new(-1, -1) }

local surface = RaycastParams.new()
surface.FilterType = Enum.RaycastFilterType.Exclude
surface.RespectCanCollide = true

local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Exclude
overlap.RespectCanCollide = true
overlap.MaxParts = 1

local probe = Instance.new("Part")
probe.Anchored = true
probe.CanCollide = false
probe.CanTouch = false
probe.CanQuery = false

local function folders(paths: { { string } }): { Instance }
	local found: { Instance } = {}

	for _, path in paths do
		local at: Instance? = workspace

		for _, segment in path do
			at = at and at:FindFirstChild(segment)
		end

		if at then
			table.insert(found, at)
		end
	end

	return found
end

function Fit.Surface(extra: { Instance }?): RaycastParams
	local ignored = folders(Config.Ignored.Surface)
	local more: { Instance } = extra or {}

	for _, instance in more do
		table.insert(ignored, instance)
	end

	surface.FilterDescendantsInstances = ignored

	return surface
end

function Fit.Grounded(spec: Types.Spec, base: CFrame): boolean
	local up = base.UpVector
	local depth = 0.5 + spec.Clearance + Config.Snug

	return workspace:Raycast(base.Position + up * 0.5, -up * depth, Fit.Surface()) ~= nil
end

function Fit.Wet(spec: Types.Spec, footprint: Types.Footprint, base: CFrame): boolean
	local half = footprint.Size / 2

	if Water.Submerged((base * CFrame.new(0, spec.Clearance, 0)).Position) then return true end

	for _, corner in CORNERS do
		local point = base * CFrame.new(corner.X * half.X, spec.Clearance, corner.Y * half.Z)
		if Water.Submerged(point.Position) then return true end
	end

	return false
end

function Fit.Blocked(spec: Types.Spec, footprint: Types.Footprint, base: CFrame): boolean
	local size = footprint.Size
	local height = math.max(size.Y - spec.Clearance, 0.1)

	probe.Size = Vector3.new(
		math.max(size.X - spec.Inset * 2, 0.1),
		height,
		math.max(size.Z - spec.Inset * 2, 0.1)
	)
	probe.CFrame = base * CFrame.new(0, spec.Clearance + height / 2, 0)
	overlap.FilterDescendantsInstances = folders(Config.Ignored.Overlap)

	return #workspace:GetPartsInPart(probe, overlap) > 0
end

function Fit.Reaches(spec: Types.Spec, footprint: Types.Footprint, base: CFrame, from: Vector3, slack: number?): boolean
	local radius = math.max(footprint.Size.X, footprint.Size.Z) / 2
	return (base.Position - from).Magnitude - radius <= spec.Range + (slack or 0)
end

function Fit.Problem(spec: Types.Spec, footprint: Types.Footprint, base: CFrame, from: Vector3?, slack: number?): Types.Problem?
	if base.UpVector.Y < math.cos(math.rad(spec.MaxSlope)) then return "Slope" end
	if from and not Fit.Reaches(spec, footprint, base, from, slack) then return "Reach" end
	if not Fit.Grounded(spec, base) then return "Floating" end
	if Fit.Wet(spec, footprint, base) then return "Water" end
	if Fit.Blocked(spec, footprint, base) then return "Blocked" end

	return nil
end

return Fit
