--!native
--[[@
	**Foam**: a white rim lapping where the water meets banks, rocks and posts.
	- **Follows the survey's outline**, cut into pieces of `Piece` points.
	- **Near pieces lap:** the closest `Slots` share one live mesh that rides the drawn waves, swelling and drawing back, each stretch a little after the last.
	- **The rest stand still:** they are baked once and cost no script; a piece's still copy hides while it is in the live mesh.
]]

local AssetService = game:GetService("AssetService")

local Artwork = require("../Caustics/Artwork")
local Outline = require("../Shore/Outline")
local Sheet = require("../Geometry/Sheet")
local Types = require("../Types")

local Foam = {}
Foam.__index = Foam

local TAU = 2 * math.pi
local EDGE = 0.95

local function picture(body: Types.LayerHost, settings: Types.FoamSettings): SurfaceAppearance
	local image = Artwork.Draw(body.Settings, "Foam", settings.TextureSize)
	local content = Sheet.Freeze(image)
	image:Destroy()

	local appearance = AssetService:CreateSurfaceAppearanceAsync({ ColorMap = content })
	appearance.AlphaMode = Enum.AlphaMode.Transparency
	appearance.Color = settings.Color

	return appearance
end

local function cut(line: Types.ShoreLine, first: number, last: number, settings: Types.FoamSettings): Types.FoamPiece
	local points, count = line.Points, #line.Points
	local step = line.Length / (if line.Closed then count else count - 1)
	local repeats = math.max(1, math.round(line.Length / settings.Repeat)) / line.Length
	local spots: { Vector2 }, outs: { Vector2 }, us: { number } = {}, {}, {}
	local low, high = Vector2.one * math.huge, -Vector2.one * math.huge

	local function point(index: number): Vector2
		if line.Closed then return points[(index - 1) % count + 1] end

		return points[math.clamp(index, 1, count)]
	end

	for index = first, last do
		local at = point(index)
		local along = point(index + 1) - point(index - 1)

		table.insert(spots, at)
		table.insert(outs, if along.Magnitude > 1e-4 then Vector2.new(-along.Y, along.X).Unit else Vector2.xAxis)
		table.insert(us, (index - 1) * step * repeats)
		low, high = low:Min(at), high:Max(at)
	end

	local reach = Vector2.one * settings.Width

	return { Spots = spots, Outs = outs, Us = us, Low = low - reach, High = high + reach, Still = nil, Slot = nil }
end

local function weave(mesh: EditableMesh, strips: number, rows: number, vertices: { number }, uvs: { number }, base: number)
	local normal = mesh:AddNormal(Vector3.yAxis)

	for strip = 0, strips - 1 do
		for row = 1, rows - 1 do
			local a = base + strip * rows + row
			local b, c, d = a + 1, a + rows, a + rows + 1

			for _, corners in { { a, b, c }, { b, d, c } } do
				local face = mesh:AddTriangle(vertices[corners[1]], vertices[corners[2]], vertices[corners[3]])
				mesh:SetFaceNormals(face, { normal, normal, normal })
				mesh:SetFaceUVs(face, { uvs[corners[1]], uvs[corners[2]], uvs[corners[3]] })
			end
		end
	end
end

local function still(body: Types.LayerHost, settings: Types.FoamSettings, piece: Types.FoamPiece): MeshPart
	local mesh = Sheet.Mesh()
	local centre = (piece.Low + piece.High) / 2
	local vertices: { number }, uvs: { number } = {}, {}
	local low, high = Vector2.one * math.huge, -Vector2.one * math.huge

	for index, spot in piece.Spots do
		for _, row in settings.Rows do
			local at = spot + piece.Outs[index] * row
			low, high = low:Min(at), high:Max(at)
		end
	end

	centre = (low + high) / 2

	for index, spot in piece.Spots do
		for _, row in settings.Rows do
			local at = spot + piece.Outs[index] * row - centre
			table.insert(vertices, mesh:AddVertex(Vector3.new(at.X, 0, at.Y)))
			table.insert(uvs, mesh:AddUV(Vector2.new(piece.Us[index], math.clamp(settings.Skip + row / settings.Width, 0, EDGE))))
		end
	end

	weave(mesh, #piece.Spots - 1, #settings.Rows, vertices, uvs, 0)

	local part = Sheet.Bake(mesh, "WaterFoam")
	part.CFrame = body.Surface.CFrame * CFrame.new(centre.X, settings.Lift, centre.Y)

	return part
end

local function lap(self, slot: number, t: number)
	local settings: Types.FoamSettings, body: Types.LayerHost = self.Settings, self.Body
	local piece: Types.FoamPiece | false = self.Slots[slot]
	local positions, coordinates = self.Positions, self.Coordinates
	local rows, widths = settings.Rows, settings.Width
	local outer, skip = rows[#rows], settings.Skip
	local beat = t % (settings.Period * 100) * TAU / settings.Period
	local drift = t * settings.Drift % 1
	local count = settings.Piece + 1
	local k = 0

	if not piece then
		for index = 1, count * #rows do
			positions[index], coordinates[index] = Vector3.zero, Vector2.zero
		end
	else
		local spots, outs, us = piece.Spots, piece.Outs, piece.Us

		for index = 1, count do
			local at = math.min(index, #spots)
			local spot, out, u = spots[at], outs[at], us[at]
			local x, z, ox, oz = spot.X, spot.Y, out.X, out.Y
			local near = body:HeightLocal(x + ox, z + oz)
			local far = body:HeightLocal(x + ox * outer, z + oz * outer)
			local swell = math.sin(beat + u * settings.Wave) * 0.65 + math.sin(beat * 0.61 - u * settings.Wave * 1.7) * 0.35
			local scale = (1 - settings.Swell * swell) / widths

			for _, row in rows do
				k += 1
				positions[k] = Vector3.new(x + ox * row, near + (far - near) * math.max(0, row / outer) + settings.Lift, z + oz * row)
				coordinates[k] = Vector2.new(u + drift, math.clamp(skip + row * scale, 0, EDGE))
			end
		end
	end

	local mesh = self.Mesh
	mesh:BatchSetValues(self.Ids[slot], positions)
	mesh:BatchSetValues(self.UVIds[slot], coordinates)
end

local function live(self)
	local settings: Types.FoamSettings, body: Types.LayerHost = self.Settings, self.Body
	local mesh = Sheet.Mesh()
	local rows, points = #settings.Rows, settings.Piece + 1
	local reach = Vector3.new(body.Surface.SizeX / 2, body.Field:MaxHeight() + 1, body.Surface.SizeZ / 2)

	self.Vertices, self.UVs = {}, {}

	for index = 1, settings.Slots * points * rows do
		table.insert(self.Vertices, mesh:AddVertex(Vector3.new(index % 64, 0, index // 64)))
		table.insert(self.UVs, mesh:AddUV(Vector2.zero))
	end

	for slot = 0, settings.Slots - 1 do
		weave(mesh, settings.Piece, rows, self.Vertices, self.UVs, slot * points * rows)
	end

	for _, corner in { -reach, reach } do
		mesh:AddTriangle(mesh:AddVertex(corner), mesh:AddVertex(corner * 0.999), mesh:AddVertex(corner * Vector3.new(1, 0.999, 0.999)))
	end

	local fixed, ids = Sheet.Fix(mesh, { Vertices = self.Vertices, Normals = {}, UVs = self.UVs, Colors = {} })

	self.Mesh, self.Vertices, self.UVs = fixed, ids.Vertices, ids.UVs
	self.Part = Sheet.Live(fixed, "WaterFoamLive")
	self.Part.CFrame = body.Surface.CFrame
	self.Slots = table.create(settings.Slots, false)
	self.Ids, self.UVIds = {}, {}

	for slot = 1, settings.Slots do
		local base = (slot - 1) * points * rows
		self.Ids[slot] = table.move(self.Vertices, base + 1, base + points * rows, 1, {})
		self.UVIds[slot] = table.move(self.UVs, base + 1, base + points * rows, 1, {})
		lap(self, slot, 0)
	end
end

function Foam.new(body: Types.LayerHost, settings: Types.FoamSettings): Types.Layer
	local self = setmetatable({}, Foam)

	self.Body = body
	self.Settings = settings
	self.Veil = 0
	self.Turn = 0
	self.Sorted = 0
	self.Pieces = {} :: { Types.FoamPiece }
	self.Positions, self.Coordinates = {}, {}
	self.Folder = Instance.new("Folder")
	self.Folder.Name = "Foam"

	local appearance = picture(body, settings)
	live(self)
	appearance:Clone().Parent = self.Part
	self.Part.Parent = self.Folder

	for _, line in Outline.Trace(body.Map :: Types.ShoreMap, settings.Spacing, settings.Least, settings.Rounding) do
		local last = if line.Closed then #line.Points + 1 else #line.Points

		for first = 1, last - 1, settings.Piece do
			local piece = cut(line, first, math.min(last, first + settings.Piece), settings)
			local part = still(body, settings, piece)

			piece.Still = part
			appearance:Clone().Parent = part
			part.Parent = self.Folder
			table.insert(self.Pieces, piece)

			if #self.Pieces % settings.PerFrame == 0 then
				task.wait()
			end
		end
	end

	appearance:Destroy()
	self.Folder.Parent = body.Folder

	return (self :: any) :: Types.Layer
end

local function assign(self, at: Vector2)
	local settings: Types.FoamSettings = self.Settings
	local near: { { Piece: Types.FoamPiece, Away: number } } = {}

	for _, piece in self.Pieces do
		local away = (at - at:Max(piece.Low):Min(piece.High)).Magnitude

		if away < settings.Near then
			table.insert(near, { Piece = piece, Away = away })
		end
	end

	table.sort(near, function(a, b)
		return a.Away < b.Away
	end)

	local kept: { [Types.FoamPiece]: boolean } = {}

	for index = 1, math.min(#near, settings.Slots) do
		kept[near[index].Piece] = true
	end

	for slot, piece in self.Slots do
		if piece and not kept[piece] then
			piece.Slot = nil
			self.Slots[slot] = false
			self.Moved[slot] = true
		end
	end

	for piece in kept do
		if piece.Slot then continue end

		local slot = table.find(self.Slots, false)
		if not slot then break end

		piece.Slot = slot
		self.Slots[slot] = piece
		self.Moved[slot] = true
	end
end

function Foam:Update(t: number, focus: Vector3, delta: number)
	local settings: Types.FoamSettings = self.Settings
	if self.Veil >= 1 then return end

	self.Sorted -= delta

	if self.Sorted <= 0 then
		local at = self.Body.Surface.CFrame:PointToObjectSpace(focus)

		self.Sorted = settings.Sort
		self.Moved = {}
		assign(self, Vector2.new(at.X, at.Z))

		for slot in self.Moved do
			lap(self, slot, t)
		end

		for _, piece in self.Pieces do
			piece.Still.LocalTransparencyModifier = if piece.Slot then 1 else self.Veil
		end
	end

	self.Turn = math.min(self.Turn + settings.Slots * settings.Rate * delta, settings.Slots)

	while self.Turn >= 1 do
		self.Turn -= 1
		self.Next = (self.Next or 0) % settings.Slots + 1

		if self.Slots[self.Next] then
			lap(self, self.Next, t)
		end
	end
end

function Foam:SetVeil(veil: number)
	self.Veil = veil
	self.Part.LocalTransparencyModifier = veil

	for _, piece in self.Pieces do
		piece.Still.LocalTransparencyModifier = if piece.Slot then 1 else veil
	end
end

function Foam:Destroy()
	self.Folder:Destroy()
	self.Mesh:Destroy()
end

return Foam
