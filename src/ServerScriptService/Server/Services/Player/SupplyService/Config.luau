local Types = require("./Types")

return {
	Redraw = 0.45, --@ Seconds after throwing one off a stack that the hand is empty, until the next is in it
	RigPart = "RigPart", --@ Attribute on the parts of whatever is in the hand (`ServerController`)

	Scatter = { --@ Laid over an arena as players come near (`Supplies` in its `EnvironmentLibrary` entry)
		Every = 0.5, --@ Seconds between looks
		Cell = 64, --@ Studs a side of the squares the arena is laid out in
		Show = 170, --@ Studs from a player a square's supplies are laid out,
		Hide = 230, --@ and taken up again. Whatever was picked up out of it stays gone
		Most = 4, --@ Squares laid out in one look, the nearest first
		Tall = 600, --@ Studs up and down a square is searched for what its supplies lie by
		Tries = 6, --@ Places tried for each one
		Over = 14, --@ Studs above what it lies by that the ground is looked for from,
		Depth = 260, --@ and down from there
		Level = 0.82, --@ Least up share of the ground's normal it stays put on
	},
} :: Types.Config
