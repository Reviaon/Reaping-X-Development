--!native
local AssetService = game:GetService("AssetService")

local Sheet = require("./Sheet")
local Types = require("../Types")

local SurfaceChunk = {}
SurfaceChunk.__index = SurfaceChunk

local function addTriangle(mesh: EditableMesh, vertices: { number }, normals: { number }, uvs: { number }, colors: { number }?, a: number, b: number, c: number)
	local face = mesh:AddTriangle(vertices[a], vertices[b], vertices[c])
	mesh:SetFaceNormals(face, { normals[a], normals[b], normals[c] })
	mesh:SetFaceUVs(face, { uvs[a], uvs[b], uvs[c] })
	if colors then
		mesh:SetFaceColors(face, { colors[a], colors[b], colors[c] })
	end
end

local function addBoundsMarker(mesh: EditableMesh, x: number, z: number, height: number)
	mesh:AddTriangle(
		mesh:AddVertex(Vector3.new(x, -height, z)),
		mesh:AddVertex(Vector3.new(x, 0, z)),
		mesh:AddVertex(Vector3.new(x, height, z))
	)
end

function SurfaceChunk.new(spec: Types.ChunkSpec): Types.Chunk
	local quadsX, quadsZ = spec.QuadsX, spec.QuadsZ
	local stepX, stepZ = spec.SizeX / quadsX, spec.SizeZ / quadsZ
	local halfX, halfZ = spec.SizeX / 2, spec.SizeZ / 2
	local centerX, centerZ = spec.OriginX + halfX, spec.OriginZ + halfZ
	local radii = spec.Radii
	local mesh = assert(AssetService:CreateEditableMesh(), "EditableMesh memory budget exhausted")

	local count = (quadsX + 1) * (quadsZ + 1)
	local height = spec.Field:MaxHeight() + 0.5
	local sink = spec.Sink or 0
	local raise = if sink > height then (sink - height) / 2 else 0
	local vertexIds, normalIds, uvIds = table.create(count), table.create(count), table.create(count)
	local localX, localZ = table.create(count), table.create(count)
	local fieldX, fieldZ = table.create(count), table.create(count)
	local shaded = spec.Settings.ShadeStrength > 0 and (spec.Feather or not (spec.Settings.Infinite or spec.Settings.Tiled))
	local colors = if spec.Feather or shaded then table.create(count) else nil
	local boundX, boundZ = halfX, halfZ
	for j = 0, quadsZ do
		for i = 0, quadsX do
			local x, z = i * stepX - halfX, j * stepZ - halfZ
			local fx, fz = spec.OriginX + i * stepX, spec.OriginZ + j * stepZ
			if radii then
				local u, v = fx / radii.X, fz / radii.Y
				fx, fz = fx * math.sqrt(1 - 0.5 * v * v), fz * math.sqrt(1 - 0.5 * u * u)
				x, z = fx - centerX, fz - centerZ
				boundX = math.max(boundX, math.abs(x))
				boundZ = math.max(boundZ, math.abs(z))
			end
			table.insert(localX, x)
			table.insert(localZ, z)
			table.insert(fieldX, fx)
			table.insert(fieldZ, fz)
			table.insert(vertexIds, mesh:AddVertex(Vector3.new(x, raise, z)))
			table.insert(normalIds, mesh:AddNormal(Vector3.yAxis))
			table.insert(uvIds, mesh:AddUV(Vector2.zero))
			if colors then
				local radius = math.sqrt((x / halfX)^2 + (z / halfZ)^2)
				local q = if spec.Feather then math.clamp((1 - radius) / 0.5, 0, 1) else 1
				table.insert(colors, mesh:AddColor(Color3.new(1, 1, 1), q * q * (3 - 2 * q)))
			end
		end
	end

	local row = quadsX + 1
	for j = 0, quadsZ - 1 do
		for i = 0, quadsX - 1 do
			local a = j * row + i + 1
			local b, c, d = a + 1, a + row, a + row + 1
			addTriangle(mesh, vertexIds, normalIds, uvIds, colors, a, c, b)
			addTriangle(mesh, vertexIds, normalIds, uvIds, colors, b, c, d)
			if spec.Settings.Ceiling and not spec.Feather then
				addTriangle(mesh, vertexIds, normalIds, uvIds, colors, a, b, c)
				addTriangle(mesh, vertexIds, normalIds, uvIds, colors, b, d, c)
			end
		end
	end

	addBoundsMarker(mesh, -boundX, -boundZ, height + raise)
	addBoundsMarker(mesh, boundX, boundZ, height + raise)

	if spec.Settings.Clear then
		local fixed, ids = Sheet.Fix(mesh, { Vertices = vertexIds, Normals = normalIds, UVs = uvIds, Colors = colors or {} })
		mesh, vertexIds, normalIds, uvIds = fixed, ids.Vertices, ids.Normals, ids.UVs
		colors = if colors then ids.Colors else nil
	end

	local part = AssetService:CreateMeshPartAsync(Content.fromObject(mesh), {
		CollisionFidelity = Enum.CollisionFidelity.Box,
	})
	local settings = spec.Settings
	part.Name = "WaterChunk"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = (Enum.Material :: any)[settings.Material] or Enum.Material.SmoothPlastic
	part.Reflectance = settings.Reflectance
	part.Transparency = if settings.Clear then math.max(settings.Transparency, 0.02) else settings.Transparency
	part.Size = part.MeshSize

	local self = setmetatable({}, SurfaceChunk)
	self.Part = part
	self.Mesh = mesh
	self.Field = spec.Field
	self.Round = radii ~= nil
	self.CenterX, self.CenterZ = centerX, centerZ
	self.Raise = raise
	self.Drop = -raise
	self.OriginX, self.OriginZ = spec.OriginX, spec.OriginZ
	self.QuadsX, self.QuadsZ = quadsX, quadsZ
	self.StepX, self.StepZ = stepX, stepZ
	self.NormalStrength = settings.NormalStrength
	self.VertexIds, self.NormalIds, self.UVIds = vertexIds, normalIds, uvIds
	self.ColorIds = colors
	self.Colors = if shaded then table.create(count) else nil
	self.LocalX, self.LocalZ = localX, localZ
	self.FieldX, self.FieldZ = fieldX, fieldZ
	self.Heights = table.create((quadsX + 3) * (quadsZ + 3), 0)
	self.Envelopes = table.create((quadsX + 3) * (quadsZ + 3), 1)
	local field = spec.Field
	local period = field.Period
	local repeats = field.CausticRepeats
	self.GridU, self.GridV = table.create(quadsX + 3), table.create(quadsZ + 3)
	for i = -1, quadsX + 1 do
		table.insert(self.GridU, (spec.OriginX + i * stepX) / period)
	end
	self.RowSin, self.RowCos = table.create(quadsZ + 3), table.create(quadsZ + 3)
	self.CrossRowSin, self.CrossRowCos = table.create(quadsZ + 3), table.create(quadsZ + 3)
	for j = -1, quadsZ + 1 do
		local v = (spec.OriginZ + j * stepZ) / period
		table.insert(self.GridV, v)
		table.insert(self.RowSin, math.sin(field.CrestKZ * v))
		table.insert(self.RowCos, math.cos(field.CrestKZ * v))
		table.insert(self.CrossRowSin, math.sin(field.CrossKZ * v))
		table.insert(self.CrossRowCos, math.cos(field.CrossKZ * v))
	end
	self.ColSin, self.ColCos = table.create(quadsX + 3, 0), table.create(quadsX + 3, 0)
	self.CrossColSin, self.CrossColCos = table.create(quadsX + 3, 0), table.create(quadsX + 3, 0)
	self.ShapeVersion, self.SurfaceVersion = 0, 0
	self.FieldU, self.FieldV = table.create(count), table.create(count)
	self.BaseU, self.BaseV = table.create(count), table.create(count)
	for index = 1, count do
		local u, v = fieldX[index] / period, fieldZ[index] / period
		self.FieldU[index], self.FieldV[index] = u, v
		self.BaseU[index], self.BaseV[index] = u * repeats, v * repeats
	end
	self.WarpU, self.WarpV = table.create(count, 0), table.create(count, 0)
	self.Positions = table.create(count)
	self.Normals = table.create(count)
	self.UVs = table.create(count)
	return (self :: any) :: Types.Chunk
end

local function sample(noise: buffer, size: number, u: number, v: number): number
	local fx = (u % 1) * size
	local fy = (v % 1) * size
	local x0 = fx // 1
	local y0 = fy // 1
	local tx = fx - x0
	local ty = fy - y0
	local x1 = if x0 + 1 >= size then 0 else x0 + 1
	local row0 = y0 * size
	local row1 = if y0 + 1 >= size then 0 else row0 + size
	local a = buffer.readf32(noise, (row0 + x0) * 4)
	local b = buffer.readf32(noise, (row0 + x1) * 4)
	local c = buffer.readf32(noise, (row1 + x0) * 4)
	local d = buffer.readf32(noise, (row1 + x1) * 4)
	local top = a + (b - a) * tx
	return top + (c + (d - c) * tx - top) * ty
end

function SurfaceChunk:FillHeights(t: number)
	local field = self.Field
	local noise, size = field.Noise, field.NoiseSize
	local s = t * field.SwellSpeed
	local au, av = field.SwellX * s, field.SwellZ * s
	local d = s * 1.35
	local bu, bv = field.DetailX * d + 0.37, field.DetailZ * d + 0.11
	local amp, detailAmp = field.Height, field.Height * field.Detail
	local crest = field.Crest > 0
	local phase, crossPhase = field:Phases(t)
	local envelopeTick = (t * 10) // 1
	local refresh = self.EnvelopeTick ~= envelopeTick
	self.EnvelopeTick = envelopeTick
	local envelopes = self.Envelopes
	local g = envelopeTick / 10 * field.GroupSpeed
	local gu, gv = 0.23 - field.SwellZ * g, 0.61 - field.SwellX * g
	local variation, cross = field.Variation, field.Cross
	local scale = 128 / (1 + cross)
	local curve = field.CrestCurve
	local gridU, gridV = self.GridU, self.GridV
	local rowSin, rowCos, crossRowSin, crossRowCos = self.RowSin, self.RowCos, self.CrossRowSin, self.CrossRowCos
	local colSin, colCos, crossColSin, crossColCos = self.ColSin, self.ColCos, self.CrossColSin, self.CrossColCos
	local cols = #gridU
	if crest then
		local kx, crossKX = field.CrestKX, field.CrossKX
		for i = 1, cols do
			local u = gridU[i]
			local a, b = kx * u - phase, crossKX * u - crossPhase
			colSin[i], colCos[i] = math.sin(a), math.cos(a)
			crossColSin[i], crossColCos[i] = math.sin(b), math.cos(b)
		end
	end
	local heights = self.Heights
	local k = 0
	for j = 1, #gridV do
		local v = gridV[j]
		local va, vb, vg = v + av, 2 * v + bv, v + gu
		local sj, cj, sx, cx = rowSin[j], rowCos[j], crossRowSin[j], crossRowCos[j]
		for i = 1, cols do
			local u = gridU[i]
			k += 1
			local h = sample(noise, size, u + au, va) * amp + sample(noise, size, 2 * u + bu, vb) * detailAmp
			if crest then
				local x = (colSin[i] * cj + colCos[i] * sj + cross * (crossColSin[i] * cx + crossColCos[i] * sx)) * scale + 128
				local at = x // 1
				local low = curve[at + 1]
				local envelope = envelopes[k]
				if refresh then
					envelope = 1 + variation * sample(noise, size, vg, u + gv)
					if envelope < 0.1 then
						envelope = 0.1
					elseif envelope > 2 then
						envelope = 2
					end
					envelopes[k] = envelope
				end
				h += (low + (curve[at + 2] - low) * (x - at)) * envelope
			end
			heights[k] = h
		end
	end
end

function SurfaceChunk:Warp(t: number)
	local field = self.Field
	local tick = (t * field.WarpRate) // 1
	if self.WarpTick == tick then
		return
	end
	self.WarpTick = tick
	local noise, size = field.Noise, field.NoiseSize
	local s = (tick / field.WarpRate * field.WarpSpeed) % 1
	local k, amount = field.WarpScale, field.Warp
	local fieldU, fieldV, warpU, warpV = self.FieldU, self.FieldV, self.WarpU, self.WarpV
	for index = 1, #fieldU do
		local u, v = fieldU[index] * k, fieldV[index] * k
		warpU[index] = sample(noise, size, u + s + 0.31, v + 0.57) * amount
		warpV[index] = sample(noise, size, u + 0.73, v - s + 0.19) * amount
	end
end

function SurfaceChunk:Update(t: number, part: string?)
	local field = self.Field
	local round = self.Round
	if part == "Heights" then
		if not round then
			self:FillHeights(t)
		end
		return
	end
	local shape = round or part ~= "Surface"
	local surface = round or part ~= "Shape"
	local quadsX, quadsZ = self.QuadsX, self.QuadsZ
	local stepX, stepZ = self.StepX, self.StepZ
	local stride = quadsX + 3
	local heights = self.Heights
	if part == nil and not round then
		self:FillHeights(t)
	end
	if surface then
		self:Warp(t)
	end

	local raise = self.Raise
	local positions, normals, uvs = self.Positions, self.Normals, self.UVs
	local localX, localZ, fieldX, fieldZ = self.LocalX, self.LocalZ, self.FieldX, self.FieldZ
	local baseU, baseV, warpU, warpV = self.BaseU, self.BaseV, self.WarpU, self.WarpV
	local slopeX = self.NormalStrength / (2 * stepX)
	local slopeZ = self.NormalStrength / (2 * stepZ)
	local flowU, flowV = field:FlowOffset(t)
	local k = 0
	for j = 0, quadsZ do
		local base = (j + 1) * stride + 2
		for i = 0, quadsX do
			k += 1
			if round then
				local x, z = fieldX[k], fieldZ[k]
				local height = field:HeightAt(x, z, t)
				local dx = (field:HeightAt(x + stepX, z, t) - height) * 2 * slopeX
				local dz = (field:HeightAt(x, z + stepZ, t) - height) * 2 * slopeZ
				local inverse = 1 / math.sqrt(dx * dx + 1 + dz * dz)
				positions[k] = Vector3.new(localX[k], height + raise, localZ[k])
				normals[k] = Vector3.new(-dx * inverse, inverse, -dz * inverse)
			else
				local c = base + i
				if shape then
					positions[k] = Vector3.new(localX[k], heights[c] + raise, localZ[k])
				end
				if surface then
					local dx = (heights[c + 1] - heights[c - 1]) * slopeX
					local dz = (heights[c + stride] - heights[c - stride]) * slopeZ
					local inverse = 1 / math.sqrt(dx * dx + 1 + dz * dz)
					normals[k] = Vector3.new(-dx * inverse, inverse, -dz * inverse)
				end
			end
			if surface then
				uvs[k] = Vector2.new(baseU[k] + warpU[k] + flowU, baseV[k] + warpV[k] + flowV)
			end
		end
	end

	local mesh = self.Mesh
	if shape then
		self.ShapeVersion += 1
		mesh:BatchSetValues(self.VertexIds, positions)
	end
	if surface then
		self.SurfaceVersion += 1
		local colors = self.Colors
		local shadeFrame = math.floor(t * 24)
		if colors and self.ShadeFrame ~= shadeFrame then
			local shadeTime = shadeFrame / 24
			for index = 1, k do
				colors[index] = field:ShadeAt(fieldX[index], fieldZ[index], shadeTime)
			end
			mesh:BatchSetValues(self.ColorIds, colors)
		end
		self.ShadeFrame = shadeFrame
		mesh:BatchSetValues(self.NormalIds, normals)
		mesh:BatchSetValues(self.UVIds, uvs)
	end
end

function SurfaceChunk:Follow(source, plane: CFrame, focus: Vector3)
	local relative = plane:PointToObjectSpace(focus)
	local cx = math.round(relative.X / self.StepX)
	local cz = math.round(relative.Z / self.StepZ)
	local moved = cx ~= self.CellX or cz ~= self.CellZ
	local shape = moved or self.ShapeSeen ~= source.ShapeVersion
	local surface = moved or self.SurfaceSeen ~= source.SurfaceVersion
	local colors = if moved or self.ShadeFrame ~= source.ShadeFrame then self.Colors else nil
	if not (shape or surface or colors) then
		return
	end
	self.ShapeSeen, self.SurfaceSeen, self.ShadeFrame = source.ShapeVersion, source.SurfaceVersion, source.ShadeFrame
	if moved then
		self.CellX, self.CellZ = cx, cz
		self.Part.CFrame = plane * CFrame.new(cx * self.StepX, 0.01 + self.Drop, cz * self.StepZ)
	end
	local size, repeats = source.QuadsX, source.Field.CausticRepeats
	local startX, startZ = cx - self.QuadsX / 2, cz - self.QuadsZ / 2
	local baseX, baseZ = startX // size, startZ // size
	local positions, normals, uvs = self.Positions, self.Normals, self.UVs
	local sourcePositions, sourceNormals, sourceUVs = source.Positions, source.Normals, source.UVs
	local localX, localZ = self.LocalX, self.LocalZ
	local raise = self.Raise - source.Raise
	local shadeTime = (self.ShadeFrame or 0) / 24
	local k = 0
	for j = 0, self.QuadsZ do
		local z = startZ + j
		local row = z % size * (size + 1) + 1
		local dv = (z // size - baseZ) * repeats
		for i = 0, self.QuadsX do
			k += 1
			local x = startX + i
			local index = row + x % size
			if shape then
				positions[k] = Vector3.new(localX[k], sourcePositions[index].Y + raise, localZ[k])
			end
			if surface then
				normals[k] = sourceNormals[index]
				uvs[k] = sourceUVs[index] + Vector2.new((x // size - baseX) * repeats, dv)
			end
			if colors then
				colors[k] = source.Field:ShadeAt(source.FieldX[index], source.FieldZ[index], shadeTime)
			end
		end
	end
	local mesh = self.Mesh
	if colors then
		mesh:BatchSetValues(self.ColorIds, colors)
	end
	if shape then
		mesh:BatchSetValues(self.VertexIds, positions)
	end
	if surface then
		mesh:BatchSetValues(self.NormalIds, normals)
		mesh:BatchSetValues(self.UVIds, uvs)
	end
end

function SurfaceChunk:Destroy()
	self.Part:Destroy()
	self.Mesh:Destroy()
end

return SurfaceChunk

