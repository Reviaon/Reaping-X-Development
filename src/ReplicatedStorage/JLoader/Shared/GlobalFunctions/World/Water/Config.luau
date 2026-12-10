local Types = require("./Types")

return {
	Tag = "Water", --@ CollectionService tag on every water volume; the part is the water, its top face the surface
	Tilt = 0.5, --@ How far off vertical a face may lean and still be read as the top
} :: Types.Config
