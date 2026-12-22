local Types = require("./Types")

return {
	OrderAttribute = "Order", --@ Number attribute on a room setting its place in the order tributes fill them (else by X, then Z)
	Source = "Opening", --@ StatusService source for the held status
	StreamTimeout = 5, --@ Seconds to wait for a tribute's client to stream in their room before moving them there
	SeatTimeout = 8, --@ Seconds after which the scene starts without a tribute who still isn't placed
	Wait = 3, --@ Seconds everyone stands in their room before the glass starts closing
	Arrive = 1, --@ Seconds held at the top before the tributes are let go
} :: Types.Config
