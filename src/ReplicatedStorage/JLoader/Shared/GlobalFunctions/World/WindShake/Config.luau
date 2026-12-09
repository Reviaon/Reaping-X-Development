local Types = require("./Types")

return {
	License = "WindShake by boatbomber and CloneTrooper1019 (MIT), ported through UFG", --@ Kept with the code, as the MIT licence asks
	VoxelSize = 50, --@ Studs per spatial bucket; only buckets inside the camera's view out to the reach are visited, and each class in a bucket updates together
	Refresh = 1 / 30, --@ Seconds between updates for a bucket right at the camera; each moved part costs about 60 µs in Studio, so this halves the bill of 1/60
	Slower = 3, --@ Frames' worth of delay added between a bucket's updates at the edge of its class's reach, so far parts update less
	Amplitude = 0.2, --@ Radians of lean at a power of 1
	Frequency = 0.08, --@ Noise travelled per second per unit of speed
} :: Types.Config
