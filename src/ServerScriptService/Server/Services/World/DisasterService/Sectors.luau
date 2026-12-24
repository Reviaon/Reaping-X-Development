--[[@
	**Sectors**: an arena's disaster zones as wedges of a clock, and who is in each
	- Read from the map itself (`Disasters.Zones`): the middle of all the zones is the centre, and each zone's parts give its bearing
]]
local Jloader = require("@game/ReplicatedStorage/JLoader")
local Disaster = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Disaster")

local Types = require("./Types")

local Sectors = {}

local FLAT = Vector3.new(1, 0, 1)

local function partsOf(zone: Instance): { BasePart }
	local found = {}

	for _, part in zone:GetDescendants() do
		if part:IsA("BasePart") then
			table.insert(found, part)
		end
	end

	return found
end

local function number(sector: Types.Sector): number
	return tonumber(string.match(sector.Name, "%d+")) or 0
end

function Sectors.Read(folder: Instance): { Types.Sector }
	local zones: { [Instance]: { BasePart } } = {}
	local sum, count, amount = Vector3.zero, 0, 0

	for _, zone in folder:GetChildren() do
		local parts = partsOf(zone)
		if #parts == 0 then continue end

		zones[zone] = parts
		amount += 1

		for _, part in parts do
			sum += part.Position
			count += 1
		end
	end

	local sectors: { Types.Sector } = {}
	if count == 0 then return sectors end

	local centre = sum / count

	for zone, parts in zones do
		local way = Vector3.zero

		for _, part in parts do
			way += (part.Position - centre) * FLAT * (part.Size.X * part.Size.Y * part.Size.Z / 1e6)
		end

		table.insert(sectors, { Name = zone.Name, Centre = centre, Bearing = math.atan2(way.Z, way.X), Half = math.pi / amount })
	end

	table.sort(sectors, function(a, b)
		return number(a) < number(b)
	end)

	return sectors
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")

	return if root and root:IsA("BasePart") then root else nil
end

function Sectors.Holds(sector: Types.Sector, point: Vector3): (boolean, number)
	local radius, angle = Disaster.Sweep.Polar(sector.Centre, sector.Bearing, point.X, point.Z)
	return math.abs(angle) <= sector.Half, radius
end

function Sectors.Tributes(sector: Types.Sector, arena: string, refuge: number): (number, number)
	local count, farthest = 0, 0

	for _, player in Jloader.GetService("TributeService"):Tributes(arena) do
		local root = rootOf(player)
		if not root then continue end

		local holds, radius = Sectors.Holds(sector, root.Position)

		if holds and radius >= refuge then
			count += 1
			farthest = math.max(farthest, radius)
		end
	end

	return count, farthest
end

function Sectors.At(sectors: { Types.Sector }, point: Vector3): Types.Sector?
	for _, sector in sectors do
		if Sectors.Holds(sector, point) then return sector end
	end

	return nil
end

return Sectors
