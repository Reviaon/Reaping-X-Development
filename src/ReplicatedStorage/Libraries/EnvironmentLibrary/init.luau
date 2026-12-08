--[[@
	**EnvironmentLibrary**: the times of day and the arenas, shared by `EnvironmentService` and `EnvironmentHandler`
	- `Times`: the bands the clock turns through
	- `Arenas/<Name>`: one module per arena, looked up by name with `Arena`
	- `Attributes`: the Workspace attributes the server writes and every client reads
]]
local Attributes = require("@self/Attributes")
local Times = require("@self/Times")
local Types = require("@self/Types")

local EnvironmentLibrary = {
	Attributes = Attributes,
	Times = Times,
}

function EnvironmentLibrary.Arena(name: string?): Types.Arena?
	local module = name and script.Arenas:FindFirstChild(name)
	if not module or not module:IsA("ModuleScript") then return nil end

	return require(module) :: any
end

function EnvironmentLibrary.Arenas(): { string }
	local names = {}

	for _, module in script.Arenas:GetChildren() do
		if module:IsA("ModuleScript") then
			table.insert(names, module.Name)
		end
	end

	table.sort(names)

	return names
end

return EnvironmentLibrary
