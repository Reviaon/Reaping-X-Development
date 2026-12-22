--[[@
	**Depths**: tinted sheets under a clear surface, so the water darkens with depth and with distance from its banks.
	- **Each entry** of `Sheets` is one flat sheet `Depth` studs down: `Near` colour and opacity where something stands in the water, easing to `Deep` over `Fall` studs, or sooner where the bed is shallower than `Full`.
	- **Sorted under the surface:** each piece's bounds reach far down (`SinkShare`), because Roblox draws see-through parts far to near by centre.
	- **Never moves:** the sheets are baked once, so they cost drawing and no script.
	- **Hidden while the camera is under them**, where the underwater view takes over.
]]

local Sheet = require("../Geometry/Sheet")
local Types = require("../Types")

local Depths = {}
Depths.__index = Depths

local function build(body: Types.LayerHost, sheet: Types.DepthSheet, settings: Types.DepthSettings, fromX: number, fromZ: number, spanX: number, spanZ: number): MeshPart
	local map = body.Map :: Types.ShoreMap
	local mesh = Sheet.Mesh()
	local quadsX, quadsZ = math.max(1, math.round(spanX / settings.Step)), math.max(1, math.round(spanZ / settings.Step))
	local normal = mesh:AddNormal(Vector3.yAxis)
	local raise = (body.Settings.DetailSink * settings.SinkShare + sheet.Depth * 4) / 2
	local vertices: { number }, colors: { number } = {}, {}

	for j = 0, quadsZ do
		for i = 0, quadsX do
			local x, z = fromX + spanX * i / quadsX, fromZ + spanZ * j / quadsZ
			local open = math.clamp(map:Distance(x, z) / sheet.Fall, 0, 1)
			local deep = math.clamp((map:Depth(x, z) - sheet.Depth) / sheet.Full, 0, 1)
			local share = math.min(1 - (1 - open) ^ 2, deep)

			table.insert(vertices, mesh:AddVertex(Vector3.new(x - fromX - spanX / 2, raise, z - fromZ - spanZ / 2)))
			table.insert(colors, mesh:AddColor(sheet.Near:Lerp(sheet.Deep, share), math.lerp(sheet.NearOpacity, sheet.DeepOpacity, share)))
		end
	end

	for j = 0, quadsZ - 1 do
		for i = 0, quadsX - 1 do
			local a = j * (quadsX + 1) + i + 1
			local b, c, d = a + 1, a + quadsX + 1, a + quadsX + 2

			for _, corners in { { a, c, b }, { b, c, d } } do
				local face = mesh:AddTriangle(vertices[corners[1]], vertices[corners[2]], vertices[corners[3]])
				mesh:SetFaceNormals(face, { normal, normal, normal })
				mesh:SetFaceColors(face, { colors[corners[1]], colors[corners[2]], colors[corners[3]] })
			end
		end
	end

	Sheet.Sink(mesh, -raise)

	local part = Sheet.Bake(mesh, "WaterDepth")
	part.CFrame = body.Surface.CFrame * CFrame.new(fromX + spanX / 2, -sheet.Depth - raise, fromZ + spanZ / 2)

	return part
end

function Depths.new(body: Types.LayerHost, settings: Types.DepthSettings): Types.Layer
	local self = setmetatable({}, Depths)
	local surface = body.Surface

	self.Body = body
	self.Fade = settings.Fade
	self.Shown = 1
	self.Veil = 0
	self.Top = math.huge
	self.Folder = Instance.new("Folder")
	self.Folder.Name = "Depths"

	local countX, countZ = math.max(1, math.round(surface.SizeX / settings.Tile)), math.max(1, math.round(surface.SizeZ / settings.Tile))
	local spanX, spanZ = surface.SizeX / countX, surface.SizeZ / countZ

	for _, sheet in settings.Sheets do
		self.Top = math.min(self.Top, sheet.Depth)

		for z = 0, countZ - 1 do
			for x = 0, countX - 1 do
				build(body, sheet, settings, x * spanX - surface.SizeX / 2, z * spanZ - surface.SizeZ / 2, spanX, spanZ).Parent = self.Folder
				task.wait()
			end
		end
	end

	self.Folder.Parent = body.Folder

	return (self :: any) :: Types.Layer
end

function Depths:Update(_: number, focus: Vector3, delta: number)
	local below = self.Body.Surface.CFrame:PointToObjectSpace(focus).Y < 0 and self.Body:Over(focus)
	local goal = if below then 0 else 1
	local shown = if goal > self.Shown then math.min(goal, self.Shown + delta / self.Fade) else math.max(goal, self.Shown - delta / self.Fade)
	local clear = 1 - shown * (1 - self.Veil)

	self.Shown = shown

	if self.Clear == clear then return end
	self.Clear = clear

	for _, part in self.Folder:GetChildren() do
		part.LocalTransparencyModifier = clear
	end
end

function Depths:SetVeil(veil: number)
	self.Veil = veil
end

function Depths:Destroy()
	self.Folder:Destroy()
end

return Depths
