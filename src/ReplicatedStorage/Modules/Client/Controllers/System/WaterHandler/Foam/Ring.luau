local Config = require("../Config")
local Types = require("../Types")
local Shape = require("./Shape")

local Ring = {}

Ring.Beams = 0

local freeAttachments: { Attachment } = {}
local freeBeams: { Beam } = {}
local cover = RaycastParams.new()

cover.FilterType = Enum.RaycastFilterType.Exclude
cover.RespectCanCollide = true

local function find(path: { string }): Instance?
	local found: Instance? = workspace

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

local function host(surface: Types.Surface): BasePart?
	local made = surface.Host
	if made and made.Parent then return made end

	local folder = find(Config.Folder)
	if not folder then return nil end

	local part = Instance.new("Part")
	part.Name = "WaterFoam"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.CFrame = CFrame.new(surface.Origin)
	part.Parent = folder

	surface.Host = part

	return part
end

local function attachment(): Attachment
	local taken = table.remove(freeAttachments)
	if taken then return taken end

	local made = Instance.new("Attachment")
	made.Name = "Foam"

	return made
end

local function beam(): Beam
	local taken = table.remove(freeBeams)
	if taken then return taken end

	local settings = Config.Foam
	local made = Instance.new("Beam")
	made.Name = "Foam"
	made.FaceCamera = false
	made.Segments = 1
	made.Color = ColorSequence.new(settings.Color)
	made.Transparency = NumberSequence.new(settings.Transparency)
	made.LightEmission = 0
	made.LightInfluence = settings.LightInfluence
	made.ZOffset = settings.Front

	return made
end

local function outline(key: BasePart, y: number): ({ Vector3 | false }?, Vector3?, boolean)
	local exact = key:IsA("Part") and key.Shape == Enum.PartType.Block and not key:FindFirstChildWhichIsA("DataModelMesh")

	if exact then
		local points, centre = Shape.Block(key, y)

		return points :: any, centre, true
	end

	local points, centre = Shape.Rays(key, y)

	return points, centre, false
end

local function nodes(points: { Vector3 | false }, centre: Vector3, surface: Types.Surface, from: Vector3, far: number): ({ Types.Node }, number, boolean)
	local settings = Config.Foam
	local count = #points
	local reach = settings.Width / 2 - settings.Inset
	local list: { Types.Node } = table.create(count)
	local perimeter = 0
	local partial = false

	for index, point in points do
		local node: Types.Node = { Ok = false, Arc = perimeter }
		local after = points[index % count + 1]

		list[index] = node

		if point and after then
			perimeter += (after - point).Magnitude
		end

		if point then
			local height, inside = Shape.At(surface, point.X, point.Z)
			local delta = point - from

			if delta:Dot(delta) > far then
				partial = true
			elseif inside then
				local before = points[(index - 2) % count + 1]
				local sideIn = if before then Shape.Side(before, point) else nil
				local sideOut = if after then Shape.Side(point, after) else nil
				local out = sideIn or sideOut
				local miter = 1

				if sideIn and sideOut and (sideIn + sideOut).Magnitude > 1e-3 then
					out = (sideIn + sideOut).Unit
					miter = 1 / math.clamp((out :: Vector3):Dot(sideIn), 0.5, 1)
					node.Straight = miter < 1.001
				elseif not out then
					local flat = Vector3.new(point.X - centre.X, 0, point.Z - centre.Z)
					out = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.xAxis
				end

				local at = Vector3.new(point.X, height + settings.Lift, point.Z) + (out :: Vector3) * (reach * miter)
				Shape.Spent += 1

				local over = workspace:Raycast(at + Vector3.new(0, settings.Cover, 0), Vector3.new(0, settings.Lift - settings.Cover, 0), cover)

				if not over then
					node.Ok = true
					node.At = at
					node.Out = out
					node.Width = settings.Width * miter
				end
			end
		end
	end

	return list, perimeter, partial
end

local function keep(list: { Types.Node }, exact: boolean): { number }
	local count = #list
	local kept = {}
	local since = 0

	for index, node in list do
		if node.Ok then
			local before = list[(index - 2) % count + 1]
			local after = list[index % count + 1]
			local step = ((node.At :: Vector3) - (before.At or node.At :: Vector3)).Magnitude

			if exact and index > 1 and node.Straight and before.Ok and after.Ok and since + step < Config.Foam.MergeLength then
				since += step
			else
				since = 0
				table.insert(kept, index)
			end
		end
	end

	return kept
end

function Ring.Release(ring: Types.Ring)
	Ring.Beams -= #ring.Beams

	for _, piece in ring.Beams do
		piece.Beam.Parent = nil
		piece.Beam.Attachment0 = nil
		piece.Beam.Attachment1 = nil
		table.insert(freeBeams, piece.Beam)
	end

	for _, taken in ring.Attachments do
		taken.Parent = nil
		table.insert(freeAttachments, taken)
	end
end

function Ring.Build(key: BasePart, surface: Types.Surface, from: Vector3, reach: number, limit: number): Types.Ring | false | nil
	local settings = Config.Foam
	local halfX, halfZ = Shape.Footprint(key.CFrame, key.Size)
	local span = math.max(halfX, halfZ) * 2
	if span < settings.MinSpan or span > settings.MaxSpan then return false end

	local y = Shape.At(surface, key.Position.X, key.Position.Z) + settings.Probe
	local points, centre, exact = outline(key, y)
	if not points or not centre then return false end

	cover.FilterDescendantsInstances = { key, surface.Part }

	local list, perimeter, partial = nodes(points, centre, surface, from, (reach + settings.Slack) ^ 2)
	local kept = keep(list, exact)
	local parent = host(surface)

	if #kept < 2 or not parent then
		return if partial then nil else false
	end

	local gap = if exact then math.huge else settings.MaxGap
	local laps = math.max(math.floor(perimeter / math.max(settings.Wave, 0.5) + 0.5), 1)
	local ring: Types.Ring = {
		Key = key,
		Surface = surface,
		Box = { key.CFrame, key.Size },
		Partial = partial,
		From = from,
		Attachments = {},
		Beams = {},
		Widths = {},
		Phases = {},
		Edges = {},
		Across = {},
		Live = {},
		Phase = (centre.X * 0.37 + centre.Z * 0.61) % (math.pi * 2),
	}

	local tilt = math.rad(settings.Tilt)

	for slot, index in kept do
		local node = list[index]
		local out = node.Out :: Vector3
		local across = out * math.cos(tilt) - Vector3.yAxis * math.sin(tilt)
		local raised = (node.At :: Vector3) + Vector3.yAxis * ((node.Width :: number) / 2 * math.sin(tilt))
		local taken = attachment()

		taken.Parent = parent
		taken.WorldCFrame = CFrame.fromMatrix(raised, Vector3.yAxis:Cross(out), across)

		ring.Attachments[slot] = taken
		ring.Widths[slot] = node.Width :: number
		ring.Edges[slot] = raised + across * ((node.Width :: number) / 2) - parent.Position
		ring.Across[slot] = across
		ring.Live[slot] = node.Width :: number
		ring.Phases[slot] = node.Arc / math.max(perimeter, 1e-3) * math.pi * 2 * laps
	end

	for slot, index in kept do
		local nextSlot = slot % #kept + 1
		local nextIndex = kept[nextSlot]
		local joined = nextSlot ~= slot and (nextSlot > slot or #kept > 2)
		local walk = index % #list + 1

		while joined and walk ~= nextIndex do
			joined = list[walk].Ok
			walk = walk % #list + 1
		end

		local close = joined and ((list[index].At :: Vector3) - (list[nextIndex].At :: Vector3)).Magnitude <= gap

		if close and Ring.Beams < limit then
			local piece = beam()

			piece.Attachment0 = ring.Attachments[slot]
			piece.Attachment1 = ring.Attachments[nextSlot]
			piece.Width0 = ring.Widths[slot]
			piece.Width1 = ring.Widths[nextSlot]
			piece.Parent = ring.Attachments[slot]

			table.insert(ring.Beams, { Beam = piece, From = slot, To = nextSlot })
			Ring.Beams += 1
		end
	end

	if #ring.Beams == 0 then
		Ring.Release(ring)
		return if partial then nil else false
	end

	return ring
end

return Ring
