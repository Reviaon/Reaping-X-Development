local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))

local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")

local Config = require("./Config")
local Flatten = require("./Flatten")
local Sky = require("./Sky")
local Types = require("./Types")

local Grass = {}

local Attributes = EnvironmentLibrary.Attributes
local Trampling = EnvironmentLibrary.Trample

local blades: { [BasePart]: Types.Blade } = {}
local cells: { [Vector3]: { Types.Blade } } = {}
local swaying: { [{ Types.Blade }]: boolean } = {}
local parts: { BasePart } = {}
local frames: { CFrame } = {}
local clock = 0

local function cellOf(x: number, z: number): Vector3
	return Vector3.new(math.floor(x / Config.Grass.Cell), 0, math.floor(z / Config.Grass.Cell))
end

local function add(part: Instance)
	if not part:IsA("BasePart") or blades[part] or not part:IsDescendantOf(workspace) then return end

	local rest = part.CFrame
	local base = Vector3.new(rest.X, rest.Y - part.Size.Y / 2, rest.Z)
	local key = cellOf(base.X, base.Z)
	local look = part:FindFirstChildOfClass("SurfaceAppearance")
	local blade: Types.Blade = {
		Part = part,
		Rest = rest,
		Base = base,
		Local = CFrame.new(base):ToObjectSpace(rest),
		Phase = math.random() * math.pi * 2,
		Bend = 0.75 + math.random() * 0.5,
		Key = key,
		PushX = 0,
		PushZ = 0,
		ShownX = 0,
		ShownZ = 0,
		Size = part.Size,
		Turn = rest.Rotation,
		Look = look,
		Tint = if look then look.Color else part.Color,
		Squash = 0,
		Since = 0,
		Watching = nil,
	}

	if not Config.Grass.Shadows then
		part.CastShadow = false
	end

	blades[part] = blade
	cells[key] = cells[key] or {}
	table.insert(cells[key], blade)
	Flatten.Watch(blade)
end

local function remove(part: Instance)
	if not part:IsA("BasePart") then return end

	local blade = blades[part]
	if not blade then return end

	blades[part] = nil
	Flatten.Forget(blade)

	local list = cells[blade.Key]
	local index = list and table.find(list, blade)

	if list and index then
		list[index] = list[#list]
		list[#list] = nil

		if #list == 0 then
			cells[blade.Key] = nil
			swaying[list] = nil
		end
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

local function focus(): (Vector3?, number)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")

	if root and root:IsA("BasePart") then
		local hip = if humanoid then humanoid.HipHeight else 2

		return root.Position, root.Position.Y - root.Size.Y / 2 - hip
	end

	local camera = workspace.CurrentCamera

	return if camera then camera.CFrame.Position else nil, -math.huge
end

local function rest(blade: Types.Blade)
	blade.PushX, blade.PushZ = 0, 0
	blade.ShownX, blade.ShownZ = 0, 0
	table.insert(parts, blade.Part)
	table.insert(frames, blade.Rest)
end

local function bend(blade: Types.Blade, lean: number, direction: Vector3, axis: Vector3, at: Vector3, feet: number, give: number, back: number, reach: number)
	local settings = Config.Grass
	local base = blade.Base
	local ox, oz = base.X - at.X, base.Z - at.Z
	local away = math.sqrt(ox * ox + oz * oz)
	local edge = math.clamp((reach - away) / math.max(settings.Fade, 0.01), 0, 1)
	local wantX, wantZ = 0, 0

	if away < settings.PushRadius and away > 1e-3 and math.abs(base.Y - feet) <= settings.PushHeight then
		local share = (1 - away / settings.PushRadius) / away
		wantX, wantZ = ox * share, oz * share
	end

	local t = if wantX ~= 0 or wantZ ~= 0 then give else back
	local px = blade.PushX + (wantX - blade.PushX) * t
	local pz = blade.PushZ + (wantZ - blade.PushZ) * t
	blade.PushX, blade.PushZ = px, pz

	local pushed = math.min(math.sqrt(px * px + pz * pz), 1)
	local swing = math.sin(clock + (base.X * axis.X + base.Z * axis.Z) * settings.Wave + blade.Phase)
	local idle = lean * (settings.Bias + (1 - settings.Bias) * swing) * (1 - pushed) * blade.Bend * edge * (1 - blade.Squash)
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

local function press(now: number)
	local character = Players.LocalPlayer.Character
	local feet = character and EnvironmentLibrary.Feet(character)
	if not feet then return end

	local radius = Trampling.Radius
	local span = math.ceil(radius / Config.Grass.Cell)
	local centre = cellOf(feet.X, feet.Z)

	for dx = -span, span do
		for dz = -span, span do
			for _, blade in cells[centre + Vector3.new(dx, 0, dz)] or {} do
				local ox = blade.Base.X - feet.X
				local oz = blade.Base.Z - feet.Z

				if ox * ox + oz * oz <= radius * radius and math.abs(blade.Base.Y - feet.Y) <= Trampling.Height then
					Flatten.Press(blade, now)
				end
			end
		end
	end
end

local function step(delta: number)
	local at, feet = focus()
	if not at then return end

	debug.profilebegin("GrassSway")

	local settings = Config.Grass
	local lean, rate, direction = wind()
	local axis = Sky.Heading()
	local reach = settings.Reach * Jloader.GlobalFunctions.Detail.Lerp(settings.Least, 1)
	local give = 1 - math.exp(-settings.Give * delta)
	local back = 1 - math.exp(-delta / math.max(settings.Return, 0.01))
	local span = math.ceil(reach / settings.Cell)
	local centre = cellOf(at.X, at.Z)
	local seen: { [{ Types.Blade }]: boolean } = {}

	local now = workspace:GetServerTimeNow()

	clock += delta * rate
	press(now)
	Flatten.Step(now)
	table.clear(parts)
	table.clear(frames)

	for dx = -span, span do
		for dz = -span, span do
			local list = cells[centre + Vector3.new(dx, 0, dz)]

			if list then
				for _, blade in list do
					local ox, oz = blade.Base.X - at.X, blade.Base.Z - at.Z

					if ox * ox + oz * oz <= reach * reach then
						seen[list] = true
						bend(blade, lean, direction, axis, at, feet, give, back, reach)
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

	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(remove)

	for _, part in CollectionService:GetTagged(tag) do
		add(part)
	end

	RunService.Heartbeat:Connect(step)
end

return Grass
