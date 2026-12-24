local Config = require("./Config")
local Sheets = require("./Sheets")
local Types = require("./Types")

local Gusts = {}

local function tint(): Color3
	return Config.Gusts.Color
end

local flock = Sheets.Flock("WindGusts", Config.Gusts.Sheet, tint)

function Gusts.Step(air: Types.Air, delta: number, blowing: boolean)
	Sheets.Step(flock, air, delta, blowing)
end

function Gusts.Count(): number
	return #flock.Live
end

return Gusts
