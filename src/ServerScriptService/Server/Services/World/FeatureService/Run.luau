local Jloader = require("@game/ReplicatedStorage/JLoader")

local Config = require("./Config")
local Registry = require("./Registry")
local Types = require("./Types")

local Run = {}

local function find(root: Instance, path: { string }): Instance?
	local found: Instance? = root

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

local function rootOf(map: string): Instance?
	local folder = find(workspace, Config.Map)
	return folder and folder:FindFirstChild(map)
end

function Run.Event(arena: string, event: string): number
	local entry = Jloader.GetService("EnvironmentService"):ArenaOf(arena)
	local features = entry and entry.Features
	if not entry or not entry.Map or not features then return 0 end

	local root = rootOf(entry.Map)
	if not root then return 0 end

	local ran = 0

	for name, feature in features do
		if feature.On ~= event then continue end

		local kind = Registry.Find(feature.Kind)
		local target = find(root, feature.Path)

		if not kind then
			warn(`[FeatureService] {arena}.{name}: no kind "{feature.Kind}" in FeatureService.Kinds`)
		elseif not target then
			warn(`[FeatureService] {arena}.{name}: nothing at {table.concat(feature.Path, ".")} in {entry.Map}`)
		else
			local context: Types.Context = { Arena = arena, Name = name, Feature = feature, Root = root, Target = target }
			local ok, problem = pcall(kind.Run, context)

			if ok then
				ran += 1
			else
				warn(`[FeatureService] {arena}.{name} ({feature.Kind}) failed: {problem}`)
			end
		end
	end

	return ran
end

return Run
