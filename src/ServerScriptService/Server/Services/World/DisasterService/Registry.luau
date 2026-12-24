local Types = require("./Types")

local Registry = {}

local kinds = script.Parent:WaitForChild("Kinds")

function Registry.Find(name: string): Types.Kind?
	local module = kinds:FindFirstChild(name)
	if not module or not module:IsA("ModuleScript") then return nil end

	local loaded, kind = pcall(require, module)

	if not loaded then
		warn(`[DisasterService] Kind "{name}" failed to load: {kind}`)
		return nil
	end

	return kind
end

function Registry.Each(visit: (Types.Kind) -> ())
	for _, module in kinds:GetChildren() do
		local kind = Registry.Find(module.Name)

		if kind then
			visit(kind)
		end
	end
end

return Registry
