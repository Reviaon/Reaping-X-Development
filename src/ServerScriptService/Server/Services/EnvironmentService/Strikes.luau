local CollectionService = game:GetService("CollectionService")

local EnvironmentTypes = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary/Types")

local Config = require("./Config")
local Exposure = require("./Exposure")
local Weather = require("./Weather")

local Strikes = {}

type Fire = (position: Vector3, normal: Vector3, water: boolean) -> ()

local due = 0

local function find(path: { string }): Instance?
	local found: Instance? = workspace

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

local function gap(plan: EnvironmentTypes.Strikes): number
	local low, high = plan.Every[1], plan.Every[2] or plan.Every[1]

	return low + math.random() * (high - low)
end

local function target(): BasePart?
	local live = find(Config.Live)
	local roots: { BasePart } = {}

	for _, character in if live then live:GetChildren() else {} do
		local root = character:FindFirstChild("HumanoidRootPart")
		local humanoid = character:FindFirstChildOfClass("Humanoid")

		if root and root:IsA("BasePart") and humanoid and humanoid.Health > 0 then
			table.insert(roots, root)
		end
	end

	return if #roots > 0 then roots[math.random(#roots)] else nil
end

local function waters(): RaycastParams?
	local parts: { Instance } = {}

	for _, part in CollectionService:GetTagged(Config.WaterTag) do
		if part:IsA("BasePart") and part:IsDescendantOf(workspace) then
			table.insert(parts, part)
		end
	end

	if #parts == 0 then return nil end

	local made = RaycastParams.new()
	made.FilterType = Enum.RaycastFilterType.Include
	made.FilterDescendantsInstances = parts
	made.RespectCanCollide = false

	return made
end

function Strikes.Aim(around: Vector3, plan: EnvironmentTypes.Strikes): (RaycastResult?, boolean)
	local angle = math.random() * math.pi * 2
	local reach = plan.Near + (plan.Radius - plan.Near) * math.sqrt(math.random())
	local top = around + Vector3.new(math.cos(angle) * reach, Config.StrikeHeight, math.sin(angle) * reach)
	local down = Vector3.new(0, -Config.StrikeHeight * 2, 0)

	local hit = workspace:Raycast(top, down, Exposure.Params())
	local wet = waters()
	local surface = wet and workspace:Raycast(top, down, wet)

	if surface and (not hit or surface.Distance < hit.Distance) then
		return surface, true
	end

	return hit, false
end

function Strikes.Strike(fire: Fire, around: Vector3?): boolean
	local entry = Weather.Entry()
	local plan = entry and entry.Strikes
	if not plan then return false end

	local root = if around then nil else target()
	local centre = around or (root and root.Position)
	if not centre then return false end

	local hit, water = Strikes.Aim(centre, plan)
	if not hit then return false end

	fire(hit.Position, hit.Normal, water)

	return true
end

function Strikes.Run(fire: Fire)
	while true do
		local entry = Weather.Entry()
		local plan = entry and entry.Strikes
		local now = os.clock()

		if not plan then
			due = 0
		elseif due == 0 then
			due = now + gap(plan)
		elseif now >= due then
			due = now + gap(plan)
			Strikes.Strike(fire)
		end

		task.wait(Config.WeatherPoll)
	end
end

return Strikes
