--[[@
	**Racket**: how much noise each player has been making lately, from 0 to 1
	- **Every noise of theirs adds to it**, whatever its kind, by that kind's `Adds`: running, fighting and falling all build the same one
	- **It carries their next noise further:** a kind with `Alone` is only that share as loud when they were quiet before it
	- **It dies down** `Hold` seconds after the last of it, over `Fades` seconds
]]
local Config = require("./Config")

local Racket = {}

local made: { [Model]: { Level: number, At: number } } = setmetatable({}, { __mode = "k" }) :: any

function Racket.Of(source: Model): number
	local last = made[source]
	if not last then return 0 end

	local quiet = math.max(os.clock() - last.At - Config.Racket.Hold, 0)

	return math.max(last.Level - quiet / Config.Racket.Fades, 0)
end

function Racket.Add(source: Model, amount: number): number
	local level = math.min(Racket.Of(source) + amount, 1)

	made[source] = { Level = level, At = os.clock() }

	return level
end

return Racket
