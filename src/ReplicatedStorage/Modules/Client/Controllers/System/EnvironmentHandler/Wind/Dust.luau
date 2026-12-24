local Config = require("./Config")
local Probe = require("./Probe")
local Sheets = require("./Sheets")
local Types = require("./Types")

local Dust = {}

local function pale(floor: Types.Floor): Color3?
	local settings = Config.Dust
	local hit = Probe.Bare(floor)
	if not hit or Config.Dirt.Loose[hit.Material] then return nil end

	local look = Probe.Look(hit)
	if not look then return settings.Unread end

	return if settings.Skip[hit.Material] then nil else look:Lerp(Color3.new(1, 1, 1), settings.Pale)
end

local flock = Sheets.Flock("WindDust", Config.Dust.Sheet, pale)

function Dust.Step(air: Types.Air, delta: number, blowing: boolean)
	Sheets.Step(flock, air, delta, blowing)
end

function Dust.Count(): number
	return #flock.Live
end

return Dust
