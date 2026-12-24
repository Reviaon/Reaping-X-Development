local AssetService = game:GetService("AssetService")

local Config = require("./Config")
local Types = require("./Types")

local Sheet = {}

local GRAIN = 8

local CORNERS = { Vector2.new(-1, -1), Vector2.new(1, -1), Vector2.new(1, 1), Vector2.new(-1, 1) }

local function perStrip(): number
	return Config.Mesh.Stations * 4
end

local function perLimb(): number
	return Config.Mesh.Rows * Config.Mesh.Patches * perStrip()
end

local function seat(index: number): Vector3
	local side = 32
	local at = index - 1

	return Vector3.new(at % side - side / 2, at // side % side - side / 2, at // (side * side) + 1) / GRAIN
end

local function key(position: Vector3): Vector3
	return Vector3.new(math.round(position.X * GRAIN), math.round(position.Y * GRAIN), math.round(position.Z * GRAIN))
end

local function build(count: number): (EditableMesh, { number })
	local mesh = assert(AssetService:CreateEditableMesh(), "EditableMesh memory budget exhausted")
	local vertices, normals, colors = table.create(count), table.create(count), table.create(count)

	for index = 1, count do
		vertices[index] = mesh:AddVertex(seat(index))
		normals[index] = mesh:AddNormal(Vector3.yAxis)
		colors[index] = mesh:AddColor(Color3.new(1, 1, 1), 1)
	end

	local function triangle(a: number, b: number, c: number)
		local face = mesh:AddTriangle(vertices[a], vertices[b], vertices[c])
		mesh:SetFaceNormals(face, { normals[a], normals[b], normals[c] })
		mesh:SetFaceColors(face, { colors[a], colors[b], colors[c] })
	end

	local stations = Config.Mesh.Stations

	for first = 0, count - 1, stations * 4 do
		for station = 0, stations - 2 do
			local near, far = first + station * 4, first + station * 4 + 4

			for corner = 1, 4 do
				local other = corner % 4 + 1
				triangle(near + corner, far + corner, near + other)
				triangle(near + other, far + corner, far + other)
			end
		end
	end

	local half = Config.Bounds / 2

	for _, side in { 1, -1 } do
		mesh:AddTriangle(
			mesh:AddVertex(half * side),
			mesh:AddVertex(half * side * Vector3.new(1, 0.99, 1)),
			mesh:AddVertex(half * side * Vector3.new(1, 0.98, 1))
		)
	end

	return mesh, vertices
end

local function fix(mesh: EditableMesh, count: number): (EditableMesh, { Types.Patch })
	local result, content = AssetService:CreateDataModelContentAsync(Content.fromObject(mesh))
	assert(result == (Enum :: any).CreateContentResult.Success, `smear could not be baked: {result}`)

	local fixed = AssetService:CreateEditableMeshAsync(content, { FixedSize = true })
	local each = perLimb()
	local patches: { Types.Patch } = {}
	local index: { [Vector3]: number } = {}
	local found = 0

	for at = 1, count do
		index[key(seat(at))] = at
	end

	for limb = 1, #Config.Limbs do
		patches[limb] = {
			Vertices = table.create(each),
			NormalIds = table.create(each),
			ColorIds = table.create(each),
			Positions = table.create(each, Vector3.zero),
			Normals = table.create(each, Vector3.yAxis),
			Colors = table.create(each, Color3.new(1, 1, 1)),
			Moved = true,
		}
	end

	for _, face in fixed:GetFaces() do
		local normals, colors = fixed:GetFaceNormals(face), fixed:GetFaceColors(face)

		for corner, vertex in fixed:GetFaceVertices(face) do
			local seated = index[key(fixed:GetPosition(vertex))]
			if not seated then continue end

			local patch, at = patches[(seated - 1) // each + 1], (seated - 1) % each + 1
			if patch.Vertices[at] then continue end

			patch.Vertices[at] = vertex
			patch.NormalIds[at] = normals[corner]
			patch.ColorIds[at] = colors[corner]
			found += 1
		end
	end

	assert(found == count, `smear lost corners: {found} of {count}`)
	mesh:Destroy()

	return fixed, patches
end

function Sheet.new(parent: Instance): Types.Sheet
	local count = perLimb() * #Config.Limbs
	local mesh, patches = fix(build(count), count)
	local part = AssetService:CreateMeshPartAsync(Content.fromObject(mesh), { CollisionFidelity = Enum.CollisionFidelity.Box })

	part.Name = "Smear"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.DoubleSided = true
	part.Material = Config.Color.Material
	part.Color = Color3.new(1, 1, 1)
	part.Size = part.MeshSize

	local sheet: Types.Sheet = {
		Part = part,
		Mesh = mesh,
		Patches = patches,
		Owner = nil,
	}

	Sheet.Write(sheet)
	part.Parent = parent

	return sheet
end

function Sheet.Ring(patch: Types.Patch, strip: number, station: number, frame: CFrame, middle: Vector3, high: Vector3, broad: Vector3, facing: Vector3?)
	local first = (strip - 1) * perStrip() + (station - 1) * 4
	local shared = facing and frame:VectorToWorldSpace(facing)

	for corner, sides in CORNERS do
		local out = high * sides.X + broad * sides.Y

		patch.Positions[first + corner] = frame * (middle + out)
		patch.Normals[first + corner] = if shared then shared elseif out.Magnitude > 0 then frame:VectorToWorldSpace(out.Unit) else Vector3.yAxis
	end

	patch.Moved = true
end

function Sheet.Tone(patch: Types.Patch, strip: number, color: Color3)
	local first = (strip - 1) * perStrip()

	for corner = first + 1, first + perStrip() do
		patch.Colors[corner] = color
	end
end

function Sheet.Fold(patch: Types.Patch, strip: number)
	for corner = (strip - 1) * perStrip() + 1, #patch.Positions do
		patch.Positions[corner] = Vector3.zero
	end

	patch.Moved = true
end

function Sheet.Write(sheet: Types.Sheet)
	local mesh = sheet.Mesh :: any

	for _, patch in sheet.Patches do
		if not patch.Moved then continue end
		patch.Moved = false

		mesh:BatchSetValues(patch.Vertices, patch.Positions)
		mesh:BatchSetValues(patch.NormalIds, patch.Normals)
		mesh:BatchSetValues(patch.ColorIds, patch.Colors)
	end
end

return Sheet
