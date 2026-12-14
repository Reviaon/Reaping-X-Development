local CollectionService = game:GetService("CollectionService")

local Config = require("./Config")

local Sky = {}

local function find(path: { string }): Instance?
	local found: Instance? = workspace

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

local function passes(part: BasePart): boolean
	if part.Transparency >= Config.Sky.SeeThrough then return true end

	for _, tag in Config.Sky.Pass do
		if CollectionService:HasTag(part, tag) then return true end
	end

	return false
end

local function params(): RaycastParams
	local list = {}

	for _, path in Config.Sky.Ignore do
		local found = find(path)

		if found then
			table.insert(list, found)
		end
	end

	local made = RaycastParams.new()
	made.FilterType = Enum.RaycastFilterType.Exclude
	made.FilterDescendantsInstances = list
	made.RespectCanCollide = false
	made.IgnoreWater = true

	return made
end

local function cover(from: Vector3, travel: Vector3, radius: number): RaycastResult?
	local query = params()

	for _ = 1, Config.Sky.Hops do
		local hit = workspace:Spherecast(from, radius, travel, query)
		if not hit then return nil end

		local part = hit.Instance
		if not part:IsA("BasePart") or not passes(part) then return hit end

		query:AddToFilter(part)
	end

	return nil
end

function Sky.Open(body: Vector3): boolean
	local sky = Config.Sky
	return cover(body + Vector3.yAxis * (sky.Shaft + 0.5), Vector3.yAxis * sky.Height, sky.Shaft) == nil
end

function Sky.Hover(body: Vector3): number?
	local sky = Config.Sky
	local top = body + Vector3.yAxis * sky.Height
	local hit = cover(top, Vector3.yAxis * -(sky.Height + sky.Hover), sky.Rotor)
	local highest = if hit then math.max(hit.Position.Y, body.Y) else body.Y
	local hover = math.max(body.Y + sky.Hover, highest + sky.Clearance)

	if hover - body.Y > sky.MaxCable then return nil end

	return hover
end

return Sky
