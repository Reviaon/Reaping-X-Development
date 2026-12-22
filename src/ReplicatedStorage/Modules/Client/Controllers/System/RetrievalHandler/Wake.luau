local Config = require("./Config")
local Types = require("./Types")

local Wake = {}

local free: { Types.Wake } = {}
local hanging: { Types.Wake } = {}

local function make(): Types.Wake
	local part = Instance.new("Part")
	part.Name = "Wake"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.one * 0.2

	local from, to = Instance.new("Attachment"), Instance.new("Attachment")
	from.Parent = part
	to.Parent = part

	local beams = {}

	for index, settings in Config.Turret.Look.Wake.Layers do
		local beam = Instance.new("Beam")
		beam.Attachment0 = from
		beam.Attachment1 = to
		beam.FaceCamera = true
		beam.Segments = 10
		beam.Texture = settings.Texture
		beam.TextureMode = if settings.Every then Enum.TextureMode.Wrap else Enum.TextureMode.Stretch
		beam.TextureLength = settings.Every or 1
		beam.TextureSpeed = 0
		beam.Color = settings.Color
		beam.LightEmission = settings.Glow
		beam.LightInfluence = 1 - settings.Glow
		beam.Brightness = settings.Bright
		beam.Parent = part
		beams[index] = beam
	end

	return { Part = part, To = to, Beams = beams, Path = CFrame.identity, StartedAt = 0 }
end

function Wake.Begin(path: CFrame, now: number, into: Instance): Types.Wake
	local wake = table.remove(free) or make()

	wake.Path = path
	wake.StartedAt = now
	wake.Part.CFrame = path
	wake.To.Position = Vector3.new(0, 0, -0.05)

	for _, beam in wake.Beams do
		beam.Enabled = true
		beam.Transparency = NumberSequence.new(1)
	end

	wake.Part.Parent = into
	table.insert(hanging, wake)

	return wake
end

function Wake.Reach(wake: Types.Wake, travelled: number)
	wake.To.Position = Vector3.new(0, 0, -math.max(travelled, 0.05))
end

local function thin(wake: Types.Wake, age: number): boolean
	local gone = true

	for index, settings in Config.Turret.Look.Wake.Layers do
		local beam = wake.Beams[index]
		local share = age / settings.Life

		if share >= 1 then
			beam.Enabled = false
			continue
		end

		local width = settings.Width.From + (settings.Width.To - settings.Width.From) * math.sqrt(share)

		gone = false
		beam.Width0 = width
		beam.Width1 = width
		beam.Transparency = NumberSequence.new(1 - (1 - settings.Transparency) * (1 - share) ^ 1.5)
	end

	return gone
end

function Wake.Step(now: number)
	local rise = Config.Turret.Look.Wake.Rise

	for index = #hanging, 1, -1 do
		local wake = hanging[index]
		local age = now - wake.StartedAt

		wake.Part.CFrame = wake.Path + Vector3.yAxis * (rise * age)

		if thin(wake, age) then
			table.remove(hanging, index)
			wake.Part.Parent = nil
			table.insert(free, wake)
		end
	end
end

return Wake
