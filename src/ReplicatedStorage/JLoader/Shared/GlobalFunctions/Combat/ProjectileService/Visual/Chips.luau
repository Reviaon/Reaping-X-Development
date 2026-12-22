--[[@
	**Chips**: bits of the struck surface thrown off by an impact, in its own material and colour
	- They fly, land on the ground under the impact, lie there a moment and shrink away
	- Pooled, up to `Config.Chips.Most` at once; past that the oldest go first
]]
local RunService = game:GetService("RunService")

local ProjectileLibrary = require("@game/ReplicatedStorage/Libraries/ProjectileLibrary")

local Config = require("../Config")

type Chip = {
	Part: BasePart,
	Size: Vector3,
	Frame: CFrame,
	Velocity: Vector3,
	Axis: Vector3,
	Rate: number,
	Fall: number,
	Drag: number,
	Floor: number,
	Down: boolean,
	Born: number,
	Life: number,
}

local Chips = {}

local random = Random.new()
local free: { BasePart } = {}
local flying: { Chip } = {}
local stepping: RBXScriptConnection? = nil

local function make(): BasePart
	local part = Instance.new("Part")
	part.Name = "Chip"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false

	return part
end

local function release(index: number)
	local chip = table.remove(flying, index) :: Chip

	chip.Part.Parent = nil
	table.insert(free, chip.Part)
end

local function step(dt: number)
	local now = os.clock()
	local parts, frames = {}, {}

	for index = #flying, 1, -1 do
		local chip = flying[index]
		local left = chip.Life - (now - chip.Born)

		if left <= 0 then
			release(index)
			continue
		end

		if left < Config.Chips.Shrink then
			chip.Part.Size = chip.Size * math.max(left / Config.Chips.Shrink, 0.02)
		end

		if chip.Down then continue end

		chip.Velocity = chip.Velocity * math.exp(-chip.Drag * dt) - Vector3.yAxis * (chip.Fall * dt)
		chip.Frame = (chip.Frame + chip.Velocity * dt) * CFrame.fromAxisAngle(chip.Axis, chip.Rate * dt)

		if chip.Velocity.Y < 0 and chip.Frame.Position.Y <= chip.Floor then
			local at = chip.Frame.Position
			local _, heading = chip.Frame:ToOrientation()

			chip.Down = true
			chip.Frame = CFrame.new(at.X, chip.Floor + math.min(chip.Size.X, chip.Size.Y) / 2, at.Z) * CFrame.Angles(0, heading, 0)
		end

		table.insert(parts, chip.Part)
		table.insert(frames, chip.Frame)
	end

	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end

	if #flying == 0 and stepping then
		stepping:Disconnect()
		stepping = nil
	end
end

local function floorUnder(point: Vector3, normal: Vector3): number
	if normal.Y > 0.7 then return point.Y end

	local params = RaycastParams.new()
	params.RespectCanCollide = true

	local result = workspace:Raycast(point + normal * 0.5, Vector3.yAxis * -Config.Chips.Reach, params)

	return if result then result.Position.Y else -math.huge
end

local function between(range: NumberRange): number
	return random:NextNumber(range.Min, range.Max)
end

function Chips.Throw(settings: ProjectileLibrary.Chips, result: RaycastResult, away: Vector3, scale: number, paint: Color3, into: Instance)
	local hit = result.Instance
	local material = settings.Material or result.Material
	local color = settings.Color or paint
	local variant = if not settings.Material and hit:IsA("BasePart") and not hit:IsA("Terrain") then hit.MaterialVariant else ""
	local floor = floorUnder(result.Position, result.Normal)
	local facing = CFrame.lookAlong(result.Position + result.Normal * 0.08, away)
	local spread = math.rad(settings.Spread)

	for _ = 1, math.round(between(settings.Count) * scale) do
		if #flying >= Config.Chips.Most then
			release(1)
		end

		local part = table.remove(free) or make()
		local share = random:NextNumber()
		local size = settings.Least:Lerp(settings.Most, share)
		local direction = (facing * CFrame.Angles(0, 0, random:NextNumber(0, math.pi * 2)) * CFrame.Angles(spread * math.sqrt(random:NextNumber()), 0, 0)).LookVector
		local shade = settings.Shade * random:NextNumber(0.88, 1.08)

		part.Size = size
		part.Material = material
		part.MaterialVariant = variant
		part.Color = Color3.new(math.min(color.R * shade, 1), math.min(color.G * shade, 1), math.min(color.B * shade, 1))

		local frame = CFrame.new(facing.Position) * CFrame.Angles(random:NextNumber(0, 6), random:NextNumber(0, 6), 0)

		part.CFrame = frame
		part.Parent = into

		table.insert(flying, {
			Part = part,
			Size = size,
			Frame = frame,
			Velocity = direction * (between(settings.Speed) * (1.2 - 0.5 * share)),
			Axis = random:NextUnitVector(),
			Rate = random:NextNumber(8, 26),
			Fall = settings.Fall or Config.Chips.Fall,
			Drag = settings.Drag or Config.Chips.Drag,
			Floor = floor,
			Down = false,
			Born = os.clock(),
			Life = between(settings.Life),
		})
	end

	stepping = stepping or RunService.PreSimulation:Connect(step)
end

return Chips
