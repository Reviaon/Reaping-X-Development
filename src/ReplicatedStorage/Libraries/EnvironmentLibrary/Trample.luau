local Types = require("./Types")

return {
	Speed = 18, --@ Studs a second along the ground a character must move to flatten grass; walking (10) and crouching leave none, sprinting (30) does
	Radius = 4, --@ Studs from the feet to a tuft's base within which it's flattened
	Height = 4, --@ Studs above or below the feet a tuft's base may be
} :: Types.Trample
