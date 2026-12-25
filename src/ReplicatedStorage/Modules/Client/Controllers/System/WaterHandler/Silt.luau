--[[@
	**Silt**: sand a swimmer's kicks lift off the bed as they pass close over it
	- **Only there:** the wind can't reach a bed, so nothing else lifts from one
	- **Where they swim:** a patch for every `Every` studs covered under water within `Near` of a loose bed (`Loose`). Closer and faster lift more, and hanging still lifts none
	- **Each patch** gives one low breath of the bed's own colour where it lies, thrown back off the kick, which hangs and settles. It never follows the swimmer
	- **Every player nearby**, worked out on each client from where the bodies are, so a trail over the bed gives a swimmer away
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local Floors = require("@game/ReplicatedStorage/Modules/Client/Controllers/Character/FootstepHandler/Surface/Ground")
local Puffs = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/Puffs")

local Config = require("./Config")
local Types = require("./Types")

local Silt = {}

local WHITE = Color3.new(1, 1, 1)

local settings = Config.Silt
local rng = Random.new()
local bodies: { [Model]: Types.SiltBody } = setmetatable({}, { __mode = "k" }) :: any
local since = 0

local lift = Puffs.Pooled(function()
	local part = Puffs.Host("Silt", settings.Patch)

	return { Part = part, Puffs = Puffs.Make(settings.Puffs, part) }
end, Puffs.Longest(settings.Puffs))

local function share(range: NumberRange, value: number): number
	return math.clamp((value - range.Min) / (range.Max - range.Min), 0, 1)
end

local function flat(vector: Vector3): Vector3
	local level = Vector3.new(vector.X, 0, vector.Z)

	return if level.Magnitude > 1e-3 then level.Unit else Vector3.zero
end

local function kick(root: BasePart, way: Vector3, speed: number, detail: number)
	local along = flat(way)
	local side = Vector3.new(-along.Z, 0, along.X) * rng:NextNumber(-settings.Stray, settings.Stray)
	local bed = Jloader.GlobalFunctions.Water.Bed(root.Position - along * settings.Behind + side, settings.Near.Max)
	if not bed or not settings.Loose[bed.Material] then return end

	local close = 1 - share(settings.Near, bed.Distance)
	local strength = close * (settings.Slow + (1 - settings.Slow) * share(settings.Speed, speed)) * detail
	if strength < settings.Weakest then return end

	local out = (bed.Normal - along * math.tan(math.rad(settings.Lean))).Unit

	lift(CFrame.lookAlong(bed.Position + bed.Normal * settings.Over, out), Floors.Look(bed):Lerp(WHITE, settings.Pale), strength)
end

local function follow(character: Model, root: BasePart, delta: number, detail: number)
	local at = root.Position
	local body = bodies[character]

	if not body then
		bodies[character] = { Last = at, Gone = 0 }
		return
	end

	local moved = at - body.Last
	local speed = moved.Magnitude / delta
	body.Last = at

	local Water = Jloader.GlobalFunctions.Water
	local _, _, depth = Water.At(at, 0)

	if not depth or depth < settings.Under or speed < settings.Speed.Min or speed > settings.Jumped or Water.Dry(character) then
		body.Gone = 0
		return
	end

	body.Gone += moved.Magnitude

	if body.Gone >= settings.Every then
		body.Gone = 0
		kick(root, moved, speed, detail)
	end
end

local function step(delta: number)
	since += delta
	if since < settings.Scan then return end

	local passed = since
	since = 0

	local camera = workspace.CurrentCamera
	if not camera then return end

	debug.profilebegin("Silt")

	local detail = Jloader.GlobalFunctions.Detail.Lerp(settings.Least, 1)
	local eye = camera.CFrame.Position

	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")

		if character and root and root:IsA("BasePart") and (root.Position - eye).Magnitude <= settings.Reach * detail then
			follow(character, root, passed, detail)
		end
	end

	debug.profileend()
end

function Silt.Run()
	RunService.Heartbeat:Connect(step)
end

return Silt
