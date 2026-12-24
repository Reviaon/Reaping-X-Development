local Types = require("./Types")

return {
	Speed = 38, --@ Studs a second fronts cross the ground; one speed in any weather, since changing it would jump the whole field
	Length = 120, --@ Studs along the wind one cell of gusts takes; fronts come about this far apart
	Width = 170, --@ Studs across the wind; wider than long, so a gust arrives as a front rather than a blob
	Low = -0.1, --@ Noise value a gust starts at; higher leaves longer lulls between them
	High = 0.34, --@ Noise value it is at full strength at
	Seed = 41.7, --@ Where in the noise fronts are read; the same on every client
	Period = 256, --@ Cells the clock wraps at: Luau's noise repeats here, so nothing jumps
	Edge = 24, --@ Studs outside a shelter over which gusts come back to full
} :: Types.Config
