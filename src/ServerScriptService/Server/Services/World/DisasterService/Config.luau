local Types = require("./Types")

return {
	Poll = 0.1, --@ Seconds between steps of a disaster
	Retry = 5, --@ Seconds before looking again when one can't strike: rain, a closing border, nobody left
	Shell = 60, --@ Studs inside the border one has to start
	Empty = 1100, --@ Studs from the centre one starts in a sector with nobody in it
} :: Types.Config
