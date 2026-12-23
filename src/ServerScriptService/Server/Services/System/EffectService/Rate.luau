local Config = require("./Config")
local Types = require("./Types")

local Rate = {}

local buckets: { [Player]: Types.Bucket } = {}

function Rate.Take(player: Player): boolean
	if not player.Parent then return false end

	local limit = Config.Rate
	local now = os.clock()
	local bucket = buckets[player] or { Left = limit.Burst, At = now }

	buckets[player] = bucket
	bucket.Left = math.min(limit.Burst, bucket.Left + (now - bucket.At) * limit.PerSecond)
	bucket.At = now

	if bucket.Left < 1 then return false end

	bucket.Left -= 1

	return true
end

function Rate.Forget(player: Player)
	buckets[player] = nil
end

return Rate
