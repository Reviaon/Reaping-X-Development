local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local Config = require("../Config")
local Types = require("../Types")

local Field = {}

local settings = Config.Underwater.Field
local inWater = false
local intensity = 0
local pitch = 0.5
local box: Part? = nil
local motes: ParticleEmitter? = nil
local risers: ParticleEmitter? = nil
local blur: BlurEffect? = nil
local connection: RBXScriptConnection? = nil

local function approach(rate: number, delta: number): number
	return 1 - math.exp(-math.max(rate, 0) * delta)
end

local function sequence(points: { { number } }): NumberSequence
	local keys = {}

	for _, point in points do
		table.insert(keys, NumberSequenceKeypoint.new(point[1], point[2]))
	end

	return NumberSequence.new(keys)
end

local function emitter(spec: Types.Particles, rising: boolean): ParticleEmitter
	local made = Instance.new("ParticleEmitter")
	made.Texture = settings.Texture
	made.Rate = 0
	made.Lifetime = spec.Lifetime
	made.Size = sequence(spec.Size)
	made.Color = ColorSequence.new(spec.Color)
	made.Transparency = sequence(spec.Transparency)
	made.LightEmission = spec.LightEmission or 0
	made.Speed = spec.Speed
	made.Acceleration = spec.Acceleration
	made.Drag = spec.Drag
	made.LockedToPart = false
	made.Shape = Enum.ParticleEmitterShape.Box
	made.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume

	if rising then
		local spread = spec.Spread or 0
		made.EmissionDirection = Enum.NormalId.Top
		made.SpreadAngle = Vector2.new(spread, spread)
	else
		made.SpreadAngle = Vector2.new(180, 180)
	end

	return made
end

local function place(part: BasePart)
	local camera = workspace.CurrentCamera
	if not camera or not box then return end

	local rotation = part.CFrame.Rotation
	local world = settings.Box
	local size = Vector3.zero

	for _, axis in { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis } do
		local along = rotation * axis
		size += axis * (math.abs(along.X) * world.X + math.abs(along.Y) * world.Y + math.abs(along.Z) * world.Z)
	end

	size = Vector3.new(math.min(size.X, part.Size.X), math.min(size.Y, part.Size.Y), math.min(size.Z, part.Size.Z))

	local centre = part.CFrame:PointToObjectSpace(camera.CFrame.Position + camera.CFrame.LookVector * settings.Forward)
	local room = (part.Size - size) / 2

	box.Size = size
	box.CFrame = part.CFrame * CFrame.new(
		math.clamp(centre.X, -room.X, room.X),
		math.clamp(centre.Y, -room.Y, room.Y),
		math.clamp(centre.Z, -room.Z, room.Z)
	)
end

local function build(part: BasePart)
	local made = Instance.new("Part")
	made.Name = "UnderwaterField"
	made.Anchored = true
	made.CanCollide = false
	made.CanQuery = false
	made.CanTouch = false
	made.CastShadow = false
	made.Transparency = 1

	box = made
	place(part)

	local drift = emitter(settings.Motes, false)
	local rise = emitter(settings.Risers, true)
	drift.Parent = made
	rise.Parent = made
	made.Parent = workspace.Terrain
	motes, risers = drift, rise

	local share = Jloader.GlobalFunctions.Detail.Lerp(settings.DetailShare, 1)

	drift:Emit(math.floor(settings.Motes.Prewarm * share))
	rise:Emit(math.floor(settings.Risers.Prewarm * share))
end

local function drop()
	if motes then motes:Clear() end
	if risers then risers:Clear() end

	motes, risers = nil, nil

	if box then
		box:Destroy()
		box = nil
	end
end

local function lens(): BlurEffect
	if blur and blur.Parent then return blur end

	local made = Instance.new("BlurEffect")
	made.Name = settings.BlurName
	made.Size = 0
	made.Parent = Lighting
	blur = made

	return made
end

local function stop()
	if connection then
		connection:Disconnect()
		connection = nil
	end

	drop()

	if blur then
		blur:Destroy()
		blur = nil
	end

	intensity = 0
end

local function step(delta: number)
	local camera = workspace.CurrentCamera
	if not camera then return end

	local _, part, depth = Jloader.GlobalFunctions.Water.At(camera.CFrame.Position, 0)
	local here = inWater and part ~= nil and depth ~= nil
	local wanted = if here and depth then math.clamp(depth / settings.FadeDepth, 0, 1) else 0

	intensity += (wanted - intensity) * approach(settings.IntensityRate, delta)
	pitch += ((camera.CFrame.LookVector.Y + 1) / 2 - pitch) * approach(settings.PitchRate, delta)

	if here and part then
		if not box then
			build(part)
		else
			place(part)
		end

		local share = Jloader.GlobalFunctions.Detail.Lerp(settings.DetailShare, 1) * intensity

		if motes then motes.Rate = settings.Motes.Rate * share end
		if risers then risers.Rate = settings.Risers.Rate * share end
	elseif box then
		drop()
	end

	local current = lens()
	current.Size = (settings.BlurDown - (settings.BlurDown - settings.BlurUp) * pitch) * intensity
	current.Enabled = intensity > 0.01

	if not inWater and intensity <= 0.01 then
		stop()
	end
end

function Field.Enter()
	inWater = true
	if connection then return end

	local camera = workspace.CurrentCamera
	pitch = if camera then (camera.CFrame.LookVector.Y + 1) / 2 else 0.5
	connection = RunService.RenderStepped:Connect(step)
end

function Field.Exit()
	inWater = false
	drop()
end

return Field
