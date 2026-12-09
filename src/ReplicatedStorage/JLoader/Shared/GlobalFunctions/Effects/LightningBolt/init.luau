local RunService = game:GetService("RunService")

local PartCache = require("../World/PartCache")

local Config = require("@self/Config")
local Shape = require("@self/Shape")
local Types = require("@self/Types")

local LightningBolt = {}
LightningBolt.__index = LightningBolt
LightningBolt.Curve = Shape.Curve

local template = Instance.new("Part")
template.Name = "BoltPart"
template.Shape = Enum.PartType.Cylinder
template.Material = Enum.Material.Neon
template.Color = Color3.new(1, 1, 1)
template.Anchored = true
template.CanCollide = false
template.CanQuery = false
template.CanTouch = false
template.CastShadow = false
template.Locked = true
template.TopSurface = Enum.SurfaceType.Smooth
template.BottomSurface = Enum.SurfaceType.Smooth
template.Transparency = 1

local cache: any = nil
local active: { [number]: Types.Bolt } = {}
local count = 0
local issued = 0
local ticking: RBXScriptConnection? = nil

local function tick()
	debug.profilebegin("LightningBolt")

	local now = os.clock()

	for _, bolt in active do
		if not bolt.Enabled then
			if not bolt._Hidden then
				bolt._Hidden = true
				Shape.Hide(bolt)
			end
		else
			bolt._Hidden = false

			if not Shape.Draw(bolt, now) then
				bolt:Destroy()
			end
		end
	end

	debug.profileend()
end

function LightningBolt.OpenCache(size: number?, parent: Instance?): any
	if cache then return cache end

	cache = PartCache.new(template, math.max(math.floor(size or Config.Cache), 1), parent or workspace.Terrain)

	return cache
end

function LightningBolt.CloseCache()
	local closing = cache
	if not closing then return end

	cache = nil

	for _, bolt in active do
		bolt:Destroy()
	end

	closing.Disposed = true
	closing:Dispose()
end

function LightningBolt.Count(): number
	return count
end

function LightningBolt.new(from: Types.Point, to: Types.Point, segments: number?): Types.Bolt
	local self = setmetatable(table.clone(Config.Defaults), LightningBolt) :: any
	local pool = cache or LightningBolt.OpenCache(segments)

	self.From, self.To = from, to
	self.Started = os.clock()
	self._Parts = {}
	self._Cache = pool
	self._Seed = math.random() * 100
	self._Hidden = false
	self._Destroyed = false

	for index = 1, segments or Config.Segments do
		self._Parts[index] = pool:GetPart()
	end

	issued += 1
	count += 1
	self._Index = issued
	active[issued] = self

	if not ticking and RunService:IsClient() then
		ticking = RunService.RenderStepped:Connect(tick)
	elseif not ticking then
		ticking = RunService.Heartbeat:Connect(tick)
	end

	return self
end

function LightningBolt.Destroy(self: Types.Bolt)
	if self._Destroyed then return end

	self._Destroyed = true
	active[self._Index] = nil
	count -= 1

	local pool = self._Cache

	for _, part in self._Parts do
		part.Transparency = 1

		if pool and not pool.Disposed then
			pool:ReturnPart(part)
		else
			part:Destroy()
		end
	end

	if count <= 0 and ticking then
		ticking:Disconnect()
		ticking = nil
	end
end

return LightningBolt
