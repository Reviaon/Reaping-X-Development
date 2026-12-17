local Glass = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Glass")

local Config = require("./Config")
local Types = require("./Types")

local Shards = {}

local live: { Types.Shard } = {}
local count = 0

local function folder(): Instance?
	local found: Instance? = workspace

	for _, segment in Config.Folder do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

local function dress(part: BasePart, look: Glass.Look)
	part.Anchored = false
	part.CanCollide = true
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Color = look.Color
	part.Material = Config.Material
	part.Transparency = look.Transparency
	part.Reflectance = look.Reflectance
	part.CollisionGroup = Config.Group
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
end

local function build(piece: Types.Piece, region: CFrame, thickness: number, look: Glass.Look, random: Random): { BasePart }
	local at = region * CFrame.new(piece.Centre.X, piece.Centre.Y, 0)

	if not piece.Diagonal then
		local part = Instance.new("Part")
		part.Size = Vector3.new(piece.Size.X, piece.Size.Y, thickness)
		part.CFrame = at
		dress(part, look)
		return { part }
	end

	local turn = CFrame.fromMatrix(Vector3.zero, Vector3.zAxis, Vector3.yAxis)
	local flip = if random:NextNumber() < 0.5 then CFrame.Angles(0, 0, math.pi) else CFrame.identity
	local size = Vector3.new(thickness, piece.Size.Y, piece.Size.X)
	local parts = {}

	for _, half in { CFrame.identity, CFrame.Angles(math.pi, 0, 0) } do
		local wedge = Instance.new("WedgePart")
		wedge.Size = size
		wedge.CFrame = at * flip * turn * half
		dress(wedge, look)
		table.insert(parts, wedge)
	end

	return parts
end

local function throw(part: BasePart, region: CFrame, hit: Vector3, velocity: Vector3, random: Random)
	local settings = Config.Throw
	local away = (part.Position - hit).Magnitude
	local carry = velocity * settings.Carry * 0.5 ^ (away / settings.Falloff)
	local heading = if velocity.Magnitude > 1e-3 then velocity.Unit else region.ZVector
	local side = if heading:Dot(region.ZVector) >= 0 then region.ZVector else -region.ZVector
	local scatter = Vector3.new(random:NextNumber(-1, 1), random:NextNumber(-0.3, 1), random:NextNumber(-1, 1)) * settings.Spread
	local push = carry + side * settings.Out + scatter

	if push.Magnitude > settings.Most then
		push = push.Unit * settings.Most
	end

	part.AssemblyLinearVelocity = push
	part.AssemblyAngularVelocity = Vector3.new(random:NextNumber(-1, 1), random:NextNumber(-1, 1), random:NextNumber(-1, 1)) * settings.Spin
end

local function retire(shard: Types.Shard)
	for _, part in shard.Parts do
		part:Destroy()
	end

	count -= #shard.Parts
end

function Shards.Throw(pieces: { Types.Piece }, region: CFrame, thickness: number, hit: Vector3, velocity: Vector3, look: Glass.Look, random: Random): BasePart?
	local into = folder()
	if not into then return nil end

	local now = os.clock()
	local nearest: BasePart? = nil
	local nearestGap = math.huge

	for _, piece in pieces do
		local parts = build(piece, region, thickness, look, random)

		for _, part in parts do
			local gap = (part.Position - hit).Magnitude

			if gap < nearestGap then
				nearest, nearestGap = part, gap
			end

			part.Parent = into
			throw(part, region, hit, velocity, random)
		end

		count += #parts
		table.insert(live, { Parts = parts, Born = now, Life = random:NextNumber(Config.Life.Min, Config.Life.Max), Shown = look.Transparency })
	end

	while count > Config.Live and #live > 0 do
		retire(table.remove(live, 1) :: Types.Shard)
	end

	return nearest
end

function Shards.Step(now: number)
	for index = #live, 1, -1 do
		local shard = live[index]
		local age = now - shard.Born

		if age >= shard.Life then
			retire(shard)
			table.remove(live, index)
		elseif age > shard.Life - Config.Fade then
			local fade = (age - (shard.Life - Config.Fade)) / Config.Fade

			for _, part in shard.Parts do
				part.Transparency = shard.Shown + (1 - shard.Shown) * fade
			end
		end
	end
end

return Shards
