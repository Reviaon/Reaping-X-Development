return {
	Interval = 0.1, --@ Seconds between looks ahead while it moves
	ProbeScale = 0.5, --@ Look-ahead sphere radius as a share of the body radius
	StepRatio = 0.5, --@ Obstacles lower than this share of its HipHeight are walked over, when `vault.step` is nil
	Walkable = 0.6, --@ A face whose normal points up at least this much is a slope it walks up, not an obstacle
	Sample = 1, --@ Studs between the downward rays that measure the obstacle's top and find the far side
	Inset = 0.25, --@ Studs past the face the first downward ray lands
	Edge = 0.15, --@ The arc's height is solved no closer than this share of the flight to lift-off or touchdown
	MinAirtime = 0.25, --@ Fewest seconds in the air
}
