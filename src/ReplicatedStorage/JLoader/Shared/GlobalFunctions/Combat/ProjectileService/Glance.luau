--[[@
	**Glance**: a shot turned aside by something hard, instead of sticking in it
	- **`Off`** bounces it off the retrieval carrier's hull (`GlobalFunctions.World.Carrier`), however it struck
	- **`Skips`** says whether it met the world flat enough to skip along it: under the struck surface's own `Skip` angle (`ProjectileLibrary/Surfaces`), still fast, and not too often. **`Skip`** gives the shot it becomes: slower, and falling harder now it no longer flies straight
	- **Rebounds:** a shot whose settings say so (`Config.Rebound`) skips off everything until it is slow enough to lie on level ground
	- **The same everywhere:** the stray is seeded from where the first shot was loosed, so the server and every client work out the same bounce with nothing sent
]]
local ProjectileLibrary = require("@game/ReplicatedStorage/Libraries/ProjectileLibrary")

local Bodies = require("./Ray/Bodies")
local Config = require("./Config")
local Types = require("./Types")

local Glance = {}

local function seedOf(shot): number
	local origin = shot.Origin
	return math.floor(math.abs(origin.X * 7919 + origin.Y * 104729 + origin.Z * 1299709)) % 2 ^ 31
end

local function stray(vector: Vector3, seed: number, degrees: number): Vector3
	local random = Random.new(seed)
	local most = math.rad(degrees)

	return CFrame.Angles(random:NextNumber(-most, most), random:NextNumber(-most, most), random:NextNumber(-most, most)):VectorToWorldSpace(vector)
end

local function turned(shot, strike: Types.Strike, at: number, velocity: Vector3, settings: Types.Bounce)
	local seed = shot.Seed or seedOf(shot)
	local normal = strike.Normal
	local met = velocity - strike.Velocity
	local into = met:Dot(normal)
	local bounced = stray((met - normal * into) * settings.Slide + normal * (math.abs(into) * settings.Bounce), seed, settings.Stray)
	local away = bounced:Dot(normal)

	if away < settings.Least then
		bounced += normal * (settings.Least - away)
	end

	local leaving = bounced + strike.Velocity
	local leg = table.clone(shot)

	leg.Origin = strike.Position + normal * settings.Inset
	leg.Direction = leaving.Unit
	leg.Speed = leaving.Magnitude
	leg.MaxRange = leg.Speed * settings.Life
	leg.FiredAt = shot.FiredAt + at
	leg.LitAt = if shot.LitAt and shot.LitAt <= at then 0 else nil
	leg.Glances = (shot.Glances or 0) + 1
	leg.Seed = seed + 1

	return leg
end

function Glance.Off(shot, strike: Types.Strike, at: number, velocity: Vector3)
	return turned(shot, strike, at, velocity, Config.Glance)
end

function Glance.Spent(shot): boolean
	return (shot.Glances or 0) >= Config.Glance.Most
end

local function rebounds(shot, result: RaycastResult, velocity: Vector3): boolean
	local settings = Config.Rebound
	if (shot.Skips or 0) >= settings.Most or Bodies.Owner(result.Instance) then return false end

	return result.Normal.Y < settings.Floor or -velocity:Dot(result.Normal) > settings.Rest
end

function Glance.Skips(shot, result: RaycastResult, velocity: Vector3): boolean
	if shot.Rebounds then return rebounds(shot, result, velocity) end

	local settings = Config.Skip
	local speed = velocity.Magnitude
	if speed < settings.Speed or (shot.Skips or 0) >= settings.Most then return false end

	local limit = ProjectileLibrary.Surface(result).Skip
	local ground = result.Instance :: BasePart
	if not limit or not ground.Anchored or Bodies.Owner(ground) then return false end

	local into = -velocity:Dot(result.Normal) / speed

	return into > 0 and into <= math.sin(math.rad(limit))
end

function Glance.Skip(shot, result: RaycastResult, at: number, velocity: Vector3)
	local strike = { Id = 0, Share = 1, Position = result.Position, Normal = result.Normal, Velocity = Vector3.zero }
	local settings: any = if shot.Rebounds then Config.Rebound else Config.Skip
	local leg = turned(shot, strike, at, velocity, settings)

	leg.Skips = (shot.Skips or 0) + 1
	leg.Gravity = if shot.Skips then shot.Gravity else shot.Gravity * settings.Heavier
	leg.Spent = shot.Rebounds

	return leg
end

return Glance
