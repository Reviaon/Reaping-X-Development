--[[@
	**Landing config**: how shots land, and when what they leave falls to the ground
]]
local Types = require("./Types")

return {
	Unstickable = { --@ Under Workspace; a landing shot passes through anything in these
		{ "World", "Live" },
		{ "World", "Corpses" },
		{ "World", "Visuals" },
	},

	Step = 1 / 30, --@ Seconds of flight each landing raycast covers
	MaxFlight = 8, --@ Seconds a shot is followed, past its `max_range`, so one that flies out of sight still comes down somewhere
	Settle = 0.5, --@ Seconds after landing before it can be picked up, so the shooter's hit report arrives first
	Sink = 1.3, --@ Seconds after going into water before it lies on the bottom; each client's copy fades out under the surface in about this time

	LodgeTime = 10, --@ Seconds it stays in a living victim before it falls beside them, unless its drop gives a `LodgeTime`
	DeathDelay = 1.5, --@ Most seconds after its victim dies that it falls
	Scatter = 1.5, --@ Most studs to the side one falling from a body lands

	MaxHeight = 8, --@ Studs above the ground a `Kept` drop may stay stuck; any higher and it falls after its `LodgeTime`
	Clearance = 3.5, --@ Studs out from a surface the ground under one stuck in it is looked for
} :: Types.Config
