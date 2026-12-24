local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Gusts = require("./Gusts")
local WindFronts = require("./WindFronts")

local Config = require("@self/Config")
local Types = require("@self/Types")
local VectorMap = require("@self/VectorMap")

local WindShake = {}

WindShake.Scale = 1
WindShake.Active = 0

local records: { [BasePart]: Types.Record } = {}
local classes: { [string]: Types.Class } = {}
local clocks: { [string]: number } = {}
local watching: { RBXScriptConnection } = {}
local parts: { BasePart } = table.create(512)
local frames: { CFrame } = table.create(512)
local count = 0
local ticking: RBXScriptConnection? = nil

local direction = Vector3.new(1, 0, 0)
local steady = Vector3.new(1, 0, 0)
local speed = 0
local power = 0
local eased = 0

VectorMap.Resize(Config.VoxelSize)

local function reach(): number
	local most = 0

	for _, class in classes do
		most = math.max(most, class.Distance)
	end

	return most * WindShake.Scale
end

local function unit(vector: Vector3, fallback: Vector3): Vector3
	if vector.Magnitude < 1e-3 then return fallback end

	return vector.Unit
end

local function aim(record: Types.Record)
	local pivoted = record.Origin * record.Pivot
	local localWind = pivoted:VectorToObjectSpace(direction)

	record.Pivoted = pivoted
	record.Along = unit(localWind, Vector3.xAxis)
	record.Across = unit(localWind:Cross(Vector3.yAxis), Vector3.zAxis)
	record.AxisWind = direction
end

local function pivotOf(part: BasePart, hold: Types.Hold?): CFrame
	if not hold then return part.PivotOffset end

	local frame, size = part.CFrame, part.Size
	local tall = (math.abs(frame.XVector.Y) * size.X + math.abs(frame.YVector.Y) * size.Y + math.abs(frame.ZVector.Y) * size.Z) / 2

	return CFrame.new(frame:PointToObjectSpace(frame.Position + Vector3.yAxis * (if hold == "Top" then tall else -tall)))
end

local function push(part: BasePart, frame: CFrame)
	count += 1
	parts[count] = part
	frames[count] = frame
end

local function settle(part: BasePart, record: Types.Record)
	if record.Lean == 0 and record.Flutter == 0 and record.Gust == 0 then return end

	record.Lean = 0
	record.Flutter = 0
	record.Gust = 0
	push(part, record.Origin)
end

local function blown(record: Types.Record, power: number): (number, number, number)
	local centre = record.Centre
	local now = os.clock()
	local most, outX, outZ = 0, 0, 0

	for _, gust in Gusts.List() do
		local x, z, amount = Gusts.At(gust, centre.X, centre.Y, centre.Z, record.Phase, now)

		if amount > most then
			most, outX, outZ = amount, x, z
		end
	end

	return most * power * Config.Gust, outX, outZ
end

local function sway(part: BasePart, eye: Vector3, limit: number, strength: number, clock: number, power: number, front: number)
	local record = records[part]
	if not record then return end

	local centre = record.Centre
	local away = (eye - centre).Magnitude

	if away >= limit then
		settle(part, record)
		return
	end

	if record.AxisWind ~= direction then
		aim(record)
	end

	local surge = WindFronts.At(centre.X, centre.Z, front)
	local bend = math.min(strength * (Config.Lull + (Config.Surge - Config.Lull) * surge), Config.Most)
	local edge = math.clamp((limit - away) / Config.Fade, 0, 1) * record.Side
	local phase = clock + (centre.X * steady.X + centre.Z * steady.Z) * Config.Wave + record.Phase + surge * Config.Rush
	local lean = bend * edge * (Config.Bias + (1 - Config.Bias) * math.sin(phase))
	local flutter = bend * edge * Config.Flutter * math.sin(phase * Config.FlutterRate + record.Phase)

	local gust, outX, outZ = 0, 0, 0

	if Gusts.Any() then
		gust, outX, outZ = blown(record, power)
	end

	local change = math.abs(lean - record.Lean) + math.abs(flutter - record.Flutter) + math.abs(gust - record.Gust)
	local moved = change * (record.Radius + Config.Shift)

	if moved < math.rad(Config.Step) * math.max(away, Config.Near) then return end

	record.Lean = lean
	record.Flutter = flutter
	record.Gust = gust

	local pivoted = record.Pivoted :: CFrame
	local turned = pivoted
		* CFrame.fromAxisAngle(record.Across :: Vector3, -lean)
		* CFrame.fromAxisAngle(record.Along :: Vector3, flutter)
		* record.PivotInverse
	local shift = direction * math.abs(lean) * Config.Shift

	if gust > 1e-4 then
		local out = Vector3.new(outX, 0, outZ)
		local pivot = pivoted.Position

		turned = CFrame.new(pivot) * CFrame.fromAxisAngle(Vector3.yAxis:Cross(out), gust) * CFrame.new(-pivot) * turned
		shift += out * gust * Config.Shift
	end

	push(part, turned + shift)
end

local function update(delta: number)
	local camera = workspace.CurrentCamera
	local distance = reach()
	if not camera or distance <= 0 then
		WindShake.Active = 0
		return
	end

	debug.profilebegin("WindShake")

	local eye = camera.CFrame.Position
	local front = WindFronts.Clock()
	local studs = VectorMap.Studs()
	local slack = studs * 0.87

	eased += (power - eased) * (1 - math.exp(-delta / Config.Ease))

	for group, class in classes do
		clocks[group] = (clocks[group] or 0) + delta * speed * class.Speed * Config.Frequency
	end

	count = 0
	table.clear(parts)
	table.clear(frames)

	VectorMap.InView(camera, distance, function(key: Vector3, voxel: VectorMap.Voxel)
		local middle = (key + Vector3.new(0.5, 0.5, 0.5)) * studs
		local away = math.max((eye - middle).Magnitude - slack, 0)

		for group, members in voxel do
			local class = classes[group]
			local limit = if class then class.Distance * WindShake.Scale else 0

			if limit > 0 and away <= limit then
				local strength = eased * class.Power * Config.Amplitude
				local clock = clocks[group]

				for _, part in members do
					sway(part, eye, limit, strength, clock, class.Power, front)
				end
			end
		end
	end)

	WindShake.Active = count

	if count > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end

	debug.profileend()
end

local excluded: { [string]: boolean } = {}

local function isExcluded(part: Instance): boolean
	local parent = part.Parent

	while parent and parent ~= workspace do
		if excluded[parent.Name] then return true end
		parent = parent.Parent
	end

	return excluded[part.Name] == true
end

function WindShake.Exclude(names: { string })
	table.clear(excluded)

	for _, name in names do
		excluded[name] = true
	end
end

function WindShake.Add(part: Instance, group: string)
	local class = classes[group]
	if not class or not part:IsA("BasePart") or records[part] then return end
	if next(excluded) and isExcluded(part) then return end

	local key = VectorMap.Key(part.Position)
	local pivot = pivotOf(part, class.Hold)

	records[part] = {
		Class = class,
		Group = group,
		Key = key,
		Origin = part.CFrame,
		Centre = part.Position,
		Radius = part.Size.Magnitude / 2,
		Pivot = pivot,
		PivotInverse = pivot:Inverse(),
		Side = if class.Hold == "Top" then -1 else 1,
		Phase = math.random() * math.pi * 2,
		Lean = 0,
		Flutter = 0,
		Gust = 0,
	}

	VectorMap.Add(key, group, part)

	if not ticking and RunService:IsClient() then
		ticking = RunService.Heartbeat:Connect(update)
	end
end

function WindShake.Remove(part: Instance)
	if not part:IsA("BasePart") then return end

	local record = records[part]
	if not record then return end

	records[part] = nil
	VectorMap.Remove(record.Key, record.Group, part)

	if part.Parent then
		part.CFrame = record.Origin
	end
end

function WindShake.Watch(tag: string, class: Types.Class)
	classes[tag] = class

	table.insert(watching, CollectionService:GetInstanceAddedSignal(tag):Connect(function(part)
		if part:IsDescendantOf(workspace) then
			WindShake.Add(part, tag)
		end
	end))
	table.insert(watching, CollectionService:GetInstanceRemovedSignal(tag):Connect(WindShake.Remove))

	for _, part in CollectionService:GetTagged(tag) do
		if part:IsDescendantOf(workspace) then
			WindShake.Add(part, tag)
		end
	end
end

function WindShake.Wind(heading: Vector3, newSpeed: number, newPower: number, newSteady: Vector3?)
	if heading.Magnitude > 1e-3 then
		direction = heading.Unit
	end

	if newSteady and newSteady.Magnitude > 1e-3 then
		steady = newSteady.Unit
	end

	speed = newSpeed
	power = newPower
end

function WindShake.Near(point: Vector3, group: string, rng: Random): BasePart?
	local members = VectorMap.Members(VectorMap.Key(point), group)

	return if members then members[rng:NextInteger(1, #members)] else nil
end

function WindShake.Count(): number
	local total = 0

	for _ in records do
		total += 1
	end

	return total
end

return WindShake
