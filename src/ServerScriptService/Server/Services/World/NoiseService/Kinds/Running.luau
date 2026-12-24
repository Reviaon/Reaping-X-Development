--[[@
	**Running**: a player running
	- Built up by `Racket`: a short dash is barely heard, a long one gives them away
]]
local Types = require("../Types")

local kind: Types.Kind = {
	Kept = 1.6, --@ Seconds it can still be heard after it; longer than the slowest mob brain tick (`MobService.Settings.Tiers`)
	Adds = 0.022, --@ Share of a full `Racket` each one adds, times how loud it is
	Alone = 0.3, --@ Share of its loudness when they were quiet before it
}

return kind
