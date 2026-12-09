local Attributes = require("@self/Attributes")
local Times = require("@self/Times")
local Types = require("@self/Types")

local EnvironmentLibrary = {
	Attributes = Attributes,
	Times = Times,
}

local function entry(kind: string, name: string?): any
	local folder = script:FindFirstChild(kind)
	local module = folder and name and folder:FindFirstChild(name)
	if not module or not module:IsA("ModuleScript") then return nil end

	return require(module) :: any
end

local function names(kind: string): { string }
	local folder = script:FindFirstChild(kind)
	local list = {}

	for _, module in if folder then folder:GetChildren() else {} do
		if module:IsA("ModuleScript") then
			table.insert(list, module.Name)
		end
	end

	table.sort(list)

	return list
end

function EnvironmentLibrary.Arena(name: string?): Types.Arena?
	return entry("Arenas", name)
end

function EnvironmentLibrary.Zone(name: string?): Types.Zone?
	return entry("Zones", name)
end

function EnvironmentLibrary.Weather(name: string?): Types.Weather?
	return entry("Weathers", name)
end

function EnvironmentLibrary.Weathers(): { string }
	return names("Weathers")
end

function EnvironmentLibrary.Arenas(): { string }
	return names("Arenas")
end

function EnvironmentLibrary.Zones(): { string }
	return names("Zones")
end

function EnvironmentLibrary.At<T>(value: Types.Timed<T>?, time: string?): T?
	if type(value) == "table" and (value :: any)[1] == nil then
		return if time then (value :: any)[time] else nil
	end

	return value :: any
end

return EnvironmentLibrary
