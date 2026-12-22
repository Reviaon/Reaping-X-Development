local Jloader = require("@game/ReplicatedStorage/JLoader")
local Carrier = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Carrier")

local Config = require("./Config")
local Types = require("./Types")

local Air = {}

function Air.At(point: Vector3): Types.Air
	return {
		Rain = Jloader.GetService("EnvironmentService"):Rain(point),
		Gust = Carrier.Gust(point, workspace:GetServerTimeNow()),
	}
end

function Air.Blows(air: Types.Air): boolean
	return air.Gust >= Config.Weather.Gust
end

function Air.Still(point: Vector3): boolean
	local air = Air.At(point)
	return air.Rain <= 0 and not Air.Blows(air)
end

return Air
