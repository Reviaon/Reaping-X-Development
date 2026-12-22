--[[@
	**Kindle**: when a shot is burning
	- **`shot.LitAt`** is the second of its flight it burns from: 0 if it was lit on the string, later if it flies through a fire on its way, missing if neither
	- Only shots marked `Flammable` (the weapon's `flammable`) can burn
]]
local Fire = require("../../World/Fire")

local Config = require("./Config")
local Path = require("./Path")

local Kindle = {}

local function caught(shot): number?
	local sources = Fire.Sources()
	if #sources == 0 then return nil end

	local lifetime = shot.MaxRange / shot.Speed
	local t, at = 0, shot.Origin

	while t < lifetime do
		local nextT = math.min(t + Config.Burn.Step, lifetime)
		local to = Path.At(shot, nextT)
		local share = Fire.Crossing(sources, at, to)

		if share then return t + (nextT - t) * share end

		t, at = nextT, to
	end

	return nil
end

function Kindle.Set(shot, lit: boolean)
	shot.LitAt = if not shot.Flammable then nil elseif lit then 0 else caught(shot)
end

function Kindle.Burning(shot, t: number): boolean
	return shot.LitAt ~= nil and t >= shot.LitAt
end

return Kindle
