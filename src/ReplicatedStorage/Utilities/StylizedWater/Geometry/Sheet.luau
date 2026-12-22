local AssetService = game:GetService("AssetService")

local Types = require("../Types")

local Sheet = {}

local GRAIN = 64

local function place(position: Vector3): Vector3
	return Vector3.new(math.round(position.X * GRAIN), math.round(position.Y * GRAIN), math.round(position.Z * GRAIN))
end

function Sheet.Mesh(): EditableMesh
	return assert(AssetService:CreateEditableMesh(), "EditableMesh memory budget exhausted")
end

function Sheet.Sink(mesh: EditableMesh, height: number)
	mesh:AddTriangle(
		mesh:AddVertex(Vector3.new(0, height, 0)),
		mesh:AddVertex(Vector3.new(0, height, 0.01)),
		mesh:AddVertex(Vector3.new(0, height + 0.01, 0))
	)
end

function Sheet.Freeze(object: EditableMesh | EditableImage): Content
	local result, content = AssetService:CreateDataModelContentAsync(Content.fromObject(object))
	assert(result == (Enum :: any).CreateContentResult.Success, `water sheet could not be baked: {result}`)

	return content
end

function Sheet.Fix(mesh: EditableMesh, ids: Types.MeshIds): (EditableMesh, Types.MeshIds)
	local ok, fixed = pcall(function()
		return AssetService:CreateEditableMeshAsync(Sheet.Freeze(mesh), { FixedSize = true })
	end)
	if not ok or not fixed then return mesh, ids end

	local index: { [Vector3]: number } = {}
	local count = #ids.Vertices
	local made: Types.MeshIds = { Vertices = table.create(count), Normals = {}, UVs = {}, Colors = {} }
	local found = 0

	for at, vertex in ids.Vertices do
		index[place(mesh:GetPosition(vertex))] = at
	end

	for _, face in fixed:GetFaces() do
		local vertices, normals = fixed:GetFaceVertices(face), fixed:GetFaceNormals(face)
		local uvs, colors = fixed:GetFaceUVs(face), fixed:GetFaceColors(face)

		for corner, vertex in vertices do
			local at = index[place(fixed:GetPosition(vertex))]
			if not at or made.Vertices[at] then continue end

			made.Vertices[at] = vertex
			made.Normals[at] = normals[corner]
			made.UVs[at] = uvs[corner]
			made.Colors[at] = colors[corner]
			found += 1
		end
	end

	if found < count then
		fixed:Destroy()

		return mesh, ids
	end

	mesh:Destroy()

	return fixed, made
end

function Sheet.Dress(part: MeshPart, name: string)
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Transparency = 0.02
	part.Size = part.MeshSize
end

function Sheet.Live(mesh: EditableMesh, name: string): MeshPart
	local part = AssetService:CreateMeshPartAsync(Content.fromObject(mesh), { CollisionFidelity = Enum.CollisionFidelity.Box })
	Sheet.Dress(part, name)

	return part
end

function Sheet.Bake(mesh: EditableMesh, name: string): MeshPart
	local content = Sheet.Freeze(mesh)
	mesh:Destroy()

	local part = AssetService:CreateMeshPartAsync(content, { CollisionFidelity = Enum.CollisionFidelity.Box })
	Sheet.Dress(part, name)

	return part
end

return Sheet
