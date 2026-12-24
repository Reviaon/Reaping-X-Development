local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require("./Config")
local Types = require("./Types")

local Library = {}

local specs: { [string]: Types.Spec }? = nil

local function follow(root: Instance, path: { string }): Instance?
	local found: Instance? = root

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

local function resolve(name: string, entry: Types.Entry): Types.Spec
	local defaults = Config.Defaults

	return {
		Name = name,
		Label = entry.Label or name,
		Model = entry.Model or name,
		Icon = entry.Icon,
		Range = entry.Range or defaults.Range,
		MaxSlope = entry.MaxSlope or defaults.MaxSlope,
		Clearance = entry.Clearance or defaults.Clearance,
		Inset = entry.Inset or defaults.Inset,
		Facing = entry.Facing or defaults.Facing,
		Sink = entry.Sink or defaults.Sink,
		Fuel = entry.Fuel,
		Signal = entry.Signal,
	}
end

local function gather(): { [string]: Types.Spec }
	if specs then return specs end

	local found: { [string]: Types.Spec } = {}
	specs = found

	local library: Instance = ReplicatedStorage

	for _, segment in Config.Library do
		library = library:WaitForChild(segment)
	end

	for _, module in library:GetChildren() do
		if not module:IsA("ModuleScript") then continue end

		local loaded, entry = pcall(require, module)

		if loaded and typeof(entry) == "table" then
			found[module.Name] = resolve(module.Name, entry :: Types.Entry)
		else
			warn(`[PlacementRules] "{module:GetFullName()}" failed to load: {entry}`)
		end
	end

	return found
end

function Library.Spec(name: string): Types.Spec?
	return gather()[name]
end

function Library.Names(): { string }
	local names: { string } = {}

	for name in gather() do
		table.insert(names, name)
	end

	table.sort(names)

	return names
end

function Library.Sink(model: Instance): number
	for _, spec in gather() do
		if spec.Model == model.Name then return spec.Sink end
	end

	return 0
end

function Library.Template(name: string): Model?
	local spec = Library.Spec(name)
	local folder = spec and follow(ReplicatedStorage, Config.Models)
	local model = folder and spec and folder:FindFirstChild(spec.Model)

	return if model and model:IsA("Model") then model else nil
end

return Library
