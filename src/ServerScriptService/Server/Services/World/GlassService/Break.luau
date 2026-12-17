local Glass = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Glass")

local Config = require("./Config")
local Types = require("./Types")

local Break = {}

local saved: { [BasePart]: Types.Saved } = {}
local leftovers: { BasePart } = {}
local seeds = Random.new()

local function span(centre: number, length: number, section: number): (number, number)
	if length <= section then return -length / 2, length / 2 end

	local from = math.clamp(centre - section / 2, -length / 2, length / 2 - section)
	return from, from + section
end

local function leftover(part: BasePart, pane: Glass.Pane, x0: number, x1: number, y0: number, y1: number)
	if x1 - x0 < Config.Thinnest or y1 - y0 < Config.Thinnest then return end

	local piece = Instance.new("Part")
	piece.Name = part.Name
	piece.Anchored = true
	piece.Color = part.Color
	piece.Material = part.Material
	piece.MaterialVariant = part.MaterialVariant
	piece.Transparency = part.Transparency
	piece.Reflectance = part.Reflectance
	piece.CastShadow = part.CastShadow
	piece.CanCollide = part.CanCollide
	piece.CanQuery = part.CanQuery
	piece.CanTouch = part.CanTouch
	piece.TopSurface = Enum.SurfaceType.Smooth
	piece.BottomSurface = Enum.SurfaceType.Smooth
	piece.Size = Vector3.new(x1 - x0, y1 - y0, pane.Thickness)
	piece.CFrame = pane.Frame * CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, 0)
	piece:AddTag(Glass.Config.Tag)
	piece.Parent = part.Parent

	table.insert(leftovers, piece)
end

local function hide(part: BasePart)
	if not saved[part] then
		saved[part] = { Transparency = part.Transparency, CanCollide = part.CanCollide, CanQuery = part.CanQuery, CanTouch = part.CanTouch }
	end

	part:SetAttribute(Glass.Config.Broken, true)
	part.Transparency = 1
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
end

function Break.Pane(service, part: BasePart, point: Vector3, velocity: Vector3): boolean
	if Glass.Broken(part) or not part:IsDescendantOf(workspace) then return false end

	local pane = Glass.Pane(part)
	local look = Glass.Look(part)
	local at = pane.Frame:PointToObjectSpace(point)
	local cut = part.ClassName == "Part"
	local section = if cut then Config.Section else math.huge
	local x0, x1 = span(at.X, pane.Width, section)
	local y0, y1 = span(at.Y, pane.Height, section)
	local w, h = pane.Width / 2, pane.Height / 2

	hide(part)

	leftover(part, pane, -w, x0, -h, h)
	leftover(part, pane, x1, w, -h, h)
	leftover(part, pane, x0, x1, -h, y0)
	leftover(part, pane, x0, x1, y1, h)

	local region = pane.Frame * CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, 0)
	local size = Vector3.new(x1 - x0, y1 - y0, pane.Thickness)

	service.Shattered:FireAll(region, size, point, velocity, seeds:NextInteger(1, 2 ^ 30), look)
	service.Broke:Fire(part, point)

	return true
end

function Break.Reset()
	for part, was in saved do
		if part.Parent then
			part:SetAttribute(Glass.Config.Broken, nil)
			part.Transparency = was.Transparency
			part.CanCollide = was.CanCollide
			part.CanQuery = was.CanQuery
			part.CanTouch = was.CanTouch
		end
	end

	for _, piece in leftovers do
		piece:Destroy()
	end

	table.clear(saved)
	table.clear(leftovers)
end

return Break
