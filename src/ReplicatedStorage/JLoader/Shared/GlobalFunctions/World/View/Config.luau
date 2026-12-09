local Types = require("./Types")

return {
	Enabled = true, --@ False makes everything count as in view
	HalfAngle = 75, --@ Degrees either side of the camera's level look that count as ahead; wider than the screen so a turn finds things already there
	DownLook = 0.35, --@ How level the camera must be for there to be an ahead at all; looking straight down, everything counts
} :: Types.Config
