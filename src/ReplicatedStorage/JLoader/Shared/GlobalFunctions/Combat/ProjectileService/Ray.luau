local Config = require("./Config")

local Ray = {}

local function living(): Instance?
	local world = workspace:FindFirstChild("World")
	return world and world:FindFirstChild(Config.Bodies.Folder)
end

function Ray.Dodging(model: Instance?, at: number, lead: number?): boolean
	if not model then return false end

	local from = model:GetAttribute(Config.Dodge.From)
	local untilTime = model:GetAttribute(Config.Dodge.Until)

	if typeof(from) ~= "number" or typeof(untilTime) ~= "number" then return false end

	return at >= from + (lead or 0) and at <= untilTime
end

local function dodger(instance: Instance): Model?
	local now = workspace:GetServerTimeNow()
	local current = instance.Parent

	while current and current ~= workspace do
		if current:IsA("Model") and Ray.Dodging(current, now) then
			return current
		end

		current = current.Parent
	end

	return nil
end

local function world(a: Vector3, delta: Vector3, params: RaycastParams): RaycastResult?
	local result = workspace:Raycast(a, delta, params)
	local passes = 0

	while result and passes < Config.MaxPasses do
		local through = if Config.PassThrough[result.Instance.Name] then result.Instance else dodger(result.Instance)
		if not through then break end

		params:AddToFilter(through)
		result = workspace:Raycast(a, delta, params)
		passes += 1
	end

	return result
end

local function blocked(model: Instance, filter: { Instance }): boolean
	for _, instance in filter do
		if model == instance or model:IsDescendantOf(instance) then return true end
	end

	return false
end

local function bodyParams(params: RaycastParams): RaycastParams?
	local live = living()
	if not live or params.FilterType ~= Enum.RaycastFilterType.Exclude then return nil end

	local filter = params.FilterDescendantsInstances
	if blocked(live, filter) then return nil end

	local now = workspace:GetServerTimeNow()
	local include = {}

	for _, model in live:GetChildren() do
		if not Ray.Dodging(model, now) and not blocked(model, filter) then
			table.insert(include, model)
		end
	end

	if #include == 0 then return nil end

	local body = RaycastParams.new()
	body.FilterType = Enum.RaycastFilterType.Include
	body.FilterDescendantsInstances = include
	body.RespectCanCollide = false

	return body
end

local function bodies(a: Vector3, delta: Vector3, params: RaycastParams): RaycastResult?
	local body = bodyParams(params)
	if not body or delta.Magnitude < 1e-4 then return nil end

	local finish = a + delta
	local along = delta.Unit
	local from = a

	for _ = 0, Config.MaxPasses do
		local result = workspace:Raycast(from, finish - from, body)
		if not result or not Config.PassThrough[result.Instance.Name] then return result end

		from = result.Position + along * Config.Bodies.Skin
		if (finish - from):Dot(along) <= 0 then return nil end
	end

	return nil
end

function Ray.Cast(a: Vector3, delta: Vector3, params: RaycastParams): RaycastResult?
	local solid = world(a, delta, params)
	local body = bodies(a, delta, params)

	if solid and body then
		return if (body.Position - a).Magnitude < (solid.Position - a).Magnitude then body else solid
	end

	return solid or body
end

return Ray
