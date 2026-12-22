--!native
--[[@
	**Bed**: light wandering over the lake's floor, seen through clear water and by divers.
	- **One patch** round the camera, laid on the surveyed floor and faded at its rim; it stays off banks and anything steeper than `Steep`.
	- **Drawn before the water over it** (`Sink`), so the depth sheets tint it.
	- **By daylight only:** it follows the sun's height.
]]

local AssetService = game:GetService("AssetService")
local Lighting = game:GetService("Lighting")

local Artwork = require("../Caustics/Artwork")
local Sheet = require("../Geometry/Sheet")
local Types = require("../Types")

local Bed = {}
Bed.__index = Bed

function Bed.new(body: Types.LayerHost, settings: Types.BedSettings): Types.Layer
	local self = setmetatable({}, Bed)
	local image = Artwork.Draw(body.Settings, "Bed", settings.TextureSize)
	local content = Sheet.Freeze(image)
	image:Destroy()

	local appearance = AssetService:CreateSurfaceAppearanceAsync({ ColorMap = content })
	appearance.AlphaMode = Enum.AlphaMode.Transparency
	appearance.Color = settings.Color

	local mesh = Sheet.Mesh()
	local quads = settings.Quads
	local half = quads * settings.Step / 2
	local normal = mesh:AddNormal(Vector3.yAxis)

	self.Body, self.Settings = body, settings
	self.Veil = 0
	self.Xs, self.Zs, self.Rims = {}, {}, {}
	self.Vertices, self.UVs, self.Colors = {}, {}, {}
	self.Positions, self.Coordinates, self.Opacities = {}, {}, {}

	for j = 0, quads do
		for i = 0, quads do
			local x, z = i * settings.Step - half, j * settings.Step - half
			local rim = math.clamp((1 - math.sqrt(x * x + z * z) / half) * 2, 0, 1)

			table.insert(self.Xs, x)
			table.insert(self.Zs, z)
			table.insert(self.Rims, rim * rim * (3 - 2 * rim))
			table.insert(self.Vertices, mesh:AddVertex(Vector3.new(x, settings.Sink, z)))
			table.insert(self.UVs, mesh:AddUV(Vector2.zero))
			table.insert(self.Colors, mesh:AddColor(Color3.new(1, 1, 1), 0))
		end
	end

	for j = 0, quads - 1 do
		for i = 0, quads - 1 do
			local a = j * (quads + 1) + i + 1
			local b, c, d = a + 1, a + quads + 1, a + quads + 2

			for _, corners in { { a, c, b }, { b, c, d } } do
				local face = mesh:AddTriangle(self.Vertices[corners[1]], self.Vertices[corners[2]], self.Vertices[corners[3]])
				mesh:SetFaceNormals(face, { normal, normal, normal })
				mesh:SetFaceUVs(face, { self.UVs[corners[1]], self.UVs[corners[2]], self.UVs[corners[3]] })
				mesh:SetFaceColors(face, { self.Colors[corners[1]], self.Colors[corners[2]], self.Colors[corners[3]] })
			end
		end
	end

	Sheet.Sink(mesh, -settings.Sink)
	Sheet.Sink(mesh, settings.Sink)

	local fixed, ids = Sheet.Fix(mesh, { Vertices = self.Vertices, Normals = {}, UVs = self.UVs, Colors = self.Colors })

	self.Mesh, self.Vertices, self.UVs, self.Colors = fixed, ids.Vertices, ids.UVs, ids.Colors
	self.Part = Sheet.Live(fixed, "WaterBedLight")
	appearance.Parent = self.Part
	self.Part.Parent = body.Folder

	return (self :: any) :: Types.Layer
end

local function settle(self, cx: number, cz: number)
	local settings: Types.BedSettings = self.Settings
	local body: Types.LayerHost = self.Body
	local map = body.Map :: Types.ShoreMap
	local x, z = cx * settings.Step, cz * settings.Step
	local reach = settings.Step

	for index, dx in self.Xs do
		local px, pz = x + dx, z + self.Zs[index]
		local depth = map:Depth(px, pz)
		local east, west = map:Depth(px + reach, pz), map:Depth(px - reach, pz)
		local south, north = map:Depth(px, pz + reach), map:Depth(px, pz - reach)
		local deepest = math.max(depth, east, west, south, north)
		local lit = deepest - math.min(depth, east, west, south, north) < settings.Steep
		local inside = math.abs(px) < body.Surface.SizeX / 2 and math.abs(pz) < body.Surface.SizeZ / 2

		self.Positions[index] = Vector3.new(dx, settings.Sink + settings.Lift - (if lit then depth else deepest), self.Zs[index])
		self.Opacities[index] = if inside and lit then self.Rims[index] else 0
	end

	self.Mesh:BatchSetValues(self.Vertices, self.Positions)
	self.Mesh:BatchSetValues(self.Colors, self.Opacities)
	self.Part.CFrame = body.Surface.CFrame * CFrame.new(x, -settings.Sink, z)
end

function Bed:Update(t: number, focus: Vector3)
	local settings: Types.BedSettings = self.Settings
	local body: Types.LayerHost = self.Body
	local sun = math.clamp(Lighting:GetSunDirection().Y / settings.FullSun, 0, 1)
	local at = body.Surface.CFrame:PointToObjectSpace(focus)
	local near = math.clamp(2 - at.Y / settings.Height, 0, 1)
	local shown = sun * near * settings.Opacity * (1 - self.Veil)

	self.Part.LocalTransparencyModifier = 1 - shown
	if shown <= 0 then return end

	local camera = workspace.CurrentCamera
	local look = body.Surface.CFrame:VectorToObjectSpace(camera.CFrame.LookVector)
	local flat = Vector2.new(look.X, look.Z) * settings.Ahead
	local cx, cz = math.round((at.X + flat.X) / settings.Step), math.round((at.Z + flat.Y) / settings.Step)

	if cx ~= self.CellX or cz ~= self.CellZ then
		self.CellX, self.CellZ = cx, cz
		settle(self, cx, cz)
	end

	local scale = 1 / settings.Repeat
	local originX, originZ = cx * settings.Step, cz * settings.Step
	local flow = t * settings.Speed * scale % 5
	local wobble = settings.Wobble
	local a, b = t * 0.9 % (2 * math.pi), t * 0.75 % (2 * math.pi)

	for index, dx in self.Xs do
		local u, v = (originX + dx) * scale, (originZ + self.Zs[index]) * scale

		self.Coordinates[index] = Vector2.new(
			u + flow + math.sin(a + v * 9 + u * 4) * wobble,
			v + flow * 0.4 + math.cos(b + u * 8 - v * 3) * wobble
		)
	end

	self.Mesh:BatchSetValues(self.UVs, self.Coordinates)
end

function Bed:SetVeil(veil: number)
	self.Veil = veil
end

function Bed:Destroy()
	self.Part:Destroy()
	self.Mesh:Destroy()
end

return Bed
