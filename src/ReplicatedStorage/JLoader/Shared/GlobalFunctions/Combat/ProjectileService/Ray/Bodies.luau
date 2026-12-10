local Config = require("../Config")
local Dodge = require("./Dodge")

local Bodies = {}

local function living(): Instance?
	local world = workspace:FindFirstChild("World")
	return world and world:FindFirstChild(Config.Bodies.Folder)
end

local function blocked(model: Instance, filter: { Instance }): boolean
	for _, instance in filter do
		if model == instance or model:IsDescendantOf(instance) then return true end
	end

	return false
end

local function paramsFor(params: RaycastParams): RaycastParams?
	local live = living()
	if not live or params.FilterType ~= Enum.RaycastFilterType.Exclude then return nil end

	local filter = params.FilterDescendantsInstances
	if blocked(live, filter) then return nil end

	local now = workspace:GetServerTimeNow()
	local include = {}

	for _, model in live:GetChildren() do
		if not Dodge.Dodging(model, now) and not blocked(model, filter) then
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

function Bodies.Cast(a: Vector3, delta: Vector3, params: RaycastParams): RaycastResult?
	local body = paramsFor(params)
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

return Bodies
