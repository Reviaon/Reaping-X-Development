--[[@
	**Shot**: a bow or a throw let go
	- Quiet: the archer's best weapon stays one
]]
local Types = require("../Types")

local kind: Types.Kind = {
	Kept = 2, --@ Seconds it can still be heard after it; longer than the slowest mob brain tick (`MobService.Settings.Tiers`)
	Adds = 0.03, --@ Share of a full `Racket` each one adds, times how loud it is
	Alone = 0.6, --@ Share of its loudness when they were quiet before it
}

return kind
