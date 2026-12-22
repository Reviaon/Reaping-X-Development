local Carrier = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Carrier")

local Config = require("./Config")
local Types = require("./Types")

local Streak = {}

local free: { Types.Streak } = {}
local sinking: { { Streak: Types.Streak, From: number } } = {}

local function layer(settings: Types.StreakLayer, part: BasePart, head: Attachment): Types.StreakTail
	local tail = Instance.new("Attachment")
	tail.Parent = part

	local beam = Instance.new("Beam")
	beam.Attachment0 = tail
	beam.Attachment1 = head
	beam.FaceCamera = true
	beam.Segments = 8
	beam.Texture = settings.Texture
	beam.TextureMode = Enum.TextureMode.Stretch
	beam.TextureLength = 0.5
	beam.TextureSpeed = 0
	beam.Width0 = settings.Tail
	beam.Width1 = settings.Head
	beam.Color = settings.Color
	beam.Transparency = settings.Transparency
	beam.LightEmission = settings.Glow
	beam.LightInfluence = 0
	beam.Brightness = settings.Bright
	beam.Parent = part

	return { At = tail, Length = settings.Length }
end

local function flare(settings: Types.FlareSettings, head: Attachment): ParticleEmitter
	local made = Instance.new("ParticleEmitter")
	made.Texture = settings.Texture
	made.Color = ColorSequence.new(settings.Color)
	made.Size = NumberSequence.new(settings.Size)
	made.Transparency = NumberSequence.new(settings.Transparency)
	made.LightEmission = settings.Glow
	made.LightInfluence = 0
	made.Brightness = settings.Bright
	made.Lifetime = NumberRange.new(3)
	made.Speed = NumberRange.new(0)
	made.Rotation = NumberRange.new(0, 360)
	made.LockedToPart = true
	made.Rate = 0
	made.Parent = head

	return made
end

local function make(): Types.Streak
	local settings = Config.Turret.Look.Streak

	local part = Instance.new("Part")
	part.Name = "Round"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.one * 0.2

	local head = Instance.new("Attachment")
	head.Parent = part

	local light = Instance.new("PointLight")
	light.Color = settings.Light.Color
	light.Brightness = settings.Light.Brightness
	light.Range = settings.Light.Range
	light.Parent = part

	local tails, flares = {}, {}

	for _, each in settings.Layers do
		table.insert(tails, layer(each, part, head))
	end

	for _, each in settings.Flares do
		table.insert(flares, flare(each, head))
	end

	return { Part = part, Tails = tails, Flares = flares, Light = light }
end

function Streak.Place(streak: Types.Streak, path: CFrame, travelled: number)
	streak.Part.CFrame = path * CFrame.new(0, 0, -travelled)

	for _, tail in streak.Tails do
		tail.At.Position = Vector3.new(0, 0, math.clamp(travelled, 0.05, tail.Length))
	end
end

function Streak.Begin(path: CFrame, into: Instance): Types.Streak
	local streak = table.remove(free) or make()

	Streak.Place(streak, path, 0)
	streak.Part.Parent = into
	streak.Light.Enabled = true

	for _, each in streak.Flares do
		each:Emit(1)
	end

	return streak
end

function Streak.End(streak: Types.Streak, now: number)
	for _, each in streak.Flares do
		each:Clear()
	end

	streak.Light.Enabled = false

	table.insert(sinking, { Streak = streak, From = now })
end

function Streak.Step(now: number)
	for index = #sinking, 1, -1 do
		local sink = sinking[index]
		local sunk = (now - sink.From) * Carrier.Config.Round.Speed
		local gone = true

		for _, tail in sink.Streak.Tails do
			local left = math.min(tail.At.Position.Z, tail.Length - sunk)

			tail.At.Position = Vector3.new(0, 0, math.max(left, 0.05))
			gone = gone and left <= 0.05
		end

		if gone then
			table.remove(sinking, index)
			sink.Streak.Part.Parent = nil
			table.insert(free, sink.Streak)
		end
	end
end

return Streak
