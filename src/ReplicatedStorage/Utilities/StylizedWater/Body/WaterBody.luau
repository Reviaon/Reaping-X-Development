local Assets = require("../Assets")
local Workspace = game:GetService("Workspace")

local Map = require("../Shore/Map")
local CausticTexture = require("../Caustics/CausticTexture")
local Surface = require("../Geometry/Surface")
local SurfaceChunk = require("../Geometry/SurfaceChunk")
local Types = require("../Types")
local WaveField = require("../Waves/WaveField")

local WaterBody = {}
WaterBody.__index = WaterBody

local function makeShade(part: MeshPart, settings: Types.Settings, shadeOnly: boolean): MeshPart
	local shade = if shadeOnly then part else part:Clone()
	shade.Name = "WaterShade"
	shade.Color = settings.SurfaceTint
	shade.Material = Enum.Material.SmoothPlastic
	shade.Reflectance = 0
	shade.Transparency = 1 - math.clamp(settings.ShadeStrength, 0, 0.98) * (1 - settings.Transparency)
	if not shadeOnly then
		shade.CFrame = part.CFrame + Vector3.new(0, 0.012, 0)
		shade.Parent = part
	end
	return shade
end

function WaterBody:Dress(part: MeshPart, texture: Content)
	local settings = self.Settings
	part.Color = if settings.TintMask then settings.DeepColor else settings.SurfaceTint
	if self.Appearance then
		self.Appearance:Clone().Parent = part
	else
		part.TextureContent = texture
	end
	part:SetAttribute("WaterBody", self.Owner:GetFullName())
end

function WaterBody:BuildFlat()
	local s, surface = self.Settings, self.Surface
	local part = Instance.new("Part")
	part.Name = "WaterPlane"
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Color = s.DeepColor
	part.Material = Enum.Material.SmoothPlastic
	part.Transparency = s.Transparency
	local plane = surface.CFrame * CFrame.new(0, -0.025, 0)
	if surface.Radius then
		part.Shape = Enum.PartType.Cylinder
		part.Size = Vector3.new(0.05, surface.SizeX, surface.SizeZ)
		part.CFrame = plane * CFrame.Angles(0, 0, math.pi / 2)
	else
		part.Size = Vector3.new(surface.SizeX, 0.05, surface.SizeZ)
		part.CFrame = plane
	end
	local tex = Instance.new("Texture")
	tex.Name = "Surface"
	tex.Face = if surface.Radius then Enum.NormalId.Right else Enum.NormalId.Top
	local uri = if s.CausticTexture == "" then Assets.Surface else s.CausticTexture
	tex.ColorMapContent = Content.fromUri(if s.TintMask then Assets.Mask else uri)
	tex.Color3 = if s.TintMask then s.LineColor else s.SurfaceTint
	tex.Transparency = s.Transparency
	tex.StudsPerTileU, tex.StudsPerTileV = s.CausticScale, s.CausticScale
	tex.Parent = part
	part.Parent = self.Folder
	self.FlatTexture = tex
end

function WaterBody.new(owner: BasePart, settings: Types.Settings): Types.WaterBody
	local self = setmetatable({}, WaterBody)
	self.Owner = owner
	self.Settings = settings
	self.Surface = Surface.FromPart(owner, settings.SurfaceOffset)
	self.Shared = settings.Infinite or settings.Tiled
	self.Map = if settings.Clear and settings.Tiled and not settings.Infinite then Map.Read(owner, self.Surface) else nil
	self.Layers = {} :: { Types.Layer }
	if not self.Map then
		settings.Clear, settings.Ceiling = false, false
		settings.GapOpacity, settings.LineOpacity = 1, 1
	end
	self.Plane = self.Surface.CFrame
	if settings.Tiled and not settings.Infinite then
		local surface = self.Surface
		local count = math.max(1, math.round(math.max(surface.SizeX, surface.SizeZ) / settings.TileSize))
		settings.TileSize = math.max(surface.SizeX, surface.SizeZ) / count
		self.CountX = math.max(1, math.ceil(surface.SizeX / settings.TileSize - 1e-3))
		self.CountZ = math.max(1, math.ceil(surface.SizeZ / settings.TileSize - 1e-3))
		self.Plane = surface.CFrame * CFrame.new(-self.CountX * settings.TileSize / 2, 0, -self.CountZ * settings.TileSize / 2)
	end
	self.Field = WaveField.new(settings)
	local planeOffset = self.Surface.CFrame:PointToObjectSpace(self.Plane.Position)
	self.PlaneX, self.PlaneZ = planeOffset.X, planeOffset.Z
	self.Level = self.Surface.CFrame.Position.Y
	self.Reach = self.Field:MaxHeight() + 2
	self.Chunks = {} :: { Types.Chunk }
	self.Tiles = {} :: { MeshPart }
	self.Folder = Instance.new("Folder")
	self.Folder.Name = `StylizedWater_{owner.Name}`
	self.OwnerTransparency = owner.Transparency
	self.Veil = 0

	if settings.FlatSurface then
		self:BuildFlat()
	else
		local ok, message = pcall(function()
			if CausticTexture.CanAnimate(settings) then
				if self.Shared and not settings.Clear and settings.CausticTexture == Assets.Surface and settings.Transparency == 0 then
					self.NearWeb = true
				else
					self.Motion = CausticTexture.Acquire(settings)
				end
			end
			local texture = if self.Motion then Content.fromObject(self.Motion.Image) else CausticTexture.Get(settings)
			self.Appearance = CausticTexture.Appearance(settings, texture)
			if self.Shared then
				self:BuildShared(texture)
				local cam = Workspace.CurrentCamera
				self:PlaceTiles(if cam then cam.CFrame.Position else owner.Position)
				self.Chunks[1]:Update(Workspace:GetServerTimeNow())
			else
				self:BuildFitted(texture)
			end
		end)
		if self.Appearance then
			self.Appearance:Destroy()
			self.Appearance = nil
		end
		if not ok then
			for _, chunk in self.Chunks do
				chunk:Destroy()
			end
			table.clear(self.Chunks)
			table.clear(self.Tiles)
			self.Folder:ClearAllChildren()
			CausticTexture.Release(self.Motion)
			self.Motion = nil
			local reason = tostring(message)
			if not (reason:find("EditableMesh") or reason:find("EditableImage") or reason:find("memory limit")) then
				self.Folder:Destroy()
				error(reason)
			end
			warn(`[StylizedWater] Using a flat surface for {owner.Name}: {reason}`)
			self.NearWeb = false
			self.Shared = false
			self:BuildFlat()
		end
	end

	return (self :: any) :: Types.WaterBody
end

function WaterBody:Mount()
	local owner = self.Owner
	local preview = owner:FindFirstChild("StylizedWaterPreview")
	if preview and preview:IsA("Texture") then
		self.Preview = preview
		self.PreviewTransparency = preview.Transparency
		preview.Transparency = 1
	end
	if self.Settings.HidePart then
		self.OwnerTransparency = owner.Transparency
		owner.Transparency = 1
	end
	self.Folder.Parent = Workspace
	self.Mounted = true
	if self.NearWeb or (self.Shared and self.Settings.ShadeStrength > 0 and not self.FlatTexture) then
		task.defer(WaterBody.BuildDetail, self)
	end
	if self.Map and not self.FlatTexture then
		task.spawn(WaterBody.BuildLayers, self)
	end
end

function WaterBody:BuildLayers()
	for name, settings in self.Settings.Layers do
		local module = script.Parent.Parent.Layers:FindFirstChild(name)
		if not module then
			warn(`[StylizedWater] {self.Owner:GetFullName()} asks for a layer named {name}, and there is none`)
			continue
		end
		task.spawn(function()
			local ok, layer = pcall((require(module) :: any).new, self, settings)
			if not ok then
				warn(`[StylizedWater] {name} left out for {self.Owner:GetFullName()}: {layer}`)
			elseif not self.Mounted then
				layer:Destroy()
			else
				layer:SetVeil(self.Veil)
				table.insert(self.Layers, layer)
			end
		end)
	end
end

function WaterBody:BuildDetail()
	if not self.Mounted then
		return
	end
	local s = self.Settings
	local motion = if self.NearWeb then CausticTexture.Acquire(s) else nil
	if (not motion and s.ShadeStrength <= 0) or not self.Mounted then
		CausticTexture.Release(motion)
		return
	end
	local detail, appearance, shade
	local ok, reason = pcall(function()
		local step = s.TileSize / s.Resolution
		local quads = 2 * math.clamp(math.ceil(44 / step), 4, 24)
		local width = quads * step
		detail = SurfaceChunk.new({
			Field = self.Field, Settings = s, OriginX = 0, OriginZ = 0,
			SizeX = width, SizeZ = width, QuadsX = quads, QuadsZ = quads, Feather = true, Sink = s.DetailSink,
		})
		local part = detail.Part
		if s.ShadeStrength > 0 then
			shade = makeShade(part, s, not motion)
		end
		if motion then
			local texture = Content.fromObject(motion.Image)
			appearance = CausticTexture.Appearance(s, texture)
			part.Name = "CausticDetail"
			part.Color = if s.TintMask then s.DeepColor else s.SurfaceTint
			part.Transparency = 0.025
			if appearance then
				appearance.Parent = part
			else
				part.TextureContent = texture
			end
		end
		if self.Mounted then
			local camera = Workspace.CurrentCamera
			detail:Follow(self.Chunks[1], self.Plane, self:DetailFocus(if camera then camera.CFrame.Position else self.Owner.Position, part))
			if shade and shade ~= part then
				shade.CFrame = part.CFrame + Vector3.new(0, 0.012, 0)
			end
			part.Parent = self.Folder
		end
	end)
	if not ok or not self.Mounted then
		if appearance then appearance:Destroy() end
		if detail then detail:Destroy() end
		CausticTexture.Release(motion)
		if not ok then warn(`[StylizedWater] Using fixed caustics: {reason}`) end
		return
	end
	self.Detail, self.DetailShade = detail, if shade ~= detail.Part then shade else nil
	if motion then
		self.Motion = motion
	end
end

function WaterBody:BuildFitted(texture: Content)
	local settings: Types.Settings = self.Settings
	local surface: Types.Surface = self.Surface
	local tile = settings.TileSize
	local step = tile / settings.Resolution
	local radii = if surface.Radius then Vector2.new(surface.SizeX / 2, surface.SizeZ / 2) else nil
	local minimum = if radii then 16 else 1
	local countX = math.max(1, math.ceil(surface.SizeX / tile))
	local countZ = math.max(1, math.ceil(surface.SizeZ / tile))
	local spanX = surface.SizeX / countX
	local spanZ = surface.SizeZ / countZ
	local quadsX = math.max(minimum, math.ceil(spanX / step))
	local quadsZ = math.max(minimum, math.ceil(spanZ / step))

	for cz = 0, countZ - 1 do
		for cx = 0, countX - 1 do
			local chunk = SurfaceChunk.new({
				Field = self.Field,
				Settings = settings,
				OriginX = -surface.SizeX / 2 + cx * spanX,
				OriginZ = -surface.SizeZ / 2 + cz * spanZ,
				SizeX = spanX,
				SizeZ = spanZ,
				QuadsX = quadsX,
				QuadsZ = quadsZ,
				Radii = radii,
			})
			table.insert(self.Chunks, chunk)
			chunk.Part.CFrame = surface.CFrame * CFrame.new(chunk.CenterX, 0, chunk.CenterZ)
			if settings.ShadeStrength > 0 then
				makeShade(chunk.Part, settings, false)
			end
			self:Dress(chunk.Part, texture)
			chunk:Update(Workspace:GetServerTimeNow())
			chunk.Part.Parent = self.Folder
		end
	end
end

function WaterBody:BuildShared(texture: Content)
	local settings: Types.Settings = self.Settings
	local tile = settings.TileSize
	local chunk = SurfaceChunk.new({
		Field = self.Field,
		Settings = settings,
		OriginX = 0,
		OriginZ = 0,
		SizeX = tile,
		SizeZ = tile,
		QuadsX = settings.Resolution,
		QuadsZ = settings.Resolution,
		Sink = if settings.Clear then settings.ClearSink else nil,
	})
	table.insert(self.Chunks, chunk)
	self:Dress(chunk.Part, texture)

	local function add(dx: number, dz: number)
		local part = if #self.Tiles == 0 then chunk.Part else chunk.Part:Clone()
		part:SetAttribute("TileX", dx)
		part:SetAttribute("TileZ", dz)
		part.Parent = self.Folder
		table.insert(self.Tiles, part)
	end
	if settings.Infinite then
		local radius = settings.ViewTiles
		for dz = -radius, radius do
			for dx = -radius, radius do
				if dx * dx + dz * dz <= (radius + 0.5) ^ 2 then
					add(dx, dz)
				end
			end
		end
	else
		local radius = self.Surface.Radius
		local halfX, halfZ = self.CountX * tile / 2, self.CountZ * tile / 2
		for dz = 0, self.CountZ - 1 do
			for dx = 0, self.CountX - 1 do
				local nearX = math.clamp(0, dx * tile - halfX, (dx + 1) * tile - halfX)
				local nearZ = math.clamp(0, dz * tile - halfZ, (dz + 1) * tile - halfZ)
				if not radius or nearX * nearX + nearZ * nearZ < radius * radius then
					add(dx, dz)
				end
			end
		end
	end
	self.CenterTile = nil
end

function WaterBody:DetailFocus(focus: Vector3, part: BasePart): Vector3
	if self.Settings.Infinite then
		return focus
	end
	local surface: Types.Surface = self.Surface
	local relative = surface.CFrame:PointToObjectSpace(focus)
	local reach = part.Size.X / 2
	local limitX = math.max(0, surface.SizeX / 2 - reach)
	local limitZ = math.max(0, surface.SizeZ / 2 - reach)
	return surface.CFrame:PointToWorldSpace(Vector3.new(math.clamp(relative.X, -limitX, limitX), relative.Y, math.clamp(relative.Z, -limitZ, limitZ)))
end

function WaterBody:Over(focus: Vector3): boolean
	if self.Settings.Infinite then
		return true
	end
	local surface: Types.Surface = self.Surface
	local relative = surface.CFrame:PointToObjectSpace(focus)
	if surface.Radius then
		return relative.X * relative.X + relative.Z * relative.Z <= surface.Radius * surface.Radius
	end
	return math.abs(relative.X) <= surface.SizeX / 2 and math.abs(relative.Z) <= surface.SizeZ / 2
end

function WaterBody:PlaceTiles(focus: Vector3)
	local plane: CFrame = self.Plane
	local tile = self.Settings.TileSize
	local tileX, tileZ = 0, 0
	if self.Settings.Infinite then
		local relative = plane:PointToObjectSpace(focus)
		tileX, tileZ = math.floor(relative.X / tile), math.floor(relative.Z / tile)
	end
	local key = tileX * 65536 + tileZ
	if self.CenterTile == key then
		return
	end
	self.CenterTile = key
	local parts, frames = table.create(#self.Tiles), table.create(#self.Tiles)
	for _, part in self.Tiles do
		local x = (tileX + part:GetAttribute("TileX") + 0.5) * tile
		local z = (tileZ + part:GetAttribute("TileZ") + 0.5) * tile
		table.insert(parts, part)
		table.insert(frames, plane * CFrame.new(x, self.Chunks[1].Drop, z))
	end
	Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

function WaterBody:SetShown(shown: boolean)
	self.Veil = if shown then 0 else self.Settings.HiddenVeil
	local detail = self.Detail and self.Detail.Part
	for _, instance in self.Folder:GetChildren() do
		if instance ~= detail and instance:IsA("BasePart") and (instance.Name == "WaterChunk" or instance.Name == "WaterPlane") then
			instance.LocalTransparencyModifier = self.Veil
			for _, face in instance:GetDescendants() do
				if face:IsA("Decal") or face:IsA("BasePart") then
					face.LocalTransparencyModifier = self.Veil
				end
			end
		end
	end
	for _, layer in self.Layers do
		layer:SetVeil(self.Veil)
	end
end

function WaterBody:SetStorm(amount: number)
	self.Field:SetStorm(amount)
end

function WaterBody:Update(t: number, focus: Vector3, frame: number): boolean
	local settings: Types.Settings = self.Settings
	local last = self.Last or t
	self.Last = t
	for _, layer in self.Layers do
		layer:Update(t, focus, t - last)
	end
	self.Clock = (self.Clock or t) + (t - last) * self.Field.Pace
	local clock = self.Clock
	if self.FlatTexture then
		local u, v = self.Field:FlowOffset(clock)
		self.FlatTexture.OffsetStudsU = -u * settings.CausticScale
		self.FlatTexture.OffsetStudsV = -v * settings.CausticScale
		return false
	end
	local rate = settings.UpdateRate
	local tick = (t * rate) // 1
	if self.Shared then
		self:PlaceTiles(focus)
		local chunk = self.Chunks[1]
		local stage = self.Stage or 0
		local shaped = stage == 1
		if stage == 0 then
			if tick ~= self.Tick then
				self.Tick = tick
				self.StageTime = clock
				chunk:Update(self.StageTime, "Heights")
				self.Stage = 1
			end
		else
			chunk:Update(self.StageTime, if stage == 1 then "Shape" else "Surface")
			self.Stage = if stage == 1 then 2 else 0
		end
		if self.Detail then
			local part = self.Detail.Part
			local altitude = math.abs(focus.Y - self.Surface.CFrame.Position.Y)
			local fade = if self:Over(focus) then math.clamp(2 * altitude / part.Size.X - 1, 0, 1) else 1
			fade = math.max(fade, self.Veil)
			if part.LocalTransparencyModifier ~= fade then
				part.LocalTransparencyModifier = fade
				if self.DetailShade then
					self.DetailShade.LocalTransparencyModifier = fade
				end
			end
			if fade == 1 then
				return shaped
			end
			local before = part.CFrame
			self.Detail:Follow(self.Chunks[1], self.Plane, self:DetailFocus(focus, part))
			if self.DetailShade and part.CFrame ~= before then
				self.DetailShade.CFrame = part.CFrame + Vector3.new(0, 0.012, 0)
			end
		end
		if self.Motion then
			self.Motion:Update(t)
		end
		return shaped
	end
	if tick == self.Tick then
		return false
	end
	self.Tick = tick
	t = tick / rate
	self.StageTime = clock
	local surface: Types.Surface = self.Surface
	local relative = surface.CFrame:PointToObjectSpace(focus)
	if self.Motion and math.abs(relative.X) <= surface.SizeX / 2 + settings.FarDistance
		and math.abs(relative.Z) <= surface.SizeZ / 2 + settings.FarDistance
		and math.abs(relative.Y) <= settings.FarDistance then
		self.Motion:Update(t)
	end
	for index, chunk in self.Chunks do
		local dx, dz = relative.X - chunk.CenterX, relative.Z - chunk.CenterZ
		local distance = math.sqrt(dx * dx + dz * dz + relative.Y * relative.Y)
		if distance <= settings.NearDistance then
			chunk:Update(clock)
		elseif distance <= settings.FarDistance and (tick + index) % settings.FarInterval == 0 then
			chunk:Update(clock)
		end
	end
	return true
end

local function gridHeight(chunk: Types.Chunk, x: number, z: number): (number, number, number)
	local stepX, stepZ = chunk.StepX, chunk.StepZ
	local quadsX = chunk.QuadsX
	local fx = math.clamp(x / stepX, 0, quadsX - 1e-6)
	local fz = math.clamp(z / stepZ, 0, chunk.QuadsZ - 1e-6)
	local i, j = fx // 1, fz // 1
	local tx, tz = fx - i, fz - j
	local row = quadsX + 1
	local a = j * row + i + 1
	local positions = chunk.Positions
	local ha, hb = positions[a].Y, positions[a + 1].Y
	local hc, hd = positions[a + row].Y, positions[a + row + 1].Y
	local height = (if tx + tz <= 1 then ha + (hb - ha) * tx + (hc - ha) * tz else hd + (hc - hd) * (1 - tx) + (hb - hd) * (1 - tz)) - chunk.Raise
	local slopeX = ((hb - ha) * (1 - tz) + (hd - hc) * tz) / stepX
	local slopeZ = ((hc - ha) * (1 - tx) + (hd - hb) * tx) / stepZ
	return height, slopeX, slopeZ
end

function WaterBody:Local(point: Vector3): Vector3?
	local surface: Types.Surface = self.Surface
	local relative = surface.CFrame:PointToObjectSpace(point)
	if math.abs(relative.Y) > self.Reach then
		return nil
	end
	if self.Settings.Infinite then
		return relative
	end
	if surface.Radius then
		return if relative.X * relative.X + relative.Z * relative.Z <= surface.Radius * surface.Radius then relative else nil
	end
	return if math.abs(relative.X) <= surface.SizeX / 2 and math.abs(relative.Z) <= surface.SizeZ / 2 then relative else nil
end

function WaterBody:HeightLocal(x: number, z: number): (number, number, number)
	if self.FlatTexture or #self.Chunks == 0 then
		return 0, 0, 0
	end
	if self.Shared then
		local tile = self.Settings.TileSize
		return gridHeight(self.Chunks[1], (x - self.PlaneX) % tile, (z - self.PlaneZ) % tile)
	end
	local found = self.Chunks[1]
	for _, chunk in self.Chunks do
		if x >= chunk.OriginX and x <= chunk.OriginX + chunk.StepX * chunk.QuadsX
			and z >= chunk.OriginZ and z <= chunk.OriginZ + chunk.StepZ * chunk.QuadsZ then
			found = chunk
			break
		end
	end
	if found.Round then
		local field, t = self.Field, self.StageTime or 0
		local height = field:HeightAt(x, z, t)
		return height, field:HeightAt(x + 1, z, t) - height, field:HeightAt(x, z + 1, t) - height
	end
	return gridHeight(found, x - found.OriginX, z - found.OriginZ)
end

function WaterBody:SurfaceAt(point: Vector3): (number?, Vector3?)
	local relative = self:Local(point)
	if not relative then
		return nil, nil
	end
	local height, slopeX, slopeZ = self:HeightLocal(relative.X, relative.Z)
	return self.Level + height, self.Surface.CFrame:VectorToWorldSpace(Vector3.new(-slopeX, 1, -slopeZ).Unit)
end

function WaterBody:RestAt(point: Vector3, reach: number): (number?, Vector3?)
	local relative = self:Local(point)
	if not relative then
		return nil, nil
	end
	local x, z = relative.X, relative.Z
	local centre = self:HeightLocal(x, z)
	local east = self:HeightLocal(x + reach, z)
	local west = self:HeightLocal(x - reach, z)
	local south = self:HeightLocal(x, z + reach)
	local north = self:HeightLocal(x, z - reach)
	local up = Vector3.new((west - east) / (2 * reach), 1, (north - south) / (2 * reach)).Unit
	return self.Level + math.max(centre, (east + west + south + north) / 4), self.Surface.CFrame:VectorToWorldSpace(up)
end

function WaterBody:Destroy()
	if self.Detail then
		self.Detail:Destroy()
	end
	for _, chunk in self.Chunks do
		chunk:Destroy()
	end
	self.Folder:Destroy()
	CausticTexture.Release(self.Motion)
	self.Motion = nil
	if self.Preview and self.Preview.Parent then
		self.Preview.Transparency = self.PreviewTransparency
	end
	if self.Mounted and self.Settings.HidePart and self.Owner.Parent then
		self.Owner.Transparency = self.OwnerTransparency
	end
	self.Mounted = false
	for _, layer in self.Layers do
		layer:Destroy()
	end
	table.clear(self.Layers)
end

return WaterBody

