local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))

local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")
local Gusts = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Gusts")
local WindFronts = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/WindFronts")

local Config = require("../Config")
local Flatten = require("./Flatten")
local Sky = require("../Atmosphere/Sky")
local Types = require("../Types")
local Field = require("@self/Field")
local Rustle = require("@self/Rustle")
local Walkers = require("@self/Walkers")

local Grass = {}

local Attributes = EnvironmentLibrary.Attributes
local Trampling = EnvironmentLibrary.Trample

local swaying: { [{ Types.Blade }]: boolean } = {}
local parts: { BasePart } = {}
local frames: { CFrame } = {}
local clock = 0

local function remove(part: Instance)
	local emptied = Field.Remove(part)

	if emptied then
		swaying[emptied] = nil
	end
end

local function wind(): (number, number, Vector3)
	local settings = Config.Grass
	local power = workspace:GetAttribute(Attributes.WindPower)
	local speed = workspace:GetAttribute(Attributes.WindSpeed)
	local heading = workspace:GetAttribute(Attributes.WindDirection)

	local lean = math.rad(settings.Lean) * (if type(power) == "number" then power else settings.CalmPower) / settings.CalmPower
	local rate = settings.Rate * (if type(speed) == "number" then speed else settings.CalmSpeed) / settings.CalmSpeed
	local flat = if typeof(heading) == "Vector3" then Vector3.new(heading.X, 0, heading.Z) else Vector3.xAxis

	return lean, rate, if flat.Magnitude > 1e-3 then flat.Unit else Vector3.xAxis
end

local function focus(): Vector3?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")

	if root and root:IsA("BasePart") then
		return root.Position
	end

	local camera = workspace.CurrentCamera

	return if camera then camera.CFrame.Position else nil
end

local function rest(blade: Types.Blade)
	blade.PushX, blade.PushZ = 0, 0
	blade.ShownX, blade.ShownZ = 0, 0
	table.insert(parts, blade.Part)
	table.insert(frames, blade.Rest)
end

local function bend(blade: Types.Blade, lean: number, direction: Vector3, axis: Vector3, at: Vector3, walkers: { Types.Walker }, give: number, back: number, reach: number, front: number)
	local settings = Config.Grass
	local base = blade.Base
	local fx, fz = base.X - at.X, base.Z - at.Z
	local edge = math.clamp((reach - math.sqrt(fx * fx + fz * fz)) / math.max(settings.Fade, 0.01), 0, 1)
	local wantX, wantZ, strongest = 0, 0, 0

	for _, walker in walkers do
		local feet = walker.Feet
		local ox, oz = base.X - feet.X, base.Z - feet.Z
		local radius = settings.PushRadius + walker.Wide
		local half = walker.Axis

		if half then
			local along = math.clamp((ox * half.X + oz * half.Z) / math.max(half.X * half.X + half.Z * half.Z, 1e-3), -1, 1)

			ox -= half.X * along
			oz -= half.Z * along
		end

		local away = math.sqrt(ox * ox + oz * oz)

		if away < radius and away > 1e-3 and math.abs(base.Y - feet.Y) <= settings.PushHeight then
			local strength = 1 - away / radius

			if strength > strongest then
				strongest = strength
				wantX, wantZ = ox * strength / away, oz * strength / away
			end
		end
	end

	if Gusts.Any() then
		local now = os.clock()

		for _, gust in Gusts.List() do
			local outX, outZ, strength = Gusts.At(gust, base.X, base.Y, base.Z, blade.Phase, now)

			if strength > strongest then
				strongest = strength
				wantX, wantZ = outX * strength, outZ * strength
			end
		end
	end

	local t = if wantX ~= 0 or wantZ ~= 0 then give else back
	local px = blade.PushX + (wantX - blade.PushX) * t
	local pz = blade.PushZ + (wantZ - blade.PushZ) * t
	blade.PushX, blade.PushZ = px, pz

	local pushed = math.min(math.sqrt(px * px + pz * pz), 1)
	local surge = WindFronts.At(base.X, base.Z, front)
	local gusted = math.min(lean * (settings.Lull + (settings.Surge - settings.Lull) * surge), math.rad(settings.Most))
	local swing = math.sin(clock + (base.X * axis.X + base.Z * axis.Z) * settings.Wave + blade.Phase + surge * settings.Rush)
	local idle = gusted * (settings.Bias + (1 - settings.Bias) * swing) * (1 - pushed) * blade.Bend * edge * (1 - blade.Squash)
	local push = math.rad(settings.PushLean)
	local lx, lz = direction.X * idle + px * push, direction.Z * idle + pz * push
	local dx, dz = lx - blade.ShownX, lz - blade.ShownZ

	if dx * dx + dz * dz < math.rad(settings.Step) ^ 2 then return end

	local angle = math.sqrt(lx * lx + lz * lz)

	blade.ShownX, blade.ShownZ = lx, lz
	table.insert(parts, blade.Part)

	if angle < 1e-4 then
		table.insert(frames, blade.Rest)
	else
		table.insert(frames, CFrame.new(base) * CFrame.fromAxisAngle(Vector3.new(lz / angle, 0, -lx / angle), angle) * blade.Local)
	end
end

local function tread(treaders: { Types.Walker }, now: number)
	for _, treader in treaders do
		if not treader.Axis or not treader.Grounded or treader.Speed < Trampling.Speed then continue end

		for _, share in Config.Grass.TreadPoints do
			local feet = treader.Feet + treader.Axis * share

			Field.Each(feet, Trampling.Reach, function(blade)
				if EnvironmentLibrary.Over(blade.Base, blade.Turn, blade.Size, feet) then
					Flatten.Press(blade, now)
				end
			end)
		end
	end
end

local function press(now: number)
	local character = Players.LocalPlayer.Character
	local feet = character and EnvironmentLibrary.Feet(character)
	if not feet then return end

	Field.Each(feet, Trampling.Reach, function(blade)
		if EnvironmentLibrary.Over(blade.Base, blade.Turn, blade.Size, feet) then
			Flatten.Press(blade, now)
		end
	end)
end

local function step(delta: number)
	local at = focus()
	if not at then return end

	debug.profilebegin("GrassSway")

	local settings = Config.Grass
	local lean, rate, direction = wind()
	local axis = Sky.Heading()
	local reach = settings.Reach * Jloader.GlobalFunctions.Detail.Lerp(settings.Least, 1)
	local give = 1 - math.exp(-settings.Give * delta)
	local back = 1 - math.exp(-delta / math.max(settings.Return, 0.01))
	local span = math.ceil(reach / settings.Cell)
	local centre = Field.CellOf(at.X, at.Z)
	local seen: { [{ Types.Blade }]: boolean } = {}
	local walkers, treaders = Walkers.Gather(at, reach + settings.PushRadius)
	local camera = workspace.CurrentCamera

	local now = workspace:GetServerTimeNow()
	local front = WindFronts.Clock()

	clock += delta * rate
	press(now)
	tread(treaders, now)
	Flatten.Step(now)
	Rustle.Step(walkers, delta, if camera then camera.CFrame.Position else at)
	table.clear(parts)
	table.clear(frames)

	for dx = -span, span do
		for dz = -span, span do
			local list = Field.Cells[centre + Vector3.new(dx, 0, dz)]

			if list then
				for _, blade in list do
					local ox, oz = blade.Base.X - at.X, blade.Base.Z - at.Z

					if ox * ox + oz * oz <= reach * reach then
						seen[list] = true
						bend(blade, lean, direction, axis, at, walkers, give, back, reach, front)
					end
				end
			end
		end
	end

	for list in swaying do
		if not seen[list] then
			for _, blade in list do
				if blade.ShownX ~= 0 or blade.ShownZ ~= 0 then
					rest(blade)
				end
			end
		end
	end

	swaying = seen

	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end

	debug.profileend()
end

function Grass.Run()
	local tag = Config.Grass.Tag

	CollectionService:GetInstanceAddedSignal(tag):Connect(Field.Add)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(remove)

	for _, part in CollectionService:GetTagged(tag) do
		Field.Add(part)
	end

	RunService.Heartbeat:Connect(step)
end

return Grass
