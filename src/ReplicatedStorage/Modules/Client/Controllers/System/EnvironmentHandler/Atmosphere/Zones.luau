local CollectionService = game:GetService("CollectionService")

local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")

local Types = require("../Types")

local Attributes = EnvironmentLibrary.Attributes

local Zones = {}

local volumes: { [BasePart]: Types.Volume } = {}

local function track(part: Instance)
	if not part:IsA("BasePart") then return end

	local name = part:GetAttribute(Attributes.Zone)
	local zone = EnvironmentLibrary.Zone(if type(name) == "string" then name else nil)

	if not zone then
		warn(`[EnvironmentHandler] {part:GetFullName()} names no zone in EnvironmentLibrary.Zones ("{name}")`)
		return
	end

	volumes[part] = {
		Part = part,
		Zone = name :: string,
		Priority = zone.Priority or 0,
		Size = part.Size.X * part.Size.Y * part.Size.Z,
	}
end

local function inside(part: BasePart, position: Vector3): boolean
	local offset = part.CFrame:PointToObjectSpace(position)
	local half = part.Size / 2

	return math.abs(offset.X) <= half.X and math.abs(offset.Y) <= half.Y and math.abs(offset.Z) <= half.Z
end

function Zones.Follow()
	for _, part in CollectionService:GetTagged(Attributes.ZoneTag) do
		track(part)
	end

	CollectionService:GetInstanceAddedSignal(Attributes.ZoneTag):Connect(track)
	CollectionService:GetInstanceRemovedSignal(Attributes.ZoneTag):Connect(function(part: Instance)
		volumes[part :: BasePart] = nil
	end)
end

function Zones.At(position: Vector3): string?
	local best: Types.Volume? = nil

	for part, volume in volumes do
		if not inside(part, position) then continue end

		if not best or volume.Priority > best.Priority or volume.Priority == best.Priority and volume.Size < best.Size then
			best = volume
		end
	end

	return if best then best.Zone else nil
end

return Zones
