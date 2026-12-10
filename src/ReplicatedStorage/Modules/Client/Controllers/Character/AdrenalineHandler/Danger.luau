local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require("./Config")

local Danger = {}

local MobLibrary = ReplicatedStorage:WaitForChild("Libraries"):WaitForChild("MobLibrary")

local hostile: { [string]: boolean } = {}

local function isHostile(name: string): boolean
	local known = hostile[name]
	if known ~= nil then return known end

	local module = MobLibrary:FindFirstChild(name)
	local ok, entry = pcall(function()
		return if module then require(module) else nil
	end)

	local tree = if ok and typeof(entry) == "table" and typeof(entry.tree) == "string" then entry.tree else Config.DefaultTree
	hostile[name] = not Config.CalmTrees[tree]

	return hostile[name]
end

local function live(): Instance?
	local found: Instance? = workspace

	for _, segment in Config.Live do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

local function closeness(distance: number, far: number): number
	return 1 - math.clamp((distance - Config.Near) / (far - Config.Near), 0, 1)
end

function Danger.Threat(root: BasePart, id: string?): number
	local folder = live()
	if not folder then return 0 end

	local calm = 1

	for _, model in folder:GetChildren() do
		local name = model:GetAttribute(Config.MobAttribute)
		if typeof(name) ~= "string" or not isHostile(name) then continue end

		local humanoid = model:FindFirstChildOfClass("Humanoid")
		local body = model:FindFirstChild("HumanoidRootPart") or (model :: Model).PrimaryPart
		if not humanoid or humanoid.Health <= 0 or not body or not body:IsA("BasePart") then continue end

		local hunting = id ~= nil and model:GetAttribute(Config.TargetAttribute) == id
		local far = if hunting then Config.Far.Hunting else Config.Far.Unaware
		local share = if hunting then 1 else Config.UnawareShare

		calm *= 1 - closeness((body.Position - root.Position).Magnitude, far) * share
	end

	return 1 - calm
end

function Danger.Hurt(humanoid: Humanoid): number
	if humanoid.MaxHealth <= 0 then return 0 end

	local lost = 1 - humanoid.Health / humanoid.MaxHealth
	return math.clamp((lost - Config.HurtStart) / (1 - Config.HurtStart), 0, 1) * Config.HurtShare
end

function Danger.Level(root: BasePart, humanoid: Humanoid, id: string?): number
	if humanoid.Health <= 0 then return 0 end

	return 1 - (1 - Danger.Threat(root, id)) * (1 - Danger.Hurt(humanoid))
end

return Danger
