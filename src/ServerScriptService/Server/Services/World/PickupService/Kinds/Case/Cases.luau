local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PickupTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/PickupRules/Types")

local Config = require("../../Config")

local Cases = {}

local found: { [string]: PickupTypes.Case }? = nil

local function follow(path: { string }): Instance?
	local at: Instance? = ReplicatedStorage

	for _, segment in path do
		at = at and at:FindFirstChild(segment)
	end

	return at
end

local function gather(): { [string]: PickupTypes.Case }
	if found then return found end

	local cases: { [string]: PickupTypes.Case } = {}
	found = cases

	local library = follow(Config.Case.Library)
	if not library then return cases end

	for _, module in library:GetChildren() do
		if not module:IsA("ModuleScript") then continue end

		local loaded, case = pcall(require, module)

		if loaded and typeof(case) == "table" then
			cases[module.Name] = case :: PickupTypes.Case
		else
			warn(`[PickupService] Case "{module:GetFullName()}" failed to load: {case}`)
		end
	end

	return cases
end

function Cases.Find(name: string): PickupTypes.Case?
	return gather()[name]
end

function Cases.Model(name: string): Model?
	local case = Cases.Find(name)
	local folder = follow(Config.Case.Models)
	local model = case and folder and folder:FindFirstChild(case.Model or name)

	return if model and model:IsA("Model") then model else nil
end

function Cases.Names(): { string }
	local names: { string } = {}

	for name in gather() do
		if Cases.Model(name) then
			table.insert(names, name)
		end
	end

	return names
end

return Cases
