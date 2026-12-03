local Config = require("./Config")
local Types = require("./Types")

local Hits = {}

local pending: { Types.PendingHit } = {}

local function prune()
	local now = os.clock()

	for index = #pending, 1, -1 do
		if now - pending[index].At > Config.ConfirmWindow then
			table.remove(pending, index)
		end
	end
end

function Hits.Reported(weaponId: string, point: Vector2?)
	prune()
	table.insert(pending, { Weapon = weaponId, Point = point, At = os.clock() })
end

function Hits.Take(weaponId: unknown): (boolean, Vector2?)
	prune()

	for index, entry in pending do
		if entry.Weapon == weaponId then
			table.remove(pending, index)
			return true, entry.Point
		end
	end

	return false, nil
end

function Hits.Clear()
	table.clear(pending)
end

return Hits
