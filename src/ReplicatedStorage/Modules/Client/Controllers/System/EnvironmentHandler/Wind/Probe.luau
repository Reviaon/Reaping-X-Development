local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))

local Floors = require("@game/ReplicatedStorage/Modules/Client/Controllers/Character/FootstepHandler/Surface/Ground")

local Config = require("./Config")
local Types = require("./Types")

local Probe = {}

local rays = RaycastParams.new()
rays.FilterType = Enum.RaycastFilterType.Include
rays.RespectCanCollide = true

local skins = RaycastParams.new()
skins.FilterType = Enum.RaycastFilterType.Include

local ground: Instance? = nil
local shown = 1
local wanted = 1
local wait = 0

function Probe.Under(path: { string }, root: Instance?): Instance?
	local found: Instance? = root or workspace

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

function Probe.Cast(from: Vector3, way: Vector3): RaycastResult?
	if not ground or not ground.Parent then
		local found = Probe.Under(Config.Ground)

		ground = found
		rays.FilterDescendantsInstances = if found then { workspace.Terrain, found } else { workspace.Terrain }
		skins.FilterDescendantsInstances = rays.FilterDescendantsInstances
	end

	return workspace:Raycast(from, way, rays)
end

function Probe.Host(name: string): BasePart
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.CFrame = CFrame.identity
	part.Parent = Probe.Home()

	return part
end

function Probe.Home(): Instance
	return Probe.Under(Config.Folder) or workspace
end

function Probe.Floor(from: Vector3, depth: number): Types.Floor?
	local hit = Probe.Cast(from, Vector3.new(0, -depth, 0))
	if not hit then return nil end

	local at = hit.Position
	local surface, _, under = Jloader.GlobalFunctions.Water.At(at, 0)
	local wet = surface ~= nil and under ~= nil and under > 0.2

	return {
		Position = if wet then Vector3.new(at.X, surface :: number, at.Z) else at,
		Hit = hit,
		Wet = wet,
	}
end

function Probe.Skin(hit: RaycastResult): RaycastResult
	local over = Config.Skin

	return workspace:Raycast(hit.Position + Vector3.new(0, over, 0), Vector3.new(0, -over * 2, 0), skins) or hit
end

function Probe.Roofed(point: Vector3): boolean
	return Probe.Cast(point, Vector3.new(0, Config.Open.Up, 0)) ~= nil
end

function Probe.Wet(point: Vector3): boolean
	return Jloader.GlobalFunctions.Water.Submerged(point)
end

function Probe.Open(eye: Vector3, delta: number): number
	local settings = Config.Open
	wait -= delta

	if wait <= 0 then
		wait = settings.Every

		local tilt = math.rad(settings.Tilt)
		local up, out = math.cos(tilt) * settings.Up, math.sin(tilt) * settings.Up
		local clear = if Probe.Roofed(eye) then 0 else 2

		for turn = 0, 3 do
			local bearing = turn * math.pi / 2

			if not Probe.Cast(eye, Vector3.new(math.cos(bearing) * out, up, math.sin(bearing) * out)) then
				clear += 1
			end
		end

		wanted = clear / 6
	end

	shown += (wanted - shown) * (1 - math.exp(-delta / settings.Ease))

	return shown
end

function Probe.Bare(floor: Types.Floor): RaycastResult?
	local hit = Probe.Skin(floor.Hit)

	return if floor.Wet or hit.Normal.Y < Config.Dust.Level then nil else hit
end

function Probe.Look(hit: RaycastResult): Color3?
	local part = hit.Instance
	if part:FindFirstChildWhichIsA("SurfaceAppearance") and not part:GetAttribute(Config.Dust.Attribute) then return nil end

	local look = Floors.Look(hit)

	return look
end

function Probe.Ahead(air: Types.Air, shape: Types.Shape, rng: Random): Vector3
	local flat = Vector3.new(air.Look.X, 0, air.Look.Z)
	local ahead = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.xAxis
	local away = shape.Near + (shape.Far - shape.Near) * rng:NextNumber()

	return air.Eye + CFrame.Angles(0, math.rad(rng:NextNumber(-shape.Side, shape.Side)), 0) * ahead * away
end

function Probe.Gusty(at: Vector3, air: Types.Air, calm: number, rng: Random): boolean
	return rng:NextNumber() <= math.max(Jloader.GlobalFunctions.WindFronts.At(at.X, at.Z, air.Clock), calm)
end

function Probe.Sees(eye: Vector3, at: Vector3): boolean
	local way = eye - at
	local hit = Probe.Cast(at, way)

	return hit == nil or way.Magnitude - hit.Distance < Config.Open.Slack
end

function Probe.Spot(air: Types.Air, shape: Types.Shape, calm: number, rng: Random): Types.Floor?
	local settings = Config.Route

	for _ = 1, shape.Tries do
		local ahead = Probe.Ahead(air, shape, rng)
		if not Probe.Gusty(ahead, air, calm, rng) then continue end

		local floor = Probe.Floor(ahead + Vector3.new(0, settings.Up, 0), settings.Up + settings.Down + shape.Drop)
		if not floor then continue end

		if Probe.Sees(air.Eye, floor.Position + Vector3.new(0, shape.Seen, 0)) then return floor end
	end

	return nil
end

function Probe.Route(middle: Vector3, heading: Vector3, length: number, height: number): Types.Route?
	local settings = Config.Route
	local over = Vector3.new(0, height, 0)
	local start = middle - heading * length / 2 + over
	local up, down = Vector3.new(0, settings.Up, 0), height + settings.Up + settings.Down
	local first = Probe.Floor(start + up, down)
	local at = if first then first.Position + over else start

	if Probe.Roofed(at) then return nil end

	local points, marks = { at }, { 0 }
	local travelled, lowest = 0, at.Y

	for _ = 1, math.floor(length / settings.Step) do
		local ahead = at + heading * settings.Step
		local floor = Probe.Floor(ahead + up, down)
		local want = if floor then floor.Position.Y + height else -math.huge
		if want - at.Y > settings.Rise or want - lowest > settings.Climb then break end

		local reached = Vector3.new(ahead.X, math.max(want, at.Y - settings.Drop), ahead.Z)
		local way = reached - at
		if Probe.Cast(at, way) then break end

		travelled += way.Magnitude
		at = reached
		lowest = math.min(lowest, at.Y)
		table.insert(points, at)
		table.insert(marks, travelled)
	end

	if #points < settings.Fewest then return nil end

	return { Points = points, Marks = marks, Length = travelled }
end

function Probe.Nearest(route: Types.Route, eye: Vector3): number
	local least = math.huge

	for _, point in route.Points do
		least = math.min(least, (point - eye).Magnitude)
	end

	return least
end

function Probe.Along(route: Types.Route, along: number): Vector3
	local points, marks = route.Points, route.Marks
	local index = 1

	while index < #points - 1 and marks[index + 1] < along do
		index += 1
	end

	local a, b = points[index], points[index + 1]
	local before, after = points[index - 1] or a * 2 - b, points[index + 2] or b * 2 - a
	local t = (along - marks[index]) / math.max(marks[index + 1] - marks[index], 1e-3)

	if t >= 1 then return b + (b - a) * (t - 1) end

	local squared = t * t

	return (a * 2 + (b - before) * t + (before * 2 - a * 5 + b * 4 - after) * squared + (a * 3 - before - b * 3 + after) * squared * t) / 2
end

return Probe
