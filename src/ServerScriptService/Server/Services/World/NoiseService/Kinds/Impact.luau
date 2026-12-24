--[[@
	**Impact**: a shot or a thrown weapon coming down
	- Nobody's: it leads a listener to where it landed
]]
local Types = require("../Types")

local kind: Types.Kind = {
	Kept = 2.5, --@ Seconds it can still be heard after it; longer than the slowest mob brain tick (`MobService.Settings.Tiers`)
}

return kind
