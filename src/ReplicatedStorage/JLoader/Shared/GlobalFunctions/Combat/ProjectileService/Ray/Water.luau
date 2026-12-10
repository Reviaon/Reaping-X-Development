local Water = require("../../../World/Water")
local Config = require("../Config")

local Entry = {}

function Entry.Find(a: Vector3, b: Vector3): (Vector3?, number, BasePart?)
	local best: Vector3?, bestShare, bestPart = nil, 1, nil

	for _, part in Water.Parts() do
		local top = Water.Top(part)
		if not top then continue end

		local over = (a - top.Centre):Dot(top.Normal)
		local under = (b - top.Centre):Dot(top.Normal)
		if over < 0 or under >= 0 then continue end

		local share = over / (over - under)
		if best and share >= bestShare then continue end

		local point = a:Lerp(b, share)

		if Water.At(point - top.Normal * Config.Water.Probe, 0) then
			best, bestShare, bestPart = point, share, part
		end
	end

	return best, bestShare, bestPart
end

return Entry
