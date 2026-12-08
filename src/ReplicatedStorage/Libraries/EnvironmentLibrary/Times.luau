--[[@
	**Times of day**: the bands the clock turns through, read by `DayClock`
	- A band runs from `From` to `To` (hours, 0 to 24); `To` below `From` wraps past midnight
	- Where bands overlap, the lower `Order` wins
	- Every lighting set in `Storage.Lighting` holds one preset per band, named after it
	- A new band (Dawn, Dusk) is a line here and a preset in each set
]]
local Types = require("./Types")

return {
	Day = { From = 6, To = 19, Order = 1 },
	Night = { From = 19, To = 6, Order = 2 },
} :: { [string]: Types.Time }
