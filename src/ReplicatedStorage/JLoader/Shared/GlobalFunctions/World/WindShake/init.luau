local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Config = require("@self/Config")
local Types = require("@self/Types")
local VectorMap = require("@self/VectorMap")

local WindShake = {}

WindShake.Scale = 1
WindShake.Active = 0

local records: { [BasePart]: Types.Record } = {}
local classes: { [string]: Types.Class } = {}
local watching: { RBXScriptConnection } = {}
local parts: { BasePart } = table.create(512)
local frames: { CFrame } = table.create(512)
local count = 0
local ticking: RBXScriptConnection? = nil

local direction = Vector3.new(1, 0, 0)
local speed = 0
local power = 0

local stamps: { [{ BasePart }]: number } = setmetatable({}, { __mode = "k" }) :: any

VectorMap.Resize(Config.VoxelSize)

local function reach(): number
	local most = 0

	for _, class in classes do
		most = math.max(most, class.Distance)
	end

	return most * WindShake.Scale
end

local function shake(part: BasePart, class: Types.Class, now: number, alpha: number, step: number)
	local record = records[part]
	if not record then return end

	local amp = power * class.Power * Config.Amplitude
	local freq = now * speed * class.Speed * Config.Frequency
	if amp < 1e-5 or freq < 1e-5 then return end

	if record.AxisWind ~= direction then
		local pivoted = record.Origin * record.Pivot
		local localWind = pivoted:VectorToObjectSpace(direction)

		record.Pivoted = pivoted
		record.LocalWind = localWind
		record.Axis = localWind:Cross(Vector3.yAxis)
		record.AxisWind = direction
	end

	local seed = record.Seed
	local lean = (math.noise(freq, 0, seed) + 0.4) * amp
	local low = amp / 3
	local blend = math.clamp(step + alpha, 0.1, 0.5)
	local goal = (record.Pivoted :: CFrame)
		* CFrame.fromAxisAngle(record.Axis :: Vector3, -lean)
		* CFrame.Angles(math.noise(seed, 0, freq) * low, math.noise(seed, freq, 0) * low, math.noise(freq, seed, 0) * low)
		* record.PivotInverse

	count += 1
	parts[count] = part
	frames[count] = part.CFrame:Lerp(goal + direction * lean * amp * 2, blend)
end

local function update(delta: number)
	local camera = workspace.CurrentCamera
	local distance = reach()
	if not camera or distance <= 0 then
		WindShake.Active = 0
		return
	end

	debug.profilebegin("WindShake")

	local now = os.clock()
	local eye = camera.CFrame.Position
	local step = math.min(1, delta * 5)
	local studs = VectorMap.Studs()
	local slack = studs * 0.87

	count = 0
	table.clear(parts)
	table.clear(frames)

	VectorMap.InView(camera, distance, function(key: Vector3, voxel: VectorMap.Voxel)
		local centre = (key + Vector3.new(0.5, 0.5, 0.5)) * studs
		local away = math.max((eye - centre).Magnitude - slack, 0)

		for group, members in voxel do
			local class = classes[group]
			local limit = if class then class.Distance * WindShake.Scale else 0

			if limit > 0 and away <= limit then
				local alpha = (away / limit) ^ 2
				local last = stamps[members] or 0

				if now - last >= delta * Config.Slower * alpha + Config.Refresh then
					stamps[members] = now

					for _, part in members do
						shake(part, class, now, alpha, step)
					end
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

function WindShake.Add(part: Instance, group: string)
	local class = classes[group]
	if not class or not part:IsA("BasePart") or records[part] then return end

	local key = VectorMap.Key(part.Position)

	records[part] = {
		Class = class,
		Group = group,
		Key = key,
		Origin = part.CFrame,
		Pivot = part.PivotOffset,
		PivotInverse = part.PivotOffset:Inverse(),
		Seed = math.random(5000) * 0.32,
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

function WindShake.Wind(heading: Vector3, newSpeed: number, newPower: number)
	if heading.Magnitude > 1e-3 then
		direction = heading.Unit
	end

	speed, power = newSpeed, newPower
end

function WindShake.Count(): number
	local total = 0

	for _ in records do
		total += 1
	end

	return total
end

return WindShake
