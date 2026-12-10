local Types = require("./Types")

return {
	Speed = 4, --@ Studs a second along the ground a character must move to flatten grass; walking does (Jae), standing and shuffling don't
	Footprint = 0.5, --@ Share of a tuft's half-width either way that counts as standing on it; only feet on the tuft flatten it, passing beside it only sways it
	Height = 4, --@ Studs above or below the tuft's base the feet may be
	Reach = 5, --@ Most studs from a tuft's centre its footprint can reach, so lookups only search nearby cells
} :: Types.Trample
