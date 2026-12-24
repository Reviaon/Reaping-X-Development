local CollectionService = game:GetService("CollectionService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")
local Fire = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Fire")

local Air = require("./Air")
local Config = require("./Config")
local Types = require("./Types")

local Brush = {}

local BUSH = "WindFoliage"

local alight: { [BasePart]: Types.Alight } = {}
local burnt: { [BasePart]: Types.Burnt } = {}
local total = 0

local function environment()
	return Jloader.GetService("EnvironmentService")
end

local function wide(part: BasePart): number
	return (part.Size.X + part.Size.Z) / 2
end

local function halfOf(part: BasePart): number
	return wide(part) * (if part.CanCollide then Config.Brush.Half.Bush else Config.Brush.Half.Grass)
end

local function footOf(part: BasePart): Vector3
	return part.Position - Vector3.yAxis * (part.Size.Y / 2)
end

local function overOf(part: BasePart): Vector3
	return part.Position + Vector3.yAxis * (part.Size.Y / 2)
end

local function label(part: BasePart, began: number, ends: number)
	part:SetAttribute(Fire.Config.Kind, Fire.Config.Brush.Kind)
	part:SetAttribute(Fire.Config.RadiusAttribute, math.min(wide(part), part.Size.Y) * 0.35)
	part:SetAttribute(Fire.Config.Began, began)
	part:SetAttribute(Fire.Config.Ends, ends)
end

local function unlabel(part: BasePart)
	for _, name in { Fire.Config.Kind, Fire.Config.RadiusAttribute, Fire.Config.Began, Fire.Config.Ends } do
		part:SetAttribute(name, nil)
	end
end

function Brush.By(source: Instance): Model?
	local entry = alight[source :: BasePart]
	return entry and entry.By
end

function Brush.Light(part: BasePart, by: Model?, generation: number?): boolean
	if burnt[part] or total >= Config.Brush.Most or Fire.Wet(footOf(part)) or not Air.Still(overOf(part)) then return false end

	local settings = Config.Brush
	local grass = CollectionService:HasTag(part, settings.Tag)
	local tag = if grass then settings.Tag else BUSH
	local seconds = (if grass then settings.Seconds.Grass else settings.Seconds.Bush) * (1 + (math.random() * 2 - 1) * settings.Vary)
	local now, clock = os.clock(), workspace:GetServerTimeNow()

	alight[part] = { By = by, Generation = generation or 1, Ends = now + seconds, Spreads = now + settings.After, Soaked = 0 }
	burnt[part] = { Tag = tag, Collides = part.CanCollide }
	total += 1

	label(part, clock, clock + seconds)
	CollectionService:RemoveTag(part, tag)
	CollectionService:AddTag(part, Fire.Config.Brush.Burnt)
	CollectionService:AddTag(part, Fire.Config.Tag)

	return true
end

function Brush.Char(part: BasePart, seconds: number): boolean
	if burnt[part] or Fire.Wet(footOf(part)) then return false end

	local tag = if CollectionService:HasTag(part, Config.Brush.Tag) then Config.Brush.Tag else BUSH
	local clock = workspace:GetServerTimeNow()

	burnt[part] = { Tag = tag, Collides = part.CanCollide }
	part:SetAttribute(Fire.Config.Began, clock)
	part:SetAttribute(Fire.Config.Ends, clock + seconds)
	part.CanCollide = false
	CollectionService:RemoveTag(part, tag)
	CollectionService:AddTag(part, Fire.Config.Brush.Burnt)

	return true
end

function Brush.In(point: Vector3, share: number?): BasePart?
	local inner = share or 1
	local best: BasePart?, nearest = nil, math.huge

	environment():Plants(point, 8, function(plant)
		local spot = (CFrame.new(plant.Base) * plant.Turn):PointToObjectSpace(point)
		if math.abs(spot.X) > plant.Size.X / 2 * inner or math.abs(spot.Z) > plant.Size.Z / 2 * inner then return end
		if point.Y < plant.Base.Y - 1.5 or point.Y > plant.Base.Y + plant.Size.Y * inner + 0.5 then return end

		local away = Vector3.new(spot.X, 0, spot.Z).Magnitude

		if away < nearest then
			best, nearest = plant.Part, away
		end
	end)

	return best
end

function Brush.At(point: Vector3, by: Model?): boolean
	local plant = Brush.In(point)

	return plant ~= nil and Brush.Light(plant, by)
end

local function out(part: BasePart)
	alight[part] = nil
	total -= 1
	CollectionService:RemoveTag(part, Fire.Config.Tag)
	unlabel(part)

	if part.CanCollide then
		part.CanCollide = false
	end
end

local function chance(from: Vector3, to: Vector3, generation: number): number
	local wind = workspace:GetAttribute(EnvironmentLibrary.Attributes.WindDirection)
	local way = (to - from) * Vector3.new(1, 0, 1)
	local settings = Config.Brush
	local base = settings.Chance * settings.Fade ^ (generation - 1)
	if typeof(wind) ~= "Vector3" or wind.Magnitude < 1e-3 or way.Magnitude < 1e-3 then return base end

	return base * (1 + settings.Wind * way.Unit:Dot(wind.Unit))
end

local function spread(part: BasePart, entry: Types.Alight)
	local settings = Config.Brush
	if entry.Generation >= settings.Generations then return end

	local foot, span = footOf(part), wide(part)
	local beside: { BasePart } = {}

	environment():Plants(foot, span + settings.Gap, function(plant)
		local away = (plant.Base - foot) * Vector3.new(1, 0, 1)
		local reach = halfOf(part) + halfOf(plant.Part) + settings.Gap

		if away.Magnitude <= reach and math.abs(plant.Base.Y - foot.Y) <= settings.Rise and math.random() < chance(foot, plant.Base, entry.Generation) then
			table.insert(beside, plant.Part)
		end
	end)

	for _ = 1, math.min(#beside, settings.Each) do
		Brush.Light(table.remove(beside, math.random(#beside)) :: BasePart, entry.By, entry.Generation + 1)
	end
end

function Brush.Step(now: number)
	for part, entry in table.clone(alight) do
		if not part:IsDescendantOf(workspace) then
			alight[part] = nil
			burnt[part] = nil
			total -= 1
		elseif now >= entry.Ends then
			out(part)
		elseif entry.Spreads and now >= entry.Spreads then
			entry.Spreads = nil
			spread(part, entry)
		end
	end
end

function Brush.Weather(delta: number)
	for part, entry in table.clone(alight) do
		local air = Air.At(overOf(part))
		entry.Soaked += air.Rain * Config.Brush.Soak * delta

		if entry.Soaked >= 1 or Air.Blows(air) then
			out(part)
		end
	end
end

function Brush.Restore()
	for part in table.clone(alight) do
		out(part)
	end

	for part, was in burnt do
		if part:IsDescendantOf(workspace) then
			unlabel(part)
			CollectionService:RemoveTag(part, Fire.Config.Brush.Burnt)
			CollectionService:AddTag(part, was.Tag)
			part.CanCollide = was.Collides
		end
	end

	table.clear(burnt)
end

return Brush
