local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require("./Config")
local Types = require("./Types")

local Rules = {}

local rules: { [string]: Types.Rule }? = nil

local function find(root: Instance, path: { string }): Instance?
	local found: Instance? = root

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

local function build(): { [string]: Types.Rule }
	local built = table.clone(Config.Effects)
	local library = find(ReplicatedStorage, Config.Library)

	for path, rule in Config.Folders do
		local folder = library and find(library, string.split(path, "."))

		if not folder then
			warn(`[EffectService] No {path} folder of effects, so clients can't relay any from it`)
			continue
		end

		for _, module in folder:GetChildren() do
			if module:IsA("ModuleScript") then
				built[`{path}.{module.Name}`] = rule
			end
		end
	end

	return built
end

function Rules.For(path: string): Types.Rule?
	local known = rules or build()
	rules = known

	return known[path]
end

return Rules
