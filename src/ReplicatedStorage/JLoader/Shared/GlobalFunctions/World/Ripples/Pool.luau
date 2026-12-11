local Config = require("./Config")
local Types = require("./Types")

local Pool = {}

local active: { Types.Tile } = {}
local idle: { Types.Tile } = {}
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

local function build(): Types.Tile
	local part = Instance.new("Part")
	part.Name = "Ripple"
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Locked = true
	part.Transparency = 1

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(Config.Tile, Config.Tile)
	gui.LightInfluence = 0
	gui.Parent = part

	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.Size = UDim2.fromScale(1, 1)
	image.ImageRectSize = Vector2.new(Config.Tile, Config.Tile)
	image.Parent = gui

	return { Part = part, Image = image, Frame = 0, Age = 0, Duration = 1, Origin = CFrame.identity, Anchor = nil, AnchorFrom = Vector3.zero, Follow = 0, Drift = Vector3.zero, Since = 0 }
end

function Pool.Take(): Types.Tile
	local tile = table.remove(idle)

	if not tile and #active >= Config.MaxVisible then
		tile = table.remove(active, 1)
	end

	local taken = tile or build()
	taken.Part.Parent = home()
	table.insert(active, taken)

	return taken
end

function Pool.Step(delta: number): number
	for index = #active, 1, -1 do
		local tile = active[index]
		tile.Age += delta
		tile.Since += delta

		local frame = math.floor(Config.Frames * tile.Age / tile.Duration)

		if frame >= Config.Frames then
			tile.Part.Parent = nil
			table.remove(active, index)
			table.insert(idle, tile)
		else
			if frame ~= tile.Frame then
				tile.Frame = frame
				tile.Image.ImageRectOffset = Vector2.new((frame % Config.Columns) * Config.Tile, math.floor(frame / Config.Columns) * Config.Tile)
			end

			local anchor = tile.Anchor
			local offset = tile.Drift * tile.Since

			if anchor and tile.Follow > 0 and anchor.Parent then
				offset += (anchor.Position - tile.AnchorFrom) * Vector3.new(1, 0, 1) * tile.Follow
			end

			if offset ~= Vector3.zero then
				tile.Part.CFrame = tile.Origin + offset
			end
		end
	end

	return #active
end

function Pool.Clear()
	for _, list in { active, idle } do
		for _, tile in list do
			tile.Part:Destroy()
		end

		table.clear(list)
	end

	if folder then
		folder:Destroy()
		folder = nil
	end
end

return Pool
