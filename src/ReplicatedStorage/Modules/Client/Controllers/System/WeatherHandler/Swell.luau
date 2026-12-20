local StylizedWater = require("@game/ReplicatedStorage/Utilities/StylizedWater")

local Config = require("./Config")
local Types = require("./Types")

local Swell = {}

local settings: Types.SwellSettings = Config.Swell

function Swell.Start(given: { [string]: any }): boolean
	local merged = table.clone(Config.Swell) :: any

	for key, value in given do
		merged[key] = value
	end

	settings = merged

	return true
end

function Swell.Step(_deltaTime: number, level: number)
	StylizedWater.SetStorm(level * settings.Strength)
end

function Swell.Idle(): boolean
	return true
end

function Swell.Stop()
	StylizedWater.SetStorm(0)
end

return Swell
