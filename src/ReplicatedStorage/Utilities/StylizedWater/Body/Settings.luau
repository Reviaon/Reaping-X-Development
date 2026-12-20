local Config = require("../Config")
local Types = require("../Types")

local Settings = {}

local function merge(target: { [string]: any }, source: { [string]: any })
	for key, value in source do
		if Config[key] ~= nil and typeof(value) == typeof(Config[key]) then
			target[key] = value
		end
	end
end

function Settings.Preset(name: string): { [string]: any }?
	local module = script.Parent.Parent.Presets:FindFirstChild(name)
	return if module and module:IsA("ModuleScript") then require(module) :: any else nil
end

function Settings.Resolve(part: BasePart?, overrides: { [string]: any }?): Types.Settings
	local resolved = table.clone(Config) :: { [string]: any }
	local presetName = (overrides and overrides.Preset) or (part and part:GetAttribute("Preset")) or Config.Preset
	local preset = Settings.Preset(presetName)
	if preset then
		merge(resolved, preset)
	end
	if part then
		merge(resolved, part:GetAttributes())
	end
	if overrides then
		merge(resolved, overrides)
	end
	resolved.Preset = presetName
	return resolved :: Types.Settings
end

return Settings

