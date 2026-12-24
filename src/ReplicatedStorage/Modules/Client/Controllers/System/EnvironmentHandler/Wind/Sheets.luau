local Config = require("./Config")
local Probe = require("./Probe")
local Types = require("./Types")

local Sheets = {}

local rng = Random.new()
local kept: BasePart? = nil

local function pick(range: NumberRange): number
	return rng:NextNumber(range.Min, range.Max)
end

local function build(flock: Types.Flock): Types.Sheet
	local part = flock.Host or Probe.Host(flock.Name)
	local back, front = Instance.new("Attachment"), Instance.new("Attachment")
	local beam = Instance.new("Beam")

	flock.Host = part
	back.Parent = part
	front.Parent = part
	beam.Attachment0 = back
	beam.Attachment1 = front
	beam.FaceCamera = true
	beam.Segments = 8
	beam.TextureMode = Enum.TextureMode.Stretch
	beam.TextureLength = 1
	beam.TextureSpeed = 0
	beam.LightInfluence = flock.Settings.LightInfluence
	beam.Enabled = false
	beam.Parent = part

	return {
		Beam = beam,
		Back = back,
		Front = front,
		Route = nil,
		Along = 0,
		Length = 0,
		Width = 0,
		Height = 0,
		Speed = 0,
		Age = 0,
		Life = 0,
		Shown = -1,
		Image = 1,
		Left = nil,
	}
end

local function face(settings: Types.SheetSettings, sheet: Types.Sheet, eye: Vector3)
	local back = sheet.Back.WorldPosition
	local way, off = sheet.Front.WorldPosition - back, eye - back
	local left = settings.Left ~= nil and way.Z * off.X - way.X * off.Z > 0

	if left ~= sheet.Left then
		sheet.Left = left
		sheet.Beam.Texture = (if left then settings.Left :: { string } else settings.Images)[sheet.Image]
	end
end

local function plainly(sheet: Types.Sheet, eye: Vector3): number
	local back = sheet.Back.WorldPosition
	local way, off = sheet.Front.WorldPosition - back, eye - back
	local length = way.Magnitude
	if length < 1e-3 then return 1 end

	local nearest = off - way * math.clamp(off:Dot(way) / (length * length), 0, 1)
	local view = off - way / 2
	local settings = Config.Plain
	local side = way:Cross(view).Magnitude / (length * math.max(view.Magnitude, 1e-3))

	return math.clamp((nearest.Magnitude - settings.Near) / (settings.Far - settings.Near), 0, 1)
		* math.clamp((side - settings.Along) / (settings.Across - settings.Along), 0, 1)
end

local function show(flock: Types.Flock, sheet: Types.Sheet, eye: Vector3)
	local settings = flock.Settings
	local share = sheet.Age / sheet.Life

	local route = sheet.Route :: Types.Route
	local width = sheet.Width * (0.7 + 0.3 * share)
	local rise = if settings.Lift then Vector3.new(0, width * settings.Lift - sheet.Height, 0) else Vector3.zero

	sheet.Beam.Width0 = width
	sheet.Beam.Width1 = width
	sheet.Back.WorldPosition = Probe.Along(route, sheet.Along) + rise
	sheet.Front.WorldPosition = Probe.Along(route, sheet.Along + sheet.Length) + rise
	face(settings, sheet, eye)

	local level = math.clamp(math.min(share, 1 - share) / settings.Ends, 0, 1) * (if settings.Lift then plainly(sheet, eye) else 1)

	if math.abs(level - sheet.Shown) > 0.03 then
		sheet.Shown = level
		sheet.Beam.Transparency = NumberSequence.new(1 - (1 - settings.Clearest) * level)
	end
end

local function launch(flock: Types.Flock, air: Types.Air)
	local settings = flock.Settings
	local spot = Probe.Spot(air, settings.Spots, 0, rng)
	if not spot then return end

	local tint = flock.Tint(spot)
	if not tint then return end

	local length, life, height = pick(settings.Length), pick(settings.Life), pick(settings.Height)
	local route = Probe.Route(spot.Position, air.Heading, length + settings.Speed * life, height)
	if not route or route.Length < length * 1.5 or Probe.Nearest(route, air.Eye) < settings.Closest then return end

	local sheet = table.remove(flock.Idle) or build(flock)

	sheet.Route = route
	sheet.Along = 0
	sheet.Length = length
	sheet.Width = pick(settings.Width)
	sheet.Height = height
	sheet.Speed = math.min(settings.Speed, (route.Length - length) / life)
	sheet.Age = 0
	sheet.Life = life
	sheet.Shown = -1
	sheet.Image = rng:NextInteger(1, #settings.Images)
	sheet.Left = nil
	sheet.Beam.Color = ColorSequence.new(tint)
	show(flock, sheet, air.Eye)
	sheet.Beam.Enabled = true
	table.insert(flock.Live, sheet)
end

function Sheets.Keep(lists: { { string } })
	local part = Probe.Host("WindKept")
	local settings = Config.Kept

	for _, images in lists do
		for _, image in images do
			local back, front = Instance.new("Attachment"), Instance.new("Attachment")
			local beam = Instance.new("Beam")

			back.Position = Vector3.new(-settings.Size, 0, 0)
			front.Position = Vector3.new(settings.Size, 0, 0)
			back.Parent = part
			front.Parent = part
			beam.Attachment0 = back
			beam.Attachment1 = front
			beam.Texture = image
			beam.FaceCamera = true
			beam.Segments = 1
			beam.Width0 = settings.Size
			beam.Width1 = settings.Size
			beam.Transparency = NumberSequence.new(settings.Transparency)
			beam.Parent = part
		end
	end

	kept = part
end

function Sheets.Rest(air: Types.Air)
	if kept then
		kept.CFrame = CFrame.lookAlong(air.Eye + air.Look * Config.Kept.Ahead, air.Look)
	end
end

function Sheets.Flock(name: string, settings: Types.SheetSettings, tint: (Types.Floor) -> Color3?): Types.Flock
	return { Name = name, Settings = settings, Tint = tint, Live = {}, Idle = {}, Host = nil, Credit = 0 }
end

function Sheets.Step(flock: Types.Flock, air: Types.Air, delta: number, blowing: boolean)
	local settings, live = flock.Settings, flock.Live

	for index = #live, 1, -1 do
		local sheet = live[index]
		sheet.Age += delta
		sheet.Along += sheet.Speed * delta

		if sheet.Age >= sheet.Life then
			sheet.Beam.Enabled = false
			sheet.Route = nil
			live[index] = live[#live]
			live[#live] = nil
			table.insert(flock.Idle, sheet)
		else
			show(flock, sheet, air.Eye)
		end
	end

	if not blowing then return end

	flock.Credit = math.min(flock.Credit + settings.Rate * air.Pace * delta, 2)

	if flock.Credit >= 1 then
		flock.Credit -= 1

		if #live < settings.Most then
			launch(flock, air)
		end
	end
end

return Sheets
