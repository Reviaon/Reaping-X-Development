local Types = require("./Types")

local Registry = {}

local kinds = script.Parent:WaitForChild("Kinds")

function Registry.Find(name: string): Types.Kind?
	local module = kinds:FindFirstChild(name)
	if not module or not module:IsA("ModuleScript") then return nil end

	local loaded, kind = pcall(require, module)

	if not loaded then
		warn(`[PickupService] Kind "{name}" failed to load: {kind}`)
		return nil
	end

	return kind
end

function Registry.Kinds(): { string }
	local names: { string } = {}

	for _, module in kinds:GetChildren() do
		if module:IsA("ModuleScript") then
			table.insert(names, module.Name)
		end
	end

	table.sort(names)

	return names
end

return Registry
