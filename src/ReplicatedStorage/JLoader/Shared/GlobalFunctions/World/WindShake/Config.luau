local Types = require("./Types")

return {
	License = "WindShake by boatbomber and CloneTrooper1019 (MIT), ported through UFG", --@ Kept with the code, as the MIT licence asks
	VoxelSize = 50, --@ Studs per spatial bucket; only buckets inside the camera's view out to the reach are visited
	Amplitude = 0.2, --@ Radians of lean at a power of 1
	Frequency = 0.1, --@ Radians a second the swing moves per unit of speed
	Bias = 0.4, --@ Share of the lean held steady, the rest swinging, so leaves bend with the wind rather than about upright
	Wave = 0.06, --@ Swing phase per stud along the steady heading, so gusts roll across the canopy
	Flutter = 0.35, --@ Share of the lean a part also rocks across the wind
	FlutterRate = 1.7, --@ How much faster the rock runs than the swing
	Shift = 1.5, --@ Studs a part drifts along the wind per radian of lean
	Fade = 20, --@ Studs at the edge of a class's reach over which the lean fades out, so a part crossing it doesn't pop
	Step = 0.05, --@ Degrees of view a part's edge must move before it's moved again; each move costs a render update
	Near = 10, --@ Studs closer than which `Step` stops shrinking
	Ease = 0.5, --@ Seconds the lean takes to follow a change in wind power
	Lull = 0.7, --@ Share of the lean between gusts (`GlobalFunctions.WindFronts`)
	Surge = 2.1, --@ Share of it in the heart of one, so a gust is seen crossing the trees
	Rush = 2.4, --@ Radians a gust pushes the swing on by as it arrives, so leaves answer it together
	Most = 0.3, --@ Radians of lean no gust takes a part past, so a storm doesn't fold trees over
	Gust = 0.45, --@ Radians a part leans away from a local gust (`GlobalFunctions.Gusts`, a helicopter's rotor wash) at its full strength, times the class's Power
} :: Types.Config
