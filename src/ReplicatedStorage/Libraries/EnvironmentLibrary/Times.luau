local Types = require("./Types")

return {
	Day = { From = 6, To = 19, Order = 1 },
	Night = { From = 19, To = 6, Order = 2 },
} :: { [string]: Types.Time }
