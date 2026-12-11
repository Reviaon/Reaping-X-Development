local Config = require("../Config")
local Dodge = require("./Dodge")
local StatusService = require("../../../Character/StatusService")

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

local function targets(params: RaycastParams): { Instance }?
	local live = living()
	if not live or params.FilterType ~= Enum.RaycastFilterType.Exclude then return nil end

	local filter = params.FilterDescendantsInstances
	if blocked(live, filter) then return nil end

	local now = workspace:GetServerTimeNow()
	local include = {}

	for _, model in live:GetChildren() do
		if not Dodge.Dodging(model, now) and not blocked(model, filter) and not StatusService:IsHitImmune(model) then
			table.insert(include, model)
		end
	end

	return if #include > 0 then include else nil
end

local function including(list: { Instance }): RaycastParams
	local body = RaycastParams.new()
	body.FilterType = Enum.RaycastFilterType.Include
	body.FilterDescendantsInstances = list
	body.RespectCanCollide = false

	return body
end

local function thin(a: Vector3, delta: Vector3, models: { Instance }): RaycastResult?
	local body = including(models)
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

local function wide(a: Vector3, delta: Vector3, models: { Instance }, radius: number): RaycastResult?
	local limbs = {}

	for _, model in models do
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") and not Config.PassThrough[part.Name] and part.Transparency < 1 then
				table.insert(limbs, part)
			end
		end
	end

	if #limbs == 0 then return nil end

	return workspace:Spherecast(a, radius, delta, including(limbs))
end

function Bodies.Owner(instance: Instance): Model?
	local live = living()
	if not live or not instance:IsDescendantOf(live) then return nil end

	local model = instance

	while model.Parent and model.Parent ~= live do
		model = model.Parent
	end

	return if model:IsA("Model") then model else nil
end

function Bodies.Immune(instance: Instance): Model?
	local model = Bodies.Owner(instance)
	return if model and StatusService:IsHitImmune(model) then model else nil
end

function Bodies.Cast(a: Vector3, delta: Vector3, params: RaycastParams, radius: number?): RaycastResult?
	local models = targets(params)
	if not models or delta.Magnitude < 1e-4 then return nil end

	local hit = thin(a, delta, models)
	if hit or not radius or radius <= 0 then return hit end

	return wide(a, delta, models, radius)
end

return Bodies
