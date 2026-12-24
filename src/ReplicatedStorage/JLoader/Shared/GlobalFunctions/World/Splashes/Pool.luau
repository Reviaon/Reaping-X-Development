local Config = require("./Config")
local Types = require("./Types")

local Pool = {}

local active: { Types.Sheet } = {}
local idle: { Types.Sheet } = {}
local folder: Instance? = nil

local function home(): Instance
	if folder and folder.Parent then return folder end

	local world = workspace:FindFirstChild("World")
	local visuals = world and world:FindFirstChild("Visuals")
	local made = Instance.new("Folder")
	made.Name = Config.Folder
	made.Parent = visuals or workspace
	folder = made

	return made
end

local function layer(part: Part, name: string, settings: Types.Layer): ImageLabel
	local gui = Instance.new("SurfaceGui")
	gui.Name = name
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(Config.Tile, Config.Tile)
	gui.LightInfluence = settings.LightInfluence
	gui.Brightness = settings.Brightness
	gui.ZOffset = settings.Order
	gui.Parent = part

	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.Size = UDim2.fromScale(1, 1)
	image.ImageColor3 = settings.Color
	image.ImageTransparency = settings.Transparency
	image.Parent = gui

	return image
end

local function build(): (Part, { [string]: ImageLabel })
	local part = Instance.new("Part")
	part.Name = "Splash"
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Locked = true
	part.Transparency = 1

	local images = {}

	for name, settings in Config.Layers do
		images[name] = layer(part, name, settings)
	end

	return part, images
end

local function show(sheet: Types.Sheet, frame: number)
	local tile = Config.Tile
	local corner = Vector2.new((frame % Config.Columns) * tile, math.floor(frame / Config.Columns) * tile)

	sheet.Frame = frame

	for _, image in sheet.Images do
		image.ImageRectOffset = if sheet.Thrown.Flip then corner + Vector2.new(tile, 0) else corner
	end
end

local function facing(thrown: Types.Throw, eye: Vector3): CFrame
	local toEye = eye - thrown.At
	local level = Vector3.new(toEye.X, 0, toEye.Z)
	local upright = if level.Magnitude > 1e-3 then CFrame.lookAt(thrown.At, thrown.At + level) else CFrame.new(thrown.At)
	local above = math.atan2(toEye.Y, level.Magnitude)

	return upright * CFrame.Angles(math.clamp(above, 0, math.rad(Config.Tilt)), 0, 0) * CFrame.new(0, thrown.Size * thrown.Foot, 0)
end

function Pool.Throw(thrown: Types.Throw, eye: Vector3)
	local sheet = table.remove(idle)

	if not sheet and #active >= Config.Most then
		sheet = table.remove(active, 1)
	end

	if not sheet then
		local part, images = build()
		sheet = { Part = part, Images = images, Thrown = thrown, Age = 0, Frame = 0 }
	end

	local taken = sheet :: Types.Sheet
	taken.Thrown = thrown
	taken.Age = 0

	for name, image in taken.Images do
		image.Image = thrown.Look[name]
		image.ImageRectSize = Vector2.new(if thrown.Flip then -Config.Tile else Config.Tile, Config.Tile)
	end

	show(taken, 0)

	taken.Part.Size = Vector3.new(thrown.Size, thrown.Size, Config.Thickness)
	taken.Part.CFrame = facing(thrown, eye)
	taken.Part.Parent = home()
	table.insert(active, taken)
end

function Pool.Step(delta: number, eye: Vector3): number
	local parts: { BasePart } = {}
	local frames: { CFrame } = {}

	for index = #active, 1, -1 do
		local sheet = active[index]
		sheet.Age += delta

		local frame = math.floor(Config.Frames * (sheet.Age / sheet.Thrown.Life) ^ Config.Rush)

		if frame >= Config.Frames then
			sheet.Part.Parent = nil
			table.remove(active, index)
			table.insert(idle, sheet)
			continue
		end

		if frame ~= sheet.Frame then
			show(sheet, frame)
		end

		table.insert(parts, sheet.Part)
		table.insert(frames, facing(sheet.Thrown, eye))
	end

	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end

	return #active
end

return Pool
